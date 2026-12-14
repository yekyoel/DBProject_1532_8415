"""Compare the integrated ERD and DSD (ERDPlus files) with the real database schema.

Usage:  python check_diagrams.py <container> <database> <user>
Example: python check_diagrams.py PostgreSQL_DB college_stage_c yoel

DSD: every table, column, primary key and foreign key must match the database.
ERD: the attributes of every entity must equal the table columns that are not
     foreign keys, and every foreign key must appear as a relationship or as a
     supertype/subtype link.
"""
import json
import pathlib
import subprocess
import sys

DIAGRAMS = pathlib.Path(__file__).resolve().parent.parent / "ERD&DSD"


def query(sql):
    container, database, user = sys.argv[1:4]
    result = subprocess.run(
        ["docker", "exec", "-i", container, "psql", "-U", user, "-d", database, "-At", "-F", "|"],
        input=sql, capture_output=True, text=True, encoding="utf-8", check=True)
    return [line.split("|") for line in result.stdout.splitlines()]


def load(name):
    data = json.loads((DIAGRAMS / name).read_text(encoding="utf-8"))["data"]
    return data["nodes"], data["edges"]


def names(column_list):
    return """(SELECT string_agg(a.attname, ',' ORDER BY u.o)
               FROM unnest(c.%s) WITH ORDINALITY u(n, o)
               JOIN pg_attribute a ON a.attrelid = c.%s AND a.attnum = u.n)""" % column_list


# ---- the database -----------------------------------------------------------
columns, primary, foreign = {}, {}, set()
for table, column in query("""SELECT c.relname, a.attname
        FROM pg_class c JOIN pg_attribute a ON a.attrelid = c.oid
        WHERE c.relnamespace = 'public'::regnamespace AND c.relkind = 'r'
          AND a.attnum > 0 AND NOT a.attisdropped;"""):
    columns.setdefault(table, set()).add(column)
for table, cols in query(f"""SELECT c.conrelid::regclass, {names(('conkey', 'conrelid'))}
        FROM pg_constraint c
        WHERE c.connamespace = 'public'::regnamespace AND c.contype = 'p';"""):
    primary[table] = set(cols.split(","))
for table, cols, parent in query(f"""SELECT c.conrelid::regclass, {names(('conkey', 'conrelid'))},
               c.confrelid::regclass
        FROM pg_constraint c
        WHERE c.connamespace = 'public'::regnamespace AND c.contype = 'f';"""):
    foreign.add((table, cols, parent))

problems = []

# ---- DSD --------------------------------------------------------------------
nodes, _ = load("Integrated_DSD.erdplus")
table_of = {n["id"]: n["data"]["label"].lower() for n in nodes}
dsd_foreign = set()
for node in nodes:
    table, cols, key = table_of[node["id"]], set(), set()
    for column in node["data"]["columns"]:
        if column.get("isForeignKey"):
            props = column["foreignKeyProps"]
            parts = [c["name"].lower() for c in props["columns"]]
            dsd_foreign.add((table, ",".join(parts), table_of[props["sourceTableId"]]))
        else:
            parts = [column["name"].lower()]
        cols.update(parts)
        if column.get("isPrimaryKey"):
            key.update(parts)
    if cols != columns.get(table):
        problems.append(f"DSD {table}: columns differ {cols ^ columns.get(table, set())}")
    if key != primary.get(table):
        problems.append(f"DSD {table}: primary key differs")
if set(table_of.values()) != set(columns):
    problems.append("DSD: the set of tables differs")
if dsd_foreign != foreign:
    problems.append(f"DSD: foreign keys differ {dsd_foreign ^ foreign}")

# ---- ERD --------------------------------------------------------------------
nodes, edges = load("Integrated_ERD.erdplus")
entity_of = {n["id"]: n["data"]["label"].lower() for n in nodes if n["type"] == "Entity"}
attributes = {e: set() for e in entity_of.values()}
links = set()
for node in nodes:
    if node["type"] == "Attribute":
        attributes[entity_of[node["parentId"]]].add(node["data"]["label"].lower())
    elif node["type"] == "Relationship":
        links.add((entity_of[node["data"]["targetEntityDetails"]["id"]],
                   entity_of[node["data"]["sourceEntityDetails"]["id"]]))
for edge in edges:
    if edge["type"] == "Supertype":
        links.add((entity_of[edge["target"]], entity_of[edge["source"]]))

if set(attributes) != set(columns):
    problems.append("ERD: the set of entities differs from the tables")
for table, cols in columns.items():
    in_foreign = {c for t, fk, _ in foreign if t == table for c in fk.split(",")}
    # A partial key of a weak entity stays visible even when it is part of a foreign key.
    if attributes.get(table) != cols - in_foreign:
        problems.append(f"ERD {table}: attributes differ {attributes.get(table, set()) ^ (cols - in_foreign)}")
database_links = {(t, parent) for t, _, parent in foreign}
# WarehouseStock reaches Warehouse through the composite key (WarehouseID, ZoneCode),
# so the identifying relationship HoldsStock has no foreign key of its own.
derived = {("warehousestock", "warehouse")}
if links != database_links | derived:
    problems.append(f"ERD: relationships differ {links ^ (database_links | derived)}")

print(f"Database : {len(columns)} tables, {sum(map(len, columns.values()))} columns, {len(foreign)} foreign keys")
print(f"DSD      : {len(table_of)} tables, {len(dsd_foreign)} foreign keys")
print(f"ERD      : {len(attributes)} entities, {sum(map(len, attributes.values()))} attributes, "
      f"{len(links)} links (1 of them derived: WarehouseStock - Warehouse)")
print("Result   : " + ("MATCH" if not problems else "DIFFERENT"))
for problem in problems:
    print("  -", problem)
sys.exit(bool(problems))
