import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent / "tools"))
from validate_numbers import check, normalise, found

SOURCE = """
Annual fee: Rs. 1,000 + GST. Renewal fee waived on spends of ₹1 lakh or more.
5% CashBack on Amazon, Flipkart. Capped at ₹1,000 per statement cycle.
Forex markup 3.50% on foreign currency transactions. 1 point = ₹0.25.
"""


def card(**over):
    c = {
        "id": "x",
        "fee": {"annual_inr": 1000, "waiver_spend_inr": 100000},
        "earn": [{"label": "5% on Amazon", "rate_pct": 5, "cap_id": "a"}],
        "caps": [{"id": "a", "limit_inr": 1000, "period": "statement_cycle"}],
        "forex_markup_pct": 3.5,
        "point_value_inr": {"statement_credit": 0.25},
        "reward_excluded_mcc": ["6513"],
        "source": {"url": "https://bank/x", "verified_at": "2026-11-30"},
    }
    c.update(over)
    return c


def test_all_numbers_found():
    assert check(card(), [SOURCE]) == []


def test_invented_number_is_caught():
    bad = card(forex_markup_pct=2.5)
    assert check(bad, [SOURCE]) == [("forex_markup_pct", 2.5)]


def test_invented_cap_is_caught():
    bad = card(caps=[{"id": "a", "limit_inr": 1500, "period": "statement_cycle"}])
    assert check(bad, [SOURCE]) == [("caps[0].limit_inr", 1500)]


def test_lakh_and_commas():
    t = normalise("spend ₹1.5 lakh in a quarter, or Rs 2,00,000 a year")
    assert found(150000, t) and found(200000, t)


def test_no_partial_matches():
    t = normalise("cashback of 15% on dining")
    assert not found(5, t)
    assert not found(1.5, t)


def test_reviewed_numbers_are_skipped():
    rec = card(point_value_inr={"vouchers": 0.3333})
    assert check(rec, [SOURCE]) == [("point_value_inr.vouchers", 0.3333)]
    assert check(rec, [SOURCE], {"point_value_inr.vouchers"}) == []


def test_mcc_codes_and_ids_are_not_checked():
    assert check(card(reward_excluded_mcc=["9999"]), [SOURCE]) == []
