"""Generate a Caravella backup JSON with demo groups for store screenshots.

    python3 make_demo.py [package] > caravella_demo.json

The group photos are read from the app's own files folder, where the app
can read them (a file adb puts in Android/data belongs to the shell):

    adb exec-in run-as io.caravella.egm.dev sh -c \
      'mkdir -p files/demo && cat > files/demo/norway.jpg' < norway.jpg

Use the dev flavor (`io.caravella.egm.dev`, the default) on an emulator.
"""
import json
import random
import sys
import uuid
from datetime import datetime, timedelta

random.seed(7)
NOW = datetime(2026, 12, 18, 14, 0)
PACKAGE = sys.argv[1] if len(sys.argv) > 1 else "io.caravella.egm.dev"
PHOTO_DIR = f"/data/user/0/{PACKAGE}/files/demo"


def iso(d):
    return d.strftime("%Y-%m-%dT%H:%M:%S.000")


def uid():
    return str(uuid.uuid4())


def people(*names):
    return [{"id": uid(), "name": n, "createdAt": iso(NOW - timedelta(days=30))} for n in names]


def cats(*names):
    return [{"id": uid(), "name": n, "createdAt": iso(NOW - timedelta(days=30))} for n in names]


def group(title, gtype, ppl, categories, expenses, start, end, photo=None, color=None,
          pinned=False, sync=False, ts_days=0, budget=None, second=None, originals=None,
          shared=None, payments=None, payouts=None):
    by_name = {p["name"]: p for p in ppl}
    cat_by_name = {c["name"]: c for c in categories}
    exp = []
    for name, cat, amount, payer, days_ago, hour, place in expenses:
        e = {
            "id": uid(),
            "name": name,
            "category": cat_by_name[cat],
            "amount": amount,
            "paidBy": by_name[payer],
            "date": iso((NOW - timedelta(days=days_ago)).replace(hour=hour, minute=random.randint(0, 59))),
            "note": None,
        }
        if place:
            e["location"] = place
        if shared and name in shared:
            # 2.6 (#733): for only some people.
            e["sharedWith"] = [by_name[n]["id"] for n in shared[name]]
        if originals and name in originals and second:
            # Typed in the second currency: the receipt's amount, converted.
            kr = originals[name]
            e["original"] = {"amount": kr, **second}
            e["amount"] = round(kr / second["rate"], 2)
        exp.append(e)
    g = {
        "id": uid(),
        "title": title,
        "expenses": exp,
        "participants": ppl,
        "startDate": iso(start),
        "endDate": iso(end),
        "currency": "€",
        "categories": categories,
        "timestamp": iso(NOW - timedelta(days=ts_days)),
        "pinned": pinned,
        "archived": False,
        "file": f"{PHOTO_DIR}/{photo}" if photo else None,
        "color": color,
        "notificationEnabled": False,
        "groupType": gtype,
        "autoLocationEnabled": False,
        "syncEnabled": sync,
    }
    if payments:
        # 2.6 (#838): payments recorded between two people.
        g["payments"] = [
            {"id": uid(), "fromId": by_name[a]["id"], "toId": by_name[b]["id"], "amount": amount,
             "date": iso(NOW - timedelta(days=days_ago))}
            for a, b, amount, days_ago in payments
        ]
    if payouts:
        # 2.7 (#876): how each person gets paid.
        g["payouts"] = {by_name[n]["id"]: ways for n, ways in payouts.items()}
    if budget:
        g["budget"] = budget
    if second:
        g["secondCurrency"] = second
    return g


def loc(name, locality, country, iso_cc, lat, lng):
    return {"name": name, "locality": locality, "country": country, "isoCountryCode": iso_cc,
            "latitude": lat, "longitude": lng, "address": f"{name}, {locality}, {country}"}


