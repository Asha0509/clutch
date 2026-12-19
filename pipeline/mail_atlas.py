# /// script
# requires-python = ">=3.11"
# dependencies = ["google-auth-oauthlib>=1.2", "google-api-python-client>=2.130"]
# ///
"""Map a Gmail inbox's bank mail, from headers only, to design Clutch's mail reading.

Reads From, Subject, Date, Gmail's tab labels and attachment file names. Never the
body. Runs on this computer; nothing is sent anywhere but Google's own API.
Client and pass live in ~/.clutch (outside every repo, never commit them).

    uv run --script pipeline/mail_atlas.py [--days 365] [--out report.md]
"""

import argparse
import collections
import os
import re
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

from google.auth.transport.requests import Request
from google.oauth2.credentials import Credentials
from google_auth_oauthlib.flow import InstalledAppFlow
from googleapiclient.discovery import build

HOME = Path.home() / ".clutch"
CLIENT = HOME / "gmail-desktop-client.json"
TOKEN = HOME / "gmail-atlas-token.json"
SCOPES = ["https://www.googleapis.com/auth/gmail.readonly"]
MAIL_DART = Path(__file__).resolve().parents[1] / "packages/clutch_engine/lib/src/mail.dart"

# Same idea as mailProbe in mail.dart: domains that look like a bank or card company.
BANK_WORDS = {
    "sbi", "hdfc", "icici", "axis", "kotak", "amex", "aexp", "federal", "scapia",
    "onecard", "getonecard", "idfc", "idfcfirst", "indusind", "hsbc", "yesbank",
    "aubank", "idbi", "rbl", "citi", "sc", "slice", "sliceit", "jupiter", "paytm",
    "phonepe", "cred", "bobfinancial",
}
PAYMENT_WORDS = (
    'debited OR credited OR spent OR "credit card" OR statement OR UPI OR '
    'transaction OR "card ending" OR "e-statement" OR EMI OR mandate OR autopay'
)


def known_domains() -> list[str]:
    return re.findall(r"^\s*'([a-z0-9.-]+)':\s*'[A-Z]+',", MAIL_DART.read_text(), re.M)


def bank_like(domain: str, known: list[str]) -> bool:
    if any(domain == k or domain.endswith("." + k) for k in known):
        return True
    labels = domain.split(".")
    return domain.endswith(".bank.in") or any(
        "bank" in l or "card" in l or l in BANK_WORDS for l in labels
    )


def creds() -> Credentials:
    c = Credentials.from_authorized_user_file(TOKEN, SCOPES) if TOKEN.exists() else None
    if c and c.valid:
        return c
    if c and c.expired and c.refresh_token:
        c.refresh(Request())
    else:
        if not CLIENT.exists():
            sys.exit(f"Missing {CLIENT}: download the Desktop OAuth client JSON there.")
        flow = InstalledAppFlow.from_client_secrets_file(str(CLIENT), SCOPES)
        c = flow.run_local_server(port=8765, open_browser=False)
    TOKEN.write_text(c.to_json())
    os.chmod(TOKEN, 0o600)
    return c


def mask(s: str) -> str:
    """Subject → template: digits, amounts and dates become #."""
    s = re.sub(r"\d", "#", s)
    s = re.sub(r"#[#,.:/-]*#|#", "#", s)
    return re.sub(r"\s+", " ", s).strip()


def ids(svc, q: str, cap: int) -> list[str]:
    out, page = [], None
    while len(out) < cap:
        r = svc.users().messages().list(userId="me", q=q, maxResults=500, pageToken=page).execute()
        out += [m["id"] for m in r.get("messages", [])]
        page = r.get("nextPageToken")
        if not page:
            break
    return out[:cap]


def metadata(svc, message_ids: list[str]) -> list[dict]:
    """Headers of each message, 20 per batch (Gmail allows ~250 units/s; a get
    costs 5). Refused ones (rate limit) are retried with a pause."""
    got: dict[str, dict] = {}
    todo = list(message_ids)
    for attempt in range(8):
        failed: list[str] = []

        def keep(rid, resp, err):
            if err is None:
                got[resp["id"]] = resp
            else:
                failed.append(rid)

        for i in range(0, len(todo), 20):
            batch = svc.new_batch_http_request(callback=keep)
            for mid in todo[i : i + 20]:
                batch.add(
                    svc.users().messages().get(
                        userId="me", id=mid, format="metadata",
                        metadataHeaders=["From", "Subject", "Authentication-Results"],
                    ),
                    request_id=mid,
                )
            batch.execute()
            time.sleep(0.5)
            print(f"  {len(got)}/{len(message_ids)}", file=sys.stderr)
        if not failed:
            break
        todo = failed
        time.sleep(5 * (attempt + 1))
    if len(got) < len(message_ids):
        print(f"  {len(message_ids) - len(got)} never answered", file=sys.stderr)
    return list(got.values())


