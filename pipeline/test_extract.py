import pathlib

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


def test_snapshot_text_stays_inside_snapshots(tmp_path):
    import catalogue_numbers as vn

    (tmp_path / "snapshots/text").mkdir(parents=True)
    (tmp_path / "snapshots/text/a.txt").write_text("fee 499")
    (tmp_path / "secret.key").write_text("KEY")
    (tmp_path / "snapshots/state.json").write_text(
        '{"https://a": {"file": "text/a.txt"}, "https://b": {"file": "../secret.key"}, "https://c": {"file": 5}}')
    assert vn.snapshot_text(tmp_path, "https://a") == "fee 499"
    assert vn.snapshot_text(tmp_path, "https://b") is None
    assert vn.snapshot_text(tmp_path, "https://c") is None
    assert vn.check({"fee": {"annual_inr": 499}}, ["Annual fee: Rs. 499"]) == []
    assert vn.check({"fee": {"annual_inr": 999}}, ["Annual fee: Rs. 499"]) == [("fee.annual_inr", 999)]


def test_extract_never_reaches_into_clutch_data_code():
    src = (pathlib.Path(__file__).parent / "extract.py").read_text()
    assert "sys.path.insert" not in src and "build_catalogue" not in src and "validate_numbers" not in src