norway_people = people("Anna", "Marco", "Sofia", "Luca")
norway_cats = cats("Food", "Accommodation", "Transport", "Activities", "Groceries")
norway = group(
    "Norway Road Trip", "travel", norway_people, norway_cats,
    [
        ("Ferry to Lysefjord", "Transport", 86.00, "Marco", 0, 10, loc("Stavanger ferry terminal", "Stavanger", "Norway", "NO", 58.973, 5.733)),
        ("Fish soup & bread", "Food", 54.50, "Anna", 0, 13, loc("Fisketorget", "Bergen", "Norway", "NO", 60.395, 5.325)),
        ("Preikestolen parking", "Transport", 25.00, "Luca", 1, 8, loc("Preikestolen", "Strand", "Norway", "NO", 58.986, 6.190)),
        ("Cabin by the fjord", "Accommodation", 312.00, "Sofia", 1, 19, loc("Lysefjord cabins", "Forsand", "Norway", "NO", 58.905, 6.105)),
        ("Supermarket", "Groceries", 68.40, "Anna", 2, 18, None),
        ("Kayak rental", "Activities", 120.00, "Marco", 2, 11, loc("Fjord Kayak", "Flåm", "Norway", "NO", 60.862, 7.113)),
        ("Flåm railway tickets", "Transport", 196.00, "Sofia", 3, 9, loc("Flåm station", "Flåm", "Norway", "NO", 60.863, 7.114)),
        ("Pizza night", "Food", 72.00, "Luca", 3, 20, None),
        ("Fuel", "Transport", 81.30, "Marco", 4, 16, None),
        ("Hotel in Bergen", "Accommodation", 268.00, "Anna", 5, 21, loc("Bryggen", "Bergen", "Norway", "NO", 60.397, 5.324)),
        ("Fløibanen funicular", "Activities", 48.00, "Sofia", 5, 15, loc("Fløibanen", "Bergen", "Norway", "NO", 60.396, 5.328)),
        ("Coffee & cinnamon buns", "Food", 23.60, "Luca", 6, 10, None),
        # 2.7 (#877): money in, a negative amount received by the payer.
        ("Cabin deposit back", "Accommodation", -150.00, "Sofia", 0, 12, None),
        ("Kayak refund (rain)", "Activities", -30.00, "Marco", 1, 17, None),
    ],
    NOW - timedelta(days=6), NOW + timedelta(days=3), photo="norway.jpg", pinned=True, sync=True,
    # 2.5: a second currency, two receipts typed in kr.
    second={"code": "NOK", "symbol": "kr", "rate": 11.63},
    originals={"Ferry to Lysefjord": 1000.0, "Fish soup & bread": 634.0},
    # 2.6: the kayaks were only for Marco and Sofia; Luca already paid Anna back 40.
    shared={"Kayak rental": ["Marco", "Sofia"]},
    payments=[("Luca", "Anna", 40.0, 1)],
    payouts={"Anna": [
        {"kind": "paypal", "value": "annarossi"},
        {"kind": "revolut", "value": "annar"},
        {"kind": "iban", "value": "IT60X0542811101000000123456"},
    ]},
)

bruges = group(
    "Weekend in Bruges", "travel", people("Anna", "Giulia", "Pietro"), cats("Food", "Accommodation", "Transport", "Activities"),
    [
        ("Canal boat tour", "Activities", 36.00, "Giulia", 12, 11, None),
        ("Belgian waffles", "Food", 14.50, "Anna", 12, 16, None),
        ("B&B two nights", "Accommodation", 240.00, "Pietro", 13, 18, None),
        ("Train from Brussels", "Transport", 51.60, "Anna", 13, 9, None),
        ("Dinner at the Markt", "Food", 96.00, "Giulia", 13, 20, None),
    ],
    NOW - timedelta(days=13), NOW - timedelta(days=11), color=1, ts_days=11,
)

ski = group(
    "Ski Week Dolomites", "travel", people("Anna", "Marco", "Elena", "Davide", "Chiara"), cats("Ski pass", "Accommodation", "Food", "Transport"),
    [
        ("Ski pass 6 days", "Ski pass", 1450.00, "Davide", 40, 9, None),
        ("Chalet deposit", "Accommodation", 600.00, "Anna", 45, 12, None),
    ],
    NOW + timedelta(days=60), NOW + timedelta(days=67), color=8, ts_days=2,
)

flat = group(
    "Flat 3B", "family", people("Anna", "Tom", "Lea"), cats("Rent", "Bills", "Groceries", "Cleaning"),
    [
        ("November rent", "Rent", 1350.00, "Anna", 14, 9, None),
        ("Electricity", "Bills", 92.40, "Tom", 9, 18, None),
        ("Internet", "Bills", 29.90, "Lea", 8, 10, None),
        ("Weekly groceries", "Groceries", 74.20, "Lea", 3, 19, None),
        ("Cleaning supplies", "Cleaning", 18.70, "Tom", 2, 17, None),
        # The months before, for the budget sheet: October within, September over.
        ("October rent", "Rent", 1350.00, "Anna", 44, 9, None),
        ("October groceries", "Groceries", 380.00, "Lea", 35, 19, None),
        ("October bills", "Bills", 150.00, "Tom", 30, 18, None),
        ("September rent", "Rent", 1350.00, "Anna", 74, 9, None),
        ("September groceries", "Groceries", 520.00, "Lea", 65, 19, None),
        ("September bills", "Bills", 210.00, "Tom", 60, 18, None),
    ],
    NOW - timedelta(days=80), NOW + timedelta(days=15), color=3, ts_days=1,
    # 2.5: a monthly budget (434.80 € left on the 20th, a forecast for the 26th).
    budget={"amount": 2000.0, "period": "monthly"},
)

chicago = group(
    "Chicago Conference", "personal", people("Anna"), cats("Hotel", "Meals", "Taxi"),
    [
        ("Hotel 3 nights", "Hotel", 642.00, "Anna", 25, 22, None),
        ("Team dinner", "Meals", 88.00, "Anna", 24, 20, None),
        ("Airport taxi", "Taxi", 46.50, "Anna", 25, 15, None),
    ],
    NOW - timedelta(days=26), NOW - timedelta(days=23), color=6, ts_days=20,
)

# Format 3: an expense is for only some people (2.6 reads it, 2.5 refuses it).
json.dump({"format": 4, "groups": [norway, bruges, ski, flat, chicago]}, sys.stdout,
          ensure_ascii=False, indent=1)
