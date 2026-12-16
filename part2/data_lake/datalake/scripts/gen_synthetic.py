"""Generate the synthetic (clearly labelled) unstructured data for the lake.

Real tenant messages, boiler telemetry and repair documents are private, so we
generate realistic stand-ins that are consistent with 03_sample_data.sql:
  - sensor 1 = boiler pressure, sensor 2 = supply water temp, both on Equipment 1
    (Building 1, BBL 1021450012); a low-water-cutoff outage on 2026-11-12 03:00-10:45
    matches WorkOrder 1.
  - tenant request texts for the sample units (English and Spanish).
  - a DOB boiler inspection report PDF and the invoice PDF for WorkOrder 1.
Outdoor temperature comes from the real NOAA Central Park file.

Usage: python3 gen_synthetic.py <noaa_daily.csv> <lake_root>
"""
import json
import math
import random
import sys
from datetime import datetime, timedelta
from pathlib import Path

import pandas as pd
from reportlab.lib.pagesizes import letter
from reportlab.lib.units import inch
from reportlab.pdfgen import canvas

random.seed(2433)
noaa_csv, lake = sys.argv[1], Path(sys.argv[2])
raw = lake / "raw"

# ---------------------------------------------------------------- outdoor temps
w = pd.read_csv(noaa_csv, parse_dates=["DATE"]).set_index("DATE").sort_index()


def outdoor_f(ts):
    d = pd.Timestamp(ts.date())
    if d not in w.index:
        return None
    lo, hi = w.at[d, "TMIN"], w.at[d, "TMAX"]
    # coldest ~5am, warmest ~3pm
    return lo + (hi - lo) * (0.5 - 0.5 * math.cos((ts.hour - 5) / 24 * 2 * math.pi))


def heat_season(ts):
    return ts.month >= 10 or ts.month <= 5


# ---------------------------------------------------------------- sensor readings
OUT_START, OUT_END = datetime(2026, 11, 12, 3), datetime(2026, 11, 12, 10, 45)
start, end = datetime(2025, 10, 1), datetime(2026, 11, 13, 23)
rows = {1: [], 2: []}
ts = start
while ts <= end:
    t_out = outdoor_f(ts)
    if t_out is not None:
        on = heat_season(ts) and t_out < 60
        outage = OUT_START <= ts <= OUT_END
        demand = max(0.0, (60 - t_out) / 45)  # 0 when mild, ~1 at 15F
        if outage:
            psi, supply, status = 0.0, max(70.0, 212 - (ts - OUT_START).seconds / 3600 * 25), "ALARM_LWCO"
        elif on:
            psi = round(min(2.0, 0.6 + 1.2 * demand + random.gauss(0, 0.08)), 2)
            supply = round(205 + 10 * demand + random.gauss(0, 1.5), 1)
            status = "OK"
        else:
            psi, supply, status = 0.0, round(72 + random.gauss(0, 2), 1), "IDLE"
        common = {"equipment_id": 1, "building_bbl": "1021450012", "ts": ts.isoformat(),
                  "outdoor_f": round(t_out, 1), "status": status, "synthetic": True}
        rows[1].append({"sensor_id": 1, "measure": "Boiler pressure", "value": psi, "unit": "psi", **common})
        rows[2].append({"sensor_id": 2, "measure": "Supply water temp", "value": supply, "unit": "F", **common})
    ts += timedelta(hours=1)

n_readings = 0
for sid, recs in rows.items():
    by_month = {}
    for r in recs:
        by_month.setdefault(r["ts"][:7], []).append(r)
    for month, recs_m in by_month.items():
        p = raw / "iot" / "boiler_readings" / f"sensor_id={sid}" / f"month={month}"
        p.mkdir(parents=True, exist_ok=True)
        with open(p / "readings.jsonl", "w") as f:
            for r in recs_m:
                f.write(json.dumps(r) + "\n")
        n_readings += len(recs_m)

