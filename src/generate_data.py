"""Generate synthetic FreshFields source files into data/. Standard library only."""
import csv
import random
from collections import defaultdict
from datetime import date, datetime, time, timedelta
from pathlib import Path

random.seed(42)                      # same seed = same data every run
RUN = date(2026, 12, 24)             # the "today" of the dataset
START = RUN - timedelta(days=29)     # 30 days of history
END = RUN + timedelta(days=14)       # 14 days of planned production
TOMORROW = RUN + timedelta(days=1)
OUT = Path("data")
ONE = timedelta(days=1)


def days(first, last):
    while first <= last:
        yield first
        first += ONE


# ---------- 1. Reference data ----------
facility = {"WH01": "Facility A", "WH02": "Facility B"}
warehouses = [[w, f"{f} Warehouse", f] for w, f in facility.items()]
lines = [[f"L{i:02}", f"Line {i}", "Facility A" if i <= 3 else "Facility B"] for i in range(1, 7)]
line_wh = {l[0]: "WH01" if l[2] == "Facility A" else "WH02" for l in lines}
suppliers = {f"S{i:03}": random.randint(2, 7) for i in range(1, 46)}   # code -> lead days

materials = {}
for i in range(1, 301):
    code = f"M{i:04}"
    packaging = i > 240
    materials[code] = {
        "name": f"{'Packaging' if packaging else 'Ingredient'} {i}",
        "type": "packaging" if packaging else "ingredient",
        "uom": "each" if packaging else random.choice(["kg", "kg", "litre"]),
        "supplier": random.choice(list(suppliers)),
        "cost": round(random.uniform(0.03, 0.4) if packaging else random.uniform(0.5, 8), 4),
        # None = never expires
        "life": (None if i % 2 else 365) if packaging else random.randint(25, 120),
    }
for code, name, uom in [("M0001", "Pasta", "kg"), ("M0002", "Chicken", "kg"),
                        ("M0003", "Mushrooms", "kg"), ("M0004", "Cream", "litre"),
                        ("M0241", "Pasta Tray", "each")]:
    materials[code].update(name=name, uom=uom)
materials["M0002"]["life"] = 30

categories = ["Ready meals", "Bakery", "Sauces", "Chilled foods"]
products = {f"P{i:04}": [f"Product {i}", categories[i % 4]] for i in range(1, 121)}
products["P0001"] = ["Chicken & Mushroom Pasta", "Ready meals"]

ingredients = [m for m, v in materials.items() if v["type"] == "ingredient" and m != "M0002"]
packs = [m for m, v in materials.items() if v["type"] == "packaging"]
bom = {}
for p in products:
    bom[p] = {m: round(random.uniform(0.005, 0.12), 6)
              for m in random.sample(ingredients, random.randint(3, 6))}
    bom[p][random.choice(packs)] = 1
bom["P0001"] = {"M0001": 0.1, "M0002": 0.12, "M0003": 0.04, "M0004": 0.05, "M0241": 1}

# ---------- 2. Production plan ----------
plan = []   # [order_id, product, line, start, finish, qty]
for d in days(START, END):
    for line in line_wh:
        for hour in (6, 14):
            product = random.choice(list(products)[1:])
            qty = random.randrange(500, 3001, 100)
            if d == TOMORROW and line == "L01" and hour == 6:
                product, qty, hour = "P0001", 5000, 5      # the brief's example
            begin = datetime.combine(d, time(hour))
            plan.append([f"PO{len(plan) + 1:05}", product, line, begin,
                         begin + timedelta(hours=7), qty])

need = defaultdict(float)     # (warehouse, material, date) -> planned requirement
for _, product, line, begin, _, qty in plan:
    for m, per_unit in bom[product].items():
        need[line_wh[line], m, begin.date()] += qty * per_unit

# ---------- 3. Day-by-day stock simulation ----------
batches = {}                    # (material, batch) -> [supplier, received, expiry]
stock = defaultdict(dict)       # (warehouse, material) -> {batch: quantity}
pos, moves, inventory, actuals, consumption = [], [], [], [], []


def new_batch(material, received, expiry="default"):
    number = f"B{len(batches) + 1:06}"
    info = materials[material]
    if expiry == "default":
        expiry = received + timedelta(days=info["life"]) if info["life"] else None
    batches[material, number] = [info["supplier"], received, expiry]
    return number


def move(d, wh, m, batch, kind, qty):
    qty = round(qty, 3)
    if qty:
        moves.append([f"MV{len(moves) + 1:07}", d, wh, m, batch, kind, qty])
        stock[wh, m][batch] = round(stock[wh, m].get(batch, 0) + qty, 3)


def usable(wh, m, d):
    """Unexpired batches, earliest expiry first (FEFO)."""
    good = [b for b, q in stock[wh, m].items()
            if q > 0 and (batches[m, b][2] is None or batches[m, b][2] >= d)]
    return sorted(good, key=lambda b: batches[m, b][2] or date.max)


for wh in facility:             # opening stock
    for m in materials:
        cover = sum(need[wh, m, d] for d in days(START, START + 14 * ONE))
        stock[wh, m][new_batch(m, START - 3 * ONE)] = round(cover * 1.2 + 50, 3)
for m in random.sample(ingredients, 8):      # some already-expired stock
    old = new_batch(m, START - 60 * ONE, START - 5 * ONE)
    stock["WH01", m][old] = round(random.uniform(10, 80), 3)

