"""
OTIF data pipeline: Meesho Supply Chain (Week 3)

What it does (one command, same result every time):
  1. Loads the purchase order file
  2. Runs data-quality checks (pass/fail)
  3. Cleans the data and adds calculated columns
  4. Flags outliers (they are kept, not removed)
  5. Calculates baseline metrics (overall, by supplier, by category, by month)
  6. Picks 3 orders for the manual OTIF check

Run:   python otif_pipeline.py
Needs: pip install pandas
"""
import argparse
from pathlib import Path
import pandas as pd

ALERT_THRESHOLD = 0.85          # alert when OTIF is below 85%
REQUIRED = ["po_id", "supplier_id", "category_id", "order_date", "committed_delivery_date",
            "actual_delivery_date", "ordered_qty", "received_qty", "defect_qty",
            "on_time", "in_full", "otif"]


def load(path):
    df = pd.read_csv(path)
    missing = [c for c in REQUIRED if c not in df.columns]
    if missing:
        raise SystemExit(f"Missing columns: {missing}")
    for c in ["order_date", "committed_delivery_date", "actual_delivery_date"]:
        df[c] = pd.to_datetime(df[c], errors="coerce")
    return df


def derive(df):
    """Recalculate everything from raw dates and quantities (do not trust the flags)."""
    df = df.copy()
    df["days_late"] = (df["actual_delivery_date"] - df["committed_delivery_date"]).dt.days
    df["lead_time_days"] = (df["actual_delivery_date"] - df["order_date"]).dt.days
    df["on_time_calc"] = (df["days_late"] <= 0).astype(int)
    df["in_full_calc"] = (df["received_qty"] >= df["ordered_qty"]).astype(int)
    df["otif_calc"] = df["on_time_calc"] * df["in_full_calc"]
    df["short_qty"] = (df["ordered_qty"] - df["received_qty"]).clip(lower=0)
    df["order_month"] = df["order_date"].dt.to_period("M").astype(str)
    return df


def quality_checks(df):
    checks = [
        ("No missing values", df[REQUIRED].isna().sum().sum()),
        ("No duplicate rows", df.duplicated().sum()),
        ("po_id is unique", df["po_id"].duplicated().sum()),
        ("IDs follow the expected format", (~df["po_id"].str.match(r"^PO\d{4}$")).sum()
            + (~df["supplier_id"].str.match(r"^SUP\d{4}$")).sum()
            + (~df["category_id"].str.match(r"^CAT\d{4}$")).sum()),
        ("Dates are valid", df[["order_date", "committed_delivery_date", "actual_delivery_date"]].isna().sum().sum()),
        ("Promised date is not before order date", (df["committed_delivery_date"] < df["order_date"]).sum()),
        ("Delivery is not before order date", (df["actual_delivery_date"] < df["order_date"]).sum()),
        ("Quantities are positive", ((df["ordered_qty"] <= 0) | (df["received_qty"] <= 0)).sum()),
        ("Received is not more than ordered", (df["received_qty"] > df["ordered_qty"]).sum()),
        ("Defects are not more than received", (df["defect_qty"] > df["received_qty"]).sum()),
        ("on_time flag matches the dates", (df["on_time"] != df["on_time_calc"]).sum()),
        ("in_full flag matches the quantities", (df["in_full"] != df["in_full_calc"]).sum()),
        ("otif flag = on_time x in_full", (df["otif"] != df["otif_calc"]).sum()),
    ]
    out = pd.DataFrame(checks, columns=["check", "rows_failing"])
    out["result"] = out["rows_failing"].map(lambda n: "PASS" if n == 0 else "FAIL")
    return out


def outliers(df):
    rows = []
    for c in ["ordered_qty", "received_qty", "defect_qty", "days_late", "lead_time_days"]:
        q1, q3 = df[c].quantile([0.25, 0.75])
        iqr = q3 - q1
        lo, hi = q1 - 1.5 * iqr, q3 + 1.5 * iqr
        n = int(((df[c] < lo) | (df[c] > hi)).sum())
        rows.append([c, round(lo, 1), round(hi, 1), n, "kept"])
    return pd.DataFrame(rows, columns=["column", "lower_limit", "upper_limit", "outliers", "action"])


