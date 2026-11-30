# Review: Phase 4 (pipeline, staged)
Date: 2026-11-30 · Commit: b59e53e

## What (staged in `pipeline/clutch-data/`, waiting on approval to create the public repo)
- `crawler/crawl.py`:
  - asyncio + httpx;
  - a robots.txt check per host;
  - one request at a time per domain, 8 in flight overall;
  - 2–5 s jitter between hits to a domain;
  - ETag/Last-Modified, plus a sha256 of the extracted text;
  - 3 retries with backoff;
  - an identifying User-Agent that links to the repo (no personal email).
- `tools/validate_numbers.py`: every number in a record must appear in its cited sources. It
  understands lakh/crore and comma grouping. Hand-checked exceptions go in `reviewed_numbers.json`.
- Workflows:
  - `crawl` (17 0 * * * UTC): commits snapshots daily, which also keeps the repo active past
    GitHub's 60-day schedule cutoff;
  - `validate` (on PRs);
  - `publish` (on merge);
  - `stale-crawl` (opens an issue after 3 days without a crawl).
- `pipeline/extract.py` (private): sends changed pages to Ollama with schema-constrained JSON,
  validates the result, then opens one PR with a readable diff.

## Remaining when the repo is created
- Move `pipeline/catalogue` and `build_catalogue.py` into clutch-data (`tools/`, with a `--check`
  flag), and copy the schema to `schema/`.
- Run the first crawl by hand (`workflow_dispatch`). Expect some bank pages to block bots; those
  become hand-entry sources.

## Tests
12 pytest tests:
- a planted invented forex rate and cap must fail;
- lakh/comma parsing;
- no partial matches (5 doesn't match 15%);
- conditional GET returns 304 on the second fetch;
- robots.txt disallow is respected;
- the same text isn't flagged as a change;
- the readable diff.