# ---------------------------------------------------------------- tenant texts
units = [  # (unit_id, bbl, unit_number, tenant_id, language)
    (1, "1021450012", "1A", 1, "es"), (2, "1021450012", "3C", 2, "en"),
    (4, "3010870041", "2F", 4, "en"), (5, "3010870041", "5A", None, "en"),
]
en = {
    "No heat": ["No heat since last night, radiators are ice cold.",
                "The heat is off again in my apartment. It is {t} degrees inside.",
                "We have no heat and the kids are sleeping in coats.",
                "Radiator in the bedroom is completely cold, the rest is barely warm.",
                "Heat went out around {h}am, nothing is coming up the pipes."],
    "Low heat": ["Heat comes on but the apartment never gets above {t}.",
                 "Bedroom stays cold at night, living room is ok.",
                 "Heat is weak, the radiators are lukewarm at best."],
    "No hot water": ["No hot water this morning, only cold from every tap.",
                     "Hot water runs for a minute then goes cold.",
                     "Water is barely warm in the shower since yesterday."],
    "Leak": ["Water dripping from the ceiling near the radiator.",
             "The radiator valve is leaking onto the floor.",
             "Banging pipes and a small leak at the riser."],
    "Other": ["Radiator makes loud banging noises all night.",
              "Thermostat in the hallway seems broken.",
              "Steam hissing from the radiator valve constantly."],
}
es = {
    "No heat": ["No hay calefaccion desde anoche, los radiadores estan frios.",
                "Se fue la calefaccion otra vez, hace mucho frio en el apartamento."],
    "Low heat": ["La calefaccion funciona pero el cuarto sigue frio por la noche."],
    "No hot water": ["No hay agua caliente esta manana."],
    "Leak": ["Hay una fuga de agua en la valvula del radiador."],
    "Other": ["El radiador hace mucho ruido toda la noche."],
}
cats, weights = list(en), [0.40, 0.20, 0.18, 0.10, 0.12]
reqs = []
day = datetime(2025, 10, 1)
rid = 1000
while day <= datetime(2026, 11, 13):
    t_out = outdoor_f(day.replace(hour=6))
    if t_out is not None and heat_season(day):
        # more requests on cold days
        n = sum(random.random() < min(0.9, 0.02 + max(0, 40 - t_out) * 0.02) for _ in range(len(units)))
        if day.date() == OUT_START.date():
            n += 6
        for _ in range(n):
            uid, bbl, unum, tid, lang = random.choice(units)
            cat = "No heat" if day.date() == OUT_START.date() else random.choices(cats, weights)[0]
            text = random.choice((es if lang == "es" and random.random() < 0.7 else en)[cat])
            text = text.format(t=random.randint(55, 63), h=random.randint(1, 6))
            when = day + timedelta(hours=random.randint(5, 23), minutes=random.randint(0, 59))
            reqs.append({"request_ref": f"SYN-{rid}", "submitted_at": when.isoformat(), "building_bbl": bbl,
                         "unit_id": uid, "unit_number": unum, "tenant_id": tid,
                         "channel": random.choice(["Portal", "Portal", "Phone", "Email"]),
                         "category_label": cat, "language": "es" if text in sum(es.values(), []) else "en",
                         "text": text, "synthetic": True})
            rid += 1
    day += timedelta(days=1)
p = raw / "tenant_requests" / "ingest_date=2026-11-19"
p.mkdir(parents=True, exist_ok=True)
with open(p / "tenant_requests.jsonl", "w") as f:
    for r in reqs:
        f.write(json.dumps(r, ensure_ascii=False) + "\n")


# ---------------------------------------------------------------- PDFs
def pdf(path, title, lines):
    path.parent.mkdir(parents=True, exist_ok=True)
    c = canvas.Canvas(str(path), pagesize=letter, invariant=1)  # reproducible bytes -> stable SHA-256
    c.setFont("Helvetica-Bold", 15)
    c.drawString(inch, 10.2 * inch, title)
    c.setFont("Helvetica-Oblique", 8)
    c.drawString(inch, 10.0 * inch, "SYNTHETIC DOCUMENT - generated for the CSCI-GA.2433 course project")
    c.setFont("Helvetica", 10.5)
    y = 9.6 * inch
    for line in lines:
        c.drawString(inch, y, line)
        y -= 0.24 * inch
    c.save()


docs = raw / "documents"
pdf(docs / "equipment" / "1" / "boiler_inspection_2025.pdf", "Annual Low-Pressure Boiler Inspection Report", [
    "Building: The Riverside, 610 W 150th St, New York, NY 10031    BBL 1021450012   BIN 1062311",
    "Boiler device number: 1B004512    Make/model: Weil-McLain 88 Series    Installed: 1998",
    "Inspection date: 2025-09-12    Inspection type: Annual internal    Pressure type: Low pressure",
    "Inspector: J. Alvarez (licensed boiler inspector, license no. BI-0000 - fictional)",
    "",
    "Findings:",
    "  1. Low-water cutoff probe shows scale build-up; blowdown test passed but response was slow.",
    "     Recommend probe replacement within the heating season.",
    "  2. Refractory in combustion chamber shows minor cracking. Monitor at next inspection.",
    "  3. Safety valve tested and operating at set pressure (15 psi).",
    "  4. Boiler is 27 years old, near the end of its expected service life (30 years).",
    "",
    "Defects exist: YES (items 1 and 2 - non-hazardous)    Result: Acceptable with recommendations",
])
pdf(docs / "wo" / "1" / "invoice_WO1.pdf", "Invoice - Five Boroughs Boiler Service", [
    "Invoice no.: 5BB-2026-1187    Date: 2026-11-12    Work order: WO-1",
    "Bill to: Riverside Holdings LLC c/o property manager    Site: 610 W 150th St (BBL 1021450012)",
    "",
    "Description                                         Qty     Rate       Amount",
    "Emergency boiler service - lead technician T. Walsh  3.5 h   $125.00    $437.50",
    "Low-water cutoff probe (LWCO-PROBE)                  1       $72.00     $72.00",
    "Oil burner nozzle 0.75 GPH 80deg (NZ-075-80A)        1       $14.00     $14.00",
    "",
    "Subtotal                                                                 $523.50",
    "Notes: LWCO probe fouled and tripped the boiler at ~03:00. Probe and nozzle replaced,",
    "heat restored 10:45. Recommend boiler replacement planning (unit installed 1998).",
    "",
    "In-house helper (A. Baptiste, 3.0 h) is billed internally, not on this invoice.",
])

print(f"sensor readings: {n_readings:,} rows in {len(rows)} sensors")
print(f"tenant requests: {len(reqs):,} texts ({sum(r['language']=='es' for r in reqs)} in Spanish)")
print("pdfs: 2")