for d in days(START, RUN):
    for po in pos:              # receive deliveries due today
        if po[6] == d:
            move(d, po[4], po[3], new_batch(po[3], d), "receipt", po[7])
            po[8] = po[7]
    for order_id, product, line, begin, finish, qty in plan:
        if begin.date() != d:
            continue
        wh = line_wh[line]
        made = round(qty * random.uniform(0.92, 1.02))
        actuals.append([order_id, made, finish + timedelta(minutes=random.randint(-30, 60))])
        for m, per_unit in bom[product].items():
            remaining = made * per_unit
            waste_rate = random.uniform(0, 0.03)
            for b in usable(wh, m, d):
                take = round(min(stock[wh, m][b] / (1 + waste_rate), remaining), 3)
                if take <= 0:
                    continue
                waste = round(min(take * waste_rate, stock[wh, m][b] - take), 3)
                consumption.append([order_id, m, b, d, take, waste])
                move(d, wh, m, b, "consumption", -take)
                move(d, wh, m, b, "waste", -waste)
                remaining -= take
                if remaining <= 0.001:
                    break
    for wh in facility:         # reorder when cover runs low
        for m, info in materials.items():
            lead = suppliers[info["supplier"]]
            on_order = sum(p[7] - p[8] for p in pos if p[3] == m and p[4] == wh)
            position = sum(stock[wh, m][b] for b in usable(wh, m, d)) + on_order
            target = sum(need[wh, m, x] for x in days(d + ONE, d + (lead + 14) * ONE))
            if position < target * 1.1:
                top_up = sum(need[wh, m, x] for x in days(d + ONE, d + (lead + 21) * ONE))
                pos.append([f"P{len(pos) + 1:06}", 1, info["supplier"], m, wh, d,
                            d + lead * ONE, round(top_up * 1.1 - position, 3), 0])

    if d == RUN:                # plant the chicken shortage from the BRD
        for b, q in list(stock["WH01", "M0002"].items()):
            move(d, "WH01", "M0002", b, "adjustment", -q)
        chicken = new_batch("M0002", d - 5 * ONE, d + 20 * ONE)
        move(d, "WH01", "M0002", chicken, "adjustment", 500)
        pos = [p for p in pos if not (p[3] == "M0002" and p[4] == "WH01" and p[6] > RUN)]
        pos.append(["P999999", 1, materials["M0002"]["supplier"], "M0002", "WH01",
                    RUN - 2 * ONE, TOMORROW, 100, 0])

    for (wh, m), held in stock.items():      # end-of-day snapshot
        for b, q in held.items():
            if q <= 0:
                continue
            reserved = round(q * random.uniform(0, 0.1), 3)
            blocked = round(q * 0.05, 3) if random.random() < 0.02 else 0
            if d == RUN and (wh, m) == ("WH01", "M0002"):
                reserved, blocked = 40, 10
            inventory.append([d, wh, m, b, q, reserved, blocked])

demand = []
for d in days(START, END):
    for p in products:
        demand.append([p, d, "forecast", START - 7 * ONE, random.randrange(0, 600, 10)])
        if random.random() < 0.2:
            demand.append([p, d, "order", START - ONE, random.randrange(50, 500, 10)])

# ---------- 4. Deliberate data errors, so quality checks can be proven ----------
duplicates = random.sample(inventory, 200)
inventory += [list(r) for r in duplicates]
inventory.append(["2026-02-31", "WH01", "M0001", "B000001", 10, 0, 0])      # bad date
inventory.append([RUN, "WH01", "M9999", "B000001", 10, 0, 0])               # unknown material
moves.append(["MV9999999", RUN, "WH01", "M0001", "B000001", "recieved", 5])  # bad type
pos.append(["P888888", 1, "S001", "M0001", "WH01", RUN, TOMORROW, -5, 0])    # negative qty
plan.append(["PO99999", "P9999", "L01", datetime.combine(TOMORROW, time(9)),
             datetime.combine(TOMORROW, time(12)), 100])                     # unknown product

# ---------- 5. Write the CSV files ----------
def write(name, header, rows):
    with open(OUT / f"{name}.csv", "w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(header.split(","))
        writer.writerows(rows)
    print(f"{name:22}{len(rows):>8,} rows")


OUT.mkdir(exist_ok=True)
write("products", "product_code,product_name,category", [[k, *v] for k, v in products.items()])
write("raw_materials", "material_code,material_name,material_type,unit_of_measure",
      [[k, v["name"], v["type"], v["uom"]] for k, v in materials.items()])
write("suppliers", "supplier_code,supplier_name,lead_time_days",
      [[k, f"Supplier {k[1:]}", v] for k, v in suppliers.items()])
write("warehouses", "warehouse_code,warehouse_name,facility", warehouses)
write("production_lines", "line_code,line_name,facility", lines)
write("bill_of_materials", "product_code,material_code,quantity_per_unit",
      [[p, m, q] for p, items in bom.items() for m, q in items.items()])
write("material_costs", "material_code,effective_date,unit_cost",
      [[m, START, v["cost"]] for m, v in materials.items()])
write("batches", "material_code,batch_number,supplier_code,received_date,expiry_date",
      [[*k, *v] for k, v in batches.items()])
write("inventory", "snapshot_date,warehouse_code,material_code,batch_number,"
      "on_hand_qty,reserved_qty,quarantined_qty", inventory)
write("stock_movements", "movement_id,movement_date,warehouse_code,material_code,"
      "batch_number,movement_type,quantity", moves)
write("purchase_orders", "po_number,po_line,supplier_code,material_code,warehouse_code,"
      "order_date,due_date,ordered_qty,received_qty", pos)
write("production_plan", "production_order_id,product_code,line_code,planned_start,"
      "planned_finish,planned_qty", plan)
write("production_actuals", "production_order_id,actual_qty,actual_finish", actuals)
write("material_consumption", "production_order_id,material_code,batch_number,"
      "consumption_date,consumed_qty,wasted_qty", consumption)
write("customer_demand", "product_code,demand_date,demand_type,issued_date,demand_qty", demand)