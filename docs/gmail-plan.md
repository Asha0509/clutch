# Gmail: read bank emails on the phone

**Status (2026-12-09):** data side built on main for **0.2.1**, screens are issue #38.
- Built: Google's permission (`MainActivity.gmailToken`, gmail.readonly, pass kept in memory), fetch of bank mail (`app/lib/data/platform/gmail.dart`), sender check (topmost Gmail Authentication-Results, DMARC pass, From on a bank domain: `packages/clutch_engine/lib/src/mail.dart`), each email read by the SMS templates as sender `ML-<bank code>`, SMS/email pairing one to one (same method, amount, direction, ±30 min), on open and resume, disconnect revokes at Google, delete-all disconnects. Tests: `mail_test.dart`, `gmail_ingest_test.dart`.
- Not yet: statements from attachments (step 5), background reading (Google's pass needs the app's own engine), bank-specific email templates (need testers' samples; the generic reader handles the usual wording), the bank domain list confirmed with real mail.
- The Gmail trial activity and its shortcut are removed.

## Why now
From **1 January 2027** banks must send SMS only for payments above ₹500; smaller ones are each bank's choice. Email alerts are compulsory for **every** amount if the bank has the
customer's email, and an alert must carry the account or card number, amount, date, time, channel and shop
([RBI/2026-27/167](https://www.rbi.org.in/Scripts/BS_CircularIndexDisplay.aspx?Id=13543), paras 76D-76F). ICICI stops small SMS on 7 January; HDFC for UPI on 1 January (news).

## What the user gets
1. **Connect Gmail** (optional, separate from SMS). One Google screen, then "Reading your bank emails…".
2. Small payments appear again, without SMS.
3. Up to 12 months of card statements found by themselves. A password is asked once per card.
4. Disconnect at any time. Without Gmail, everything works as today.

## How it works
| Part | Design |
|---|---|
| Sign-in | Android's own Google authorization, permission `gmail.readonly` (the lighter `gmail.metadata` can't read the text). No server of ours and no password; only a short-lived pass from Google, never written to disk |
| What is read | Google's permission covers the whole mailbox. Clutch asks only for mail from a fixed list of bank addresses. Say both on the consent screen |
| Fake emails | Anyone can write "from HDFC". Only mail that Gmail itself marked as passing the sender check (DMARC) for the bank's own domain is used. Read only Gmail's own result line, never one the sender added |
| Reading | HTML to plain text, then a template per bank, next to the SMS ones. Reuse `ParsedSms` and the ingest behind it. An unknown format goes to the redacted "couldn't read" list |
| No double counting | One payment can arrive by SMS, email and PDF. Match on reference number, else card + amount + time, **one to one**, so two ₹20 teas stay two. The riskiest part; built first, with tests |
| Statements | PDF attachments go through the existing import |
| When | On open, after Pay, and about every 15 minutes or more in the background (Android decides). So "Paid with…" for small payments can be late |
| Kept | Parsed fields and a fingerprint of each message. Never the email text. PDFs deleted after reading |
| Delete everything | Also withdraws Google's permission |

## Google's limits
- Until Google approves the app: **100 people in total, ever, per project**, and a warning screen "Google hasn't verified this app" ([source](https://support.google.com/cloud/answer/13463817)).
- In "Testing" mode permission ends after **7 days**. That rule is stated only for Testing, so for friends use "In production", unverified ([source](https://support.google.com/cloud/answer/15549945)). To confirm in step 1.
- Use a separate Google project for tests, so friends don't use up the launch project's 100.
- **More than 100 people needs Google's approval** (Google's estimate: 6 weeks): website, privacy policy, demo video. So apply before early access grows past 100.
- Two things could go wrong there. Allowed uses include "reporting or monitoring services" that improve the email experience, such as travel or parcel tracking
  ([policy](https://developers.google.com/workspace/workspace-api-user-data-developer-policy)); a spending app is close, not certain. And a paid yearly security check may be needed: one Google page says
  only if data goes through a server (ours doesn't), [another](https://support.google.com/cloud/answer/13465431) says for every such app. Ask Google when applying.
- **Keep PDFs and SMS working as full alternatives**, so a refusal doesn't stop Clutch.

## Steps
| # | What | Who | Size | Done when |
|---|---|---|---|---|
| 0 | Google project (below) | You, guided | 30 min | Client made for the app |
| 1 | Trial: connect, list bank emails, read one, again after 8 days and in the background | CC | 1-2 days | It works on your phone without asking again. If not, stop and rethink |
| 2 | Matching across SMS, email and PDF | CC | 2 days | Same month from all three gives the same total as one |
| 3 | HDFC and ICICI alerts, sender check, sync | CC | 3 days + samples | At least 95% of testers' alerts read right; a forged email is ignored |
| 4 | Screens: connect, consent, progress, disconnect, "small payments may be missing" for people without Gmail | AG | 2 days | |
| 5 | Statements from attachments | CC | 1-2 days | 12 months imported, one password per card |
| 6 | Other banks, as testers send samples | CC | ongoing | |
| 7 | Privacy text, security check of this part, release 0.3.0 | CC, AG | 1 day | |
| 8 | Google's approval | You, CC | about 6 weeks | Before the 100th person |

Steps 1 to 4 are about 8-10 working days. Reaching testers before 1 January is possible only if step 0 and the first samples come in the week after 0.2.0. Otherwise PDFs fill January's gap.

## Needed from the founder
1. A **new Google account for Clutch**, not the personal one: its address is shown to users on Google's screen. It also gives `privacy.md` its contact address.
2. The Google project, with Claude Code naming each click. No card or payment should be needed; stop if it asks for one.
3. Samples: does your own bank email you for payments? Later, 3-5 alerts from each tester, with names and numbers removed, through the app's "couldn't read" report.
4. Ask testers to check that their bank has their Gmail address. Without it there is no email to read.

## Not in this version
Outlook, Yahoo and others; shop receipts; sending or changing mail; any server.
