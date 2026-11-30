"""Daily crawl of every source page the catalogue cites.

Polite by construction:
- reads robots.txt per host and skips what it disallows
- one request at a time per domain, 8 in flight overall
- 2–5 s random delay between hits to the same domain
- conditional GET (ETag / Last-Modified) + a sha256 of the extracted text,
  so unchanged pages cost almost nothing and skip extraction
- 3 retries with exponential backoff
- a User-Agent that names Clutch and links to this repo for contact

Writes snapshots/text/<slug>.txt for changed pages, snapshots/state.json, and
snapshots/changed.json (what changed today, what failed).

    uv run python crawler/crawl.py
"""

import asyncio
import datetime as dt
import hashlib
import io
import json
import pathlib
import random
import re
import sys
import urllib.robotparser
from html.parser import HTMLParser
from urllib.parse import urlsplit

import httpx

ROOT = pathlib.Path(__file__).resolve().parent.parent
SNAP = ROOT / "snapshots"
UA = "ClutchCatalogueBot/0.1 (+https://github.com/Asha0509/clutch-data)"
MAX_IN_FLIGHT = 8
DELAY = (2.0, 5.0)
RETRIES = 3


def sources():
    """Every source URL cited anywhere in catalogue/."""
    urls = set()

    def walk(x):
        if isinstance(x, dict):
            if isinstance(x.get("url"), str) and "verified_at" in x:
                urls.add(x["url"])
            for v in x.values():
                walk(v)
        elif isinstance(x, list):
            for v in x:
                walk(v)

    for p in sorted((ROOT / "catalogue").rglob("*.json")):
        walk(json.loads(p.read_text(encoding="utf-8")))
    return sorted(urls)


def slug(url):
    host = urlsplit(url).hostname or "x"
    return f"{host}-{hashlib.sha1(url.encode()).hexdigest()[:10]}"


class _Text(HTMLParser):
    SKIP = {"script", "style", "noscript", "svg"}

    def __init__(self):
        super().__init__()
        self.out, self._skip = [], 0

    def handle_starttag(self, tag, attrs):
        if tag in self.SKIP:
            self._skip += 1
        elif tag in ("br", "p", "div", "li", "tr", "h1", "h2", "h3", "h4", "td", "th"):
            self.out.append("\n")

    def handle_endtag(self, tag):
        if tag in self.SKIP and self._skip:
            self._skip -= 1

    def handle_data(self, data):
        if not self._skip:
            self.out.append(data)


def to_text(body: bytes, content_type: str) -> str:
    if "pdf" in content_type or body[:5] == b"%PDF-":
        import pdfplumber

        with pdfplumber.open(io.BytesIO(body)) as pdf:
            return "\n".join(page.extract_text() or "" for page in pdf.pages)
    if "json" in content_type:
        return json.dumps(json.loads(body), ensure_ascii=False, indent=1)
    p = _Text()
    p.feed(body.decode("utf-8", errors="replace"))
    text = "".join(p.out)
    return re.sub(r"[ \t]+", " ", re.sub(r"\n\s*\n+", "\n", text)).strip()


class Polite:
    """One request at a time per host, with a random gap; robots.txt per host."""

    def __init__(self, client):
        self.client = client
        self.locks, self.last, self.robots = {}, {}, {}
        self.slots = asyncio.Semaphore(MAX_IN_FLIGHT)

    async def _robots(self, host, scheme):
        if host not in self.robots:
            rp = urllib.robotparser.RobotFileParser()
            try:
                r = await self.client.get(f"{scheme}://{host}/robots.txt")
                rp.parse(r.text.splitlines() if r.status_code == 200 else [])
            except httpx.HTTPError:
                rp.parse([])
            self.robots[host] = rp
        return self.robots[host]

    async def get(self, url, headers):
        u = urlsplit(url)
        lock = self.locks.setdefault(u.hostname, asyncio.Lock())
        async with self.slots, lock:
            if not (await self._robots(u.hostname, u.scheme)).can_fetch(UA, url):
                return "robots"
            wait = self.last.get(u.hostname, 0) + random.uniform(*DELAY) - asyncio.get_event_loop().time()
            if wait > 0:
                await asyncio.sleep(wait)
            try:
                for attempt in range(RETRIES):
                    try:
                        r = await self.client.get(url, headers=headers)
                        if r.status_code < 500 and r.status_code != 429:
                            return r
                    except httpx.HTTPError:
                        if attempt == RETRIES - 1:
                            raise
                    await asyncio.sleep(2 ** (attempt + 1))
                return r
            finally:
                self.last[u.hostname] = asyncio.get_event_loop().time()


async def crawl(urls, state, client):
    polite = Polite(client)
    changed, failed = [], []
    today = dt.date.today().isoformat()

    async def one(url):
        st = state.get(url, {})
        headers = {}
        if st.get("etag"):
            headers["If-None-Match"] = st["etag"]
        if st.get("last_modified"):
            headers["If-Modified-Since"] = st["last_modified"]
        try:
            r = await polite.get(url, headers)
        except httpx.HTTPError as e:
            failed.append({"url": url, "error": type(e).__name__})
            return
        if r == "robots":
            failed.append({"url": url, "error": "disallowed by robots.txt"})
            return
        if r.status_code == 304:
            st["checked_at"] = today
            state[url] = st
            return
        if r.status_code != 200:
            failed.append({"url": url, "error": f"HTTP {r.status_code}"})
            return
        try:
            text = to_text(r.content, r.headers.get("content-type", ""))
        except Exception as e:  # a bad PDF must not stop the crawl
            failed.append({"url": url, "error": f"extract: {type(e).__name__}"})
            return
        digest = hashlib.sha256(text.encode()).hexdigest()
        if digest != st.get("sha256"):
            (SNAP / "text").mkdir(parents=True, exist_ok=True)
            (SNAP / "text" / f"{slug(url)}.txt").write_text(f"{url}\n\n{text}\n", encoding="utf-8")
            changed.append(url)
        state[url] = {
            "etag": r.headers.get("etag"),
            "last_modified": r.headers.get("last-modified"),
            "sha256": digest,
            "checked_at": today,
            "file": f"text/{slug(url)}.txt",
        }

    await asyncio.gather(*(one(u) for u in urls))
    return changed, failed


def main():
    urls = sources()
    state_path = SNAP / "state.json"
    state = json.loads(state_path.read_text()) if state_path.exists() else {}
    limits = httpx.Limits(max_connections=MAX_IN_FLIGHT)
    async def run():
        async with httpx.AsyncClient(
            headers={"User-Agent": UA}, follow_redirects=True, timeout=30, limits=limits
        ) as client:
            return await crawl(urls, state, client)

    changed, failed = asyncio.run(run())
    SNAP.mkdir(exist_ok=True)
    state_path.write_text(json.dumps(state, indent=1, sort_keys=True) + "\n")
    (SNAP / "changed.json").write_text(
        json.dumps({"date": dt.date.today().isoformat(), "changed": sorted(changed),
                    "failed": failed, "total": len(urls)}, indent=1) + "\n")
    print(f"{len(urls)} sources: {len(changed)} changed, {len(failed)} failed")
    for f in failed:
        print("FAILED", f["url"], f["error"])
    # Every source failing means the crawl itself is broken: fail the job.
    sys.exit(1 if urls and len(failed) == len(urls) else 0)


if __name__ == "__main__":
    main()
