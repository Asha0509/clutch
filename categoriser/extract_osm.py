"""Shop and restaurant names from OpenStreetMap India, labelled by their tags.

    uv run --with osmium python extract_osm.py western-zone.osm.pbf northern-zone.osm.pbf > data/osm_names.csv

Data © OpenStreetMap contributors, ODbL 1.0 (https://www.openstreetmap.org/copyright).
"""

import csv
import sys

import osmium

# (key, value) → category. Order matters only for readability.
TAGS = {
    "grocery": [("shop", v) for v in ("supermarket", "convenience", "greengrocer", "grocery",
                                      "dairy", "butcher", "general", "bakery", "confectionery",
                                      "department_store", "variety_store")],
    "dining": [("amenity", v) for v in ("restaurant", "cafe", "fast_food", "food_court", "bar",
                                        "pub", "ice_cream")],
    "fuel": [("amenity", "fuel")],
    "electronics": [("shop", v) for v in ("electronics", "computer", "appliance", "hifi")],
    "telecom": [("shop", "mobile_phone"), ("office", "telecommunication")],
    "fashion": [("shop", v) for v in ("clothes", "shoes", "boutique", "fashion", "bag",
                                      "tailor", "fabric", "fashion_accessories")],
    "travel": [("tourism", v) for v in ("hotel", "guest_house", "hostel", "motel")]
    + [("shop", "travel_agency"), ("office", "travel_agent")],
    "insurance": [("office", "insurance")],
    "education": [("amenity", v) for v in ("school", "college", "university", "kindergarten",
                                           "driving_school", "language_school")],
    "government": [("amenity", v) for v in ("townhall", "courthouse", "post_office")]
    + [("office", "government")],
    "entertainment": [("amenity", v) for v in ("cinema", "theatre", "nightclub")]
    + [("leisure", v) for v in ("fitness_centre", "sports_centre", "amusement_arcade")],
    "pharmacy": [("amenity", v) for v in ("pharmacy", "clinic", "hospital", "doctors", "dentist")]
    + [("shop", "chemist")],
    "jewellery": [("shop", "jewelry")],
    "other": [("shop", v) for v in ("hardware", "furniture", "beauty", "hairdresser",
                                    "car_repair", "stationery", "books", "optician", "gift")],
}
LOOKUP = {kv: cat for cat, kvs in TAGS.items() for kv in kvs}


class Names(osmium.SimpleHandler):
    def __init__(self, out):
        super().__init__()
        self.out = out

    def _take(self, tags):
        name = tags.get("name:en") or tags.get("name")
        if not name or not name.isascii():
            return
        for key in ("amenity", "shop", "tourism", "office", "leisure"):
            cat = LOOKUP.get((key, tags.get(key)))
            if cat:
                self.out.writerow([name.strip(), cat])
                return

    def node(self, n):
        self._take(n.tags)

    def way(self, w):
        self._take(w.tags)


if __name__ == "__main__":
    w = csv.writer(sys.stdout)
    w.writerow(["name", "category"])
    for path in sys.argv[1:]:
        Names(w).apply_file(path)
