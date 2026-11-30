# clutch-data

The card catalogue behind [Clutch](https://github.com/Asha0509): an Android app that tells you which
of your own cards saves the most before you pay.

- `catalogue.json`: the published catalogue. Phones fetch it with a conditional GET.
- `catalogue/`: source records, one file per card or offer. Every fact cites the bank's own page.
- `schema/catalogue.schema.json`: the record format.
- `crawler/`: daily polite crawl of every cited page (robots.txt, one request per domain at a time,
  2–5 s apart, ETag + content hash).
- `tools/`: build and validators. Every number in a record must appear in its source text.
- `snapshots/`: text of each source page, for change detection and validation.

Every change is a pull request reviewed by a person. Found a wrong or expired rule? Open an issue.

Card rules are facts published by each bank; links to their pages are in each record.
This repository is not affiliated with any bank.