def group_metrics(df, by):
    g = df.groupby(by).agg(
        orders=("po_id", "size"),
        otif_pct=("otif_calc", "mean"),
        on_time_pct=("on_time_calc", "mean"),
        in_full_pct=("in_full_calc", "mean"),
        avg_days_late=("days_late", "mean"),
        received_units=("received_qty", "sum"),
        defect_units=("defect_qty", "sum"),
    )
    g["defect_rate_pct"] = g["defect_units"] / g["received_units"]
    for c in ["otif_pct", "on_time_pct", "in_full_pct", "defect_rate_pct"]:
        g[c] = (g[c] * 100).round(2)
    g["avg_days_late"] = g["avg_days_late"].round(2)
    g["alert_otif_below_85"] = (g["otif_pct"] < ALERT_THRESHOLD * 100).map({True: "ALERT", False: "OK"})
    return g.drop(columns=["received_units", "defect_units"]).reset_index()


def overall_metrics(df):
    m = {
        "orders": len(df),
        "suppliers": df["supplier_id"].nunique(),
        "categories": df["category_id"].nunique(),
        "first_order_date": df["order_date"].min().date(),
        "last_order_date": df["order_date"].max().date(),
        "otif_pct": round(df["otif_calc"].mean() * 100, 2),
        "on_time_pct": round(df["on_time_calc"].mean() * 100, 2),
        "in_full_pct": round(df["in_full_calc"].mean() * 100, 2),
        "defect_rate_pct": round(df["defect_qty"].sum() / df["received_qty"].sum() * 100, 2),
        "avg_lead_time_days": round(df["lead_time_days"].mean(), 2),
        "avg_days_late": round(df["days_late"].mean(), 2),
        "std_days_late": round(df["days_late"].std(), 2),
        "orders_late": int((df["days_late"] > 0).sum()),
        "orders_short": int((df["short_qty"] > 0).sum()),
    }
    return pd.DataFrame({"metric": list(m), "value": list(m.values())})


def manual_samples(df):
    """One pass, one late-only, one short-only: the first matching order of each (repeatable)."""
    cases = [
        ("Pass (on time and in full)", (df["on_time_calc"] == 1) & (df["in_full_calc"] == 1)),
        ("Fail: late only", (df["on_time_calc"] == 0) & (df["in_full_calc"] == 1)),
        ("Fail: short only", (df["on_time_calc"] == 1) & (df["in_full_calc"] == 0)),
    ]
    parts = []
    for label, mask in cases:
        r = df[mask].sort_values("po_id").head(1).copy()
        r.insert(0, "sample_type", label)
        parts.append(r)
    s = pd.concat(parts)
    s["matches_file_otif"] = (s["otif_calc"] == s["otif"]).map({True: "YES", False: "NO"})
    keep = ["sample_type", "po_id", "supplier_id", "committed_delivery_date", "actual_delivery_date",
            "days_late", "ordered_qty", "received_qty", "on_time_calc", "in_full_calc",
            "otif_calc", "otif", "matches_file_otif"]
    return s[keep]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--input", default=None, help="path to p205_purchase_orders.csv")
    ap.add_argument("--out", default="output")
    a = ap.parse_args()
    if a.input is None:  # look in ./data first, then in the current folder
        for p in ["data/p205_purchase_orders.csv", "p205_purchase_orders.csv"]:
            if Path(p).exists():
                a.input = p
                break
        else:
            raise SystemExit("Could not find p205_purchase_orders.csv. Put it next to this script.")
    out = Path(a.out)
    out.mkdir(exist_ok=True)

    df = derive(load(a.input))
    qc = quality_checks(df)
    qc.to_csv(out / "dq_checks.csv", index=False)
    outliers(df).to_csv(out / "outliers.csv", index=False)
    overall_metrics(df).to_csv(out / "baseline_overall.csv", index=False)
    group_metrics(df, "supplier_id").sort_values("otif_pct").to_csv(out / "baseline_by_supplier.csv", index=False)
    group_metrics(df, "category_id").to_csv(out / "baseline_by_category.csv", index=False)
    group_metrics(df, "order_month").to_csv(out / "baseline_by_month.csv", index=False)
    manual_samples(df).to_csv(out / "manual_samples.csv", index=False)
    df.to_csv(out / "clean_purchase_orders.csv", index=False)

    print(qc.to_string(index=False))
    print()
    print(overall_metrics(df).to_string(index=False))
    print()
    print(manual_samples(df).T.to_string())
    print(f"\nDone. Files saved in: {out.resolve()}")
    if (qc["result"] == "FAIL").any():
        print("WARNING: some data-quality checks failed. See dq_checks.csv")


if __name__ == "__main__":
    main()
