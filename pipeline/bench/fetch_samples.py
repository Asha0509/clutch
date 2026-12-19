# /// script
# requires-python = ">=3.11"
# dependencies = ["google-auth-oauthlib>=1.2", "google-api-python-client>=2.130", "pypdf>=5.0", "cryptography>=42"]
# ///
"""Collect real bank mail and statements for the parsing test bench, on this computer only.

Writes to ~/clutch-bench (outside every repo):
  real/    full text, used only by the bench scripts to score answers (never opened by hand)
  masked/  the same text with every digit replaced by 9, for reading the layout
PDFs are deleted once their text is saved. Uses the mail atlas pass (~/.clutch).
The statement password is asked here, in the terminal; it is not stored.

    uv run --script pipeline/bench/fetch_samples.py [--per-subject 5] [--statements 3]
"""

import argparse
import base64
import getpass
import html
import io
import re
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from mail_atlas import creds, known_domains, mask  # noqa: E402

from googleapiclient.discovery import build  # noqa: E402
from pypdf import PdfReader  # noqa: E402

OUT = Path.home() / "clutch-bench"


def mail_text(body: str) -> str:
    """HTML → plain lines (same idea as mailText in mail.dart, keeping line breaks)."""
    body = re.sub(r"(?is)<(style|script|head)[^>]*>.*?</\1>", " ", body)
    body = re.sub(r"(?i)<br\s*/?>|</(p|div|tr|li|h\d)>", "\n", body)
    body = re.sub(r"(?i)</td>", " | ", body)
    body = html.unescape(re.sub(r"<[^>]+>", " ", body))
    lines = [re.sub(r"[ \t ]+", " ", l).strip() for l in body.splitlines()]
    return "\n".join(l for l in lines if l and l != "|")


def parts(p: dict):
    yield p
    for c in p.get("parts", []) or []:
        yield from parts(c)


def decode(data: str) -> bytes:
    return base64.urlsafe_b64decode(data + "=" * (-len(data) % 4))


def call(req, tries: int = 6):
    """Run a Gmail request, waiting and retrying when Gmail says to slow down."""
    from googleapiclient.errors import HttpError
    for i in range(tries):
        try:
            return req.execute()
        except HttpError as e:
            if e.resp.status not in (403, 429) or "ateLimit" not in str(e) or i == tries - 1:
                raise
            print(f"  Gmail says slow down; waiting {20 * (i + 1)} s", file=sys.stderr)
            time.sleep(20 * (i + 1))


def digits9(s: str) -> str:
    return re.sub(r"\d", "9", s)


def save(kind: str, name: str, text: str) -> None:
    for sub, t in (("real", text), ("masked", digits9(text))):
        d = OUT / sub / kind
        d.mkdir(parents=True, exist_ok=True)
        (d / name).write_text(t)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--per-subject", type=int, default=5)
    ap.add_argument("--statements", type=int, default=3)
    ap.add_argument("--days", type=int, default=365)
    ap.add_argument("--statements-only", action="store_true", help="skip the mails (already saved)")
    a = ap.parse_args()
    svc = build("gmail", "v1", credentials=creds(), cache_discovery=False)
    q = f"from:({' OR '.join(known_domains())}) newer_than:{a.days}d"
    ids, page = [], None
    while True:
        r = call(svc.users().messages().list(userId="me", q=q, maxResults=500, pageToken=page))
        ids += [m["id"] for m in r.get("messages", [])]
        page = r.get("nextPageToken")
        if not page:
            break
    print(f"{len(ids)} bank mails; sampling…", file=sys.stderr)

    per_subject: dict[str, int] = {}
    statements = []
    n = 0
    for mid in ids:
        if a.statements_only:  # headers are enough to find statement mails
            m = call(svc.users().messages().get(userId="me", id=mid, format="metadata", metadataHeaders=["Subject"]))
            if "statement" not in str(m["payload"].get("headers", "")).lower():
                continue
        m = call(svc.users().messages().get(userId="me", id=mid, format="full"))
        time.sleep(0.3)
        hs = {h["name"].lower(): h["value"] for h in m["payload"].get("headers", [])}
        subj = hs.get("subject", "")
        pdfs = [p for p in parts(m["payload"]) if p.get("filename", "").lower().endswith(".pdf")]
        if pdfs and "statement" in subj.lower():
            statements.append((mid, subj, pdfs[0]))
            continue
        if a.statements_only:
            continue
        key = mask(subj)
        if per_subject.get(key, 0) >= a.per_subject:
            continue
        texts = {p["mimeType"]: decode(p["body"]["data"]).decode("utf-8", "replace")
                 for p in parts(m["payload"])
                 if p.get("mimeType", "").startswith("text/") and p.get("body", {}).get("data")}
        body = texts.get("text/plain") if re.search(r"\d", texts.get("text/plain", "")) else None
        text = body or mail_text(texts.get("text/html", texts.get("text/plain", "")))
        per_subject[key] = per_subject.get(key, 0) + 1
        n += 1
        save("mail", f"{n:03d}.txt", f"From: {hs.get('from','')}\nSubject: {subj}\nDate: {hs.get('date','')}\n\n{text}\n")
    print(f"Saved {n} mails over {len(per_subject)} subject types.", file=sys.stderr)

    if not statements or a.statements == 0:
        return
    print(f"{len(statements)} statement mails found; reading the newest {a.statements}.", file=sys.stderr)
    pw = getpass.getpass("Statement password (not shown, not saved): ")
    for i, (mid, subj, part) in enumerate(statements[: a.statements], 1):
        att = call(svc.users().messages().attachments().get(
            userId="me", messageId=mid, id=part["body"]["attachmentId"]))
        reader = PdfReader(io.BytesIO(decode(att["data"])))  # in memory only
        if reader.is_encrypted and not reader.decrypt(pw):
            print(f"  {subj}: password didn't open it", file=sys.stderr)
            continue
        pages = [p.extract_text(extraction_mode="layout") or "" for p in reader.pages]
        save("statement", f"{i:02d}.txt", f"Subject: {subj}\nPages: {len(pages)}\n\n" + "\n\f\n".join(pages))
        print(f"  {subj}: {len(pages)} pages saved", file=sys.stderr)
    print(f"Done. Masked copies to read: {OUT / 'masked'}", file=sys.stderr)


if __name__ == "__main__":
    main()
