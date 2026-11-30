import asyncio
import pathlib
import sys

import httpx

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent / "crawler"))
import crawl  # noqa: E402


def run(urls, state, handler, tmp_path, monkeypatch):
    monkeypatch.setattr(crawl, "SNAP", tmp_path)
    monkeypatch.setattr(crawl, "DELAY", (0, 0))

    async def go():
        async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as c:
            return await crawl.crawl(urls, state, c)

    return asyncio.run(go())


def test_conditional_get_and_change_detection(tmp_path, monkeypatch):
    seen = []

    def handler(req):
        if req.url.path == "/robots.txt":
            return httpx.Response(200, text="User-agent: *\nDisallow: /private\n")
        seen.append(dict(req.headers))
        if req.headers.get("if-none-match") == '"v1"':
            return httpx.Response(304)
        return httpx.Response(
            200,
            headers={"etag": '"v1"', "content-type": "text/html"},
            text="<html><script>x=1</script><p>5% cashback</p></html>",
        )

    state = {}
    url = "https://bank.example/card"
    changed, failed = run([url], state, handler, tmp_path, monkeypatch)
    assert changed == [url] and failed == []
    text = (tmp_path / state[url]["file"]).read_text()
    assert "5% cashback" in text and "x=1" not in text

    # Second run sends If-None-Match, gets 304: nothing changed.
    changed, failed = run([url], state, handler, tmp_path, monkeypatch)
    assert changed == [] and failed == []
    assert seen[-1]["if-none-match"] == '"v1"'


def test_robots_disallow_is_respected(tmp_path, monkeypatch):
    def handler(req):
        if req.url.path == "/robots.txt":
            return httpx.Response(200, text="User-agent: *\nDisallow: /private\n")
        raise AssertionError("must not fetch a disallowed page")

    changed, failed = run(
        ["https://bank.example/private/terms"], {}, handler, tmp_path, monkeypatch
    )
    assert changed == []
    assert failed[0]["error"] == "disallowed by robots.txt"


def test_same_text_is_not_a_change(tmp_path, monkeypatch):
    def handler(req):
        if req.url.path == "/robots.txt":
            return httpx.Response(404)
        return httpx.Response(200, headers={"content-type": "text/html"}, text="<p>same</p>")

    state = {}
    url = "https://bank.example/a"
    assert run([url], state, handler, tmp_path, monkeypatch)[0] == [url]
    assert run([url], state, handler, tmp_path, monkeypatch)[0] == []
