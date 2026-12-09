import datetime as dt
import json
import pathlib
import sys

import pytest
from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import sign_catalogue as s  # noqa: E402

SEED = s.ROOT / "app/lib/data/seed/catalogue.json"


def test_signature_covers_the_exact_text():
    key = Ed25519PrivateKey.generate()
    sealed = s.seal('{"a": "₹1"}', key)
    assert s.unseal(sealed, s.public(key)) == '{"a": "₹1"}'
    with pytest.raises(InvalidSignature):
        s.unseal(sealed.replace("₹1", "₹2"), s.public(key))
    with pytest.raises(InvalidSignature):
        s.unseal(sealed, s.app_key())


def test_differences_show_old_and_new_values():
    old = {"version": "1", "cards": [{"id": "a", "fee": 1, "earn": [{"rate": 5}]}, {"id": "b"}], "offers": []}
    new = {"version": "2", "cards": [{"id": "a", "fee": 2, "earn": [{"rate": 5}]}], "offers": [{"id": "o"}]}
    assert s.differences(old, new) == ["cards a fee: 1 -> 2", "cards b: REMOVED", 'offers o: NEW {"id": "o"}']
    assert "\x1b" not in s.differences({"x": 1}, {"x": "\x1b[2K‮"})[0]


def test_refuses_repeated_ids_and_future_dates():
    cat = json.loads(SEED.read_text(encoding="utf-8"))
    now = dt.datetime.fromisoformat(cat["generated_at"].replace("Z", "+00:00"))
    assert s.problems(cat, now) == []
    assert s.problems(cat, now - dt.timedelta(days=2))
    cat["offers"].append(cat["offers"][0])
    assert s.problems(cat, now) == ["offers: an id is used twice"]


def test_refuses_a_repeated_id_inside_a_card():
    cat = json.loads(SEED.read_text(encoding="utf-8"))
    now = dt.datetime.fromisoformat(cat["generated_at"].replace("Z", "+00:00"))
    card = next(c for c in cat["cards"] if c.get("caps"))
    card["caps"].insert(0, dict(card["caps"][0]))
    assert s.problems(cat, now) == [f"cards/{card['id']}/caps: an id is used twice"]