def header(m: dict, name: str) -> str:
    for h in m.get("payload", {}).get("headers", []):
        if h["name"].lower() == name.lower():
            return h["value"]
    return ""


def tab(labels: list[str]) -> str:
    for l in ("CATEGORY_PROMOTIONS", "CATEGORY_SOCIAL", "CATEGORY_UPDATES", "CATEGORY_FORUMS"):
        if l in labels:
            return l.removeprefix("CATEGORY_").lower()
    return "primary"


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--days", type=int, default=365)
    ap.add_argument("--cap", type=int, default=5000)
    ap.add_argument("--out", default="mail-atlas.md")
    a = ap.parse_args()
    svc = build("gmail", "v1", credentials=creds(), cache_discovery=False)
    known = known_domains()
    when = f"newer_than:{a.days}d"

    print("Listing bank mail…", file=sys.stderr)
    bank_ids = ids(svc, f"from:({' OR '.join(known)}) {when}", a.cap)
    pdf_ids = set(ids(svc, f"from:({' OR '.join(known)}) {when} has:attachment filename:pdf", a.cap))
    pay_ids = ids(svc, f"{when} ({PAYMENT_WORDS})", a.cap)
    todo = list(dict.fromkeys(bank_ids + pay_ids))
    print(f"Reading headers of {len(todo)} mails…", file=sys.stderr)
    msgs = metadata(svc, todo)

    by_domain: dict[str, collections.Counter] = collections.defaultdict(collections.Counter)
    months: dict[str, collections.Counter] = collections.defaultdict(collections.Counter)
    subjects: dict[str, collections.Counter] = collections.defaultdict(collections.Counter)
    subj_tab: dict[tuple, collections.Counter] = collections.defaultdict(collections.Counter)
    subj_pdf: collections.Counter = collections.Counter()
    unknown: collections.Counter = collections.Counter()
    dmarc: dict[str, collections.Counter] = collections.defaultdict(collections.Counter)
    for m in msgs:
        dom = (re.search(r"@([\w.-]+)", header(m, "From")) or [None, ""])[1].lower()
        if not dom or not bank_like(dom, known):
            continue
        is_known = any(dom == k or dom.endswith("." + k) for k in known)
        if not is_known:
            unknown[dom] += 1
        t = tab(m.get("labelIds", []))
        when_ = datetime.fromtimestamp(int(m["internalDate"]) / 1000, timezone.utc)
        s = mask(header(m, "Subject"))
        by_domain[dom][t] += 1
        months[dom][when_.strftime("%Y-%m")] += 1
        subjects[dom][s] += 1
        subj_tab[(dom, s)][t] += 1
        if m["id"] in pdf_ids:
            subj_pdf[(dom, s)] += 1
        auth = header(m, "Authentication-Results")
        dmarc[dom]["pass" if re.search(r"dmarc=pass", auth, re.I) else "not pass"] += 1

    lines = [f"# Mail atlas, last {a.days} days ({datetime.now():%Y-%m-%d})", ""]
    for dom in sorted(by_domain, key=lambda d: -sum(by_domain[d].values())):
        total = sum(by_domain[dom].values())
        flag = "" if dom not in unknown else "  **(Clutch doesn't read this domain)**"
        lines += [
            f"## {dom}: {total} mails{flag}",
            "Tabs: " + ", ".join(f"{k} {v}" for k, v in by_domain[dom].most_common()),
            "DMARC: " + ", ".join(f"{k} {v}" for k, v in dmarc[dom].items()),
            "Months: " + ", ".join(f"{k} {months[dom][k]}" for k in sorted(months[dom])),
            "",
            "| Count | Tab | PDF | Subject (numbers masked) |",
            "|---|---|---|---|",
        ]
        for s, n in subjects[dom].most_common(60):
            tabs = "/".join(f"{k}" for k, _ in subj_tab[(dom, s)].most_common())
            pdf = subj_pdf.get((dom, s), 0)
            lines.append(f"| {n} | {tabs} | {pdf or ''} | {s.replace('|', '/')} |")
        lines.append("")
    Path(a.out).write_text("\n".join(lines))
    print(f"\nWrote {a.out}: {len(by_domain)} bank-like senders.", file=sys.stderr)


if __name__ == "__main__":
    main()
