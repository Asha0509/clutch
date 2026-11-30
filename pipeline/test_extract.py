from extract import diff, cited_urls


def test_readable_diff_ignores_dates_and_names_rules():
    old = {"earn": [{"label": "5% on Amazon", "rate_pct": 5,
                     "source": {"url": "u", "verified_at": "2026-11-30"}}],
           "fee": {"annual_inr": 1000}}
    new = {"earn": [{"label": "5% on Amazon", "rate_pct": 3,
                     "source": {"url": "u", "verified_at": "2026-12-12"}}],
           "fee": {"annual_inr": 1000}}
    assert diff(old, new) == ["earn[0] (5% on Amazon).rate_pct: 5 → 3"]


def test_cited_urls():
    rec = {"source": {"url": "a", "verified_at": "x"},
           "fee": {"source": {"url": "b", "verified_at": "x"}}}
    assert cited_urls(rec) == {"a", "b"}
