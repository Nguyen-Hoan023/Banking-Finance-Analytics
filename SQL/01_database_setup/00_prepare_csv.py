"""Create two local import files without payment credentials or home location."""
import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DEST = ROOT / "Import"
FIELDS = {
    "users_data": (
        "id current_age retirement_age birth_year birth_month gender "
        "per_capita_income yearly_income total_debt credit_score num_credit_cards"
    ).split(),
    "cards_data": (
        "id client_id card_brand card_type expires has_chip num_cards_issued "
        "credit_limit acct_open_date year_pin_last_changed"
    ).split(),
}


def prepare(name, fields):
    source = ROOT / "Raw data" / f"{name}.xlsx - {name}.csv"
    target = DEST / f"{name}.csv"
    with source.open(encoding="utf-8-sig", newline="") as f:
        reader = csv.DictReader(f)
        if not reader.fieldnames or not set(fields).issubset(reader.fieldnames):
            raise ValueError(f"Check columns in {source.name}")
        rows = []
        for r in reader:
            if None in r or any(r[k] is None for k in fields):
                raise ValueError(f"Check CSV structure at line {reader.line_num}")
            rows.append([r[k] for k in fields])
    if target.exists():
        with target.open(encoding="utf-8", newline="") as f:
            if list(csv.reader(f)) != [fields, *rows]:
                raise FileExistsError(f"Different data already exists in {target}")
    else:
        with target.open("x", encoding="utf-8", newline="") as f:
            writer = csv.writer(f)
            writer.writerow(fields)
            writer.writerows(rows)
    print(f"{target.name}: {len(rows)} rows, {len(fields)} columns")


if __name__ == "__main__":
    DEST.mkdir(exist_ok=True)
    for table, columns in FIELDS.items():
        prepare(table, columns)
