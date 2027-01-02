"""
Unit tests for otif_pipeline.py

Run from the week3 folder:   python -m unittest -v test_otif_pipeline
Each test checks one rule of the pipeline, using small made-up tables whose
answers are known in advance. The last tests use the real data file (skipped
if p205_purchase_orders.csv is not in the same folder).
"""
import unittest
from pathlib import Path
import pandas as pd
import otif_pipeline as p

REAL_FILE = Path("p205_purchase_orders.csv")


def make_df(rows):
    """rows = list of (committed, actual, ordered, received, defects)."""
    recs = []
    for i, (com, act, od, rc, df_) in enumerate(rows, 1):
        recs.append({"po_id": f"PO{i:04d}", "supplier_id": "SUP0001", "category_id": "CAT0001",
                     "order_date": "2026-01-01", "committed_delivery_date": com,
                     "actual_delivery_date": act, "ordered_qty": od, "received_qty": rc,
                     "defect_qty": df_, "on_time": 0, "in_full": 0, "otif": 0})
    df = pd.DataFrame(recs)
    for c in ["order_date", "committed_delivery_date", "actual_delivery_date"]:
        df[c] = pd.to_datetime(df[c])
    return p.derive(df)


class TestOtifRules(unittest.TestCase):
    def test_delivery_on_promised_day_is_on_time(self):
        df = make_df([("2026-01-10", "2026-01-10", 100, 100, 0)])
        self.assertEqual(df.loc[0, "on_time_calc"], 1)

    def test_one_day_late_is_not_on_time(self):
        df = make_df([("2026-01-10", "2026-01-11", 100, 100, 0)])
        self.assertEqual(df.loc[0, "on_time_calc"], 0)
        self.assertEqual(df.loc[0, "days_late"], 1)

    def test_early_delivery_is_on_time_with_negative_days_late(self):
        df = make_df([("2026-01-10", "2026-01-07", 100, 100, 0)])
        self.assertEqual(df.loc[0, "on_time_calc"], 1)
        self.assertEqual(df.loc[0, "days_late"], -3)

    def test_exact_quantity_is_in_full(self):
        df = make_df([("2026-01-10", "2026-01-10", 100, 100, 0)])
        self.assertEqual(df.loc[0, "in_full_calc"], 1)

    def test_one_unit_short_is_not_in_full(self):
        df = make_df([("2026-01-10", "2026-01-10", 100, 99, 0)])
        self.assertEqual(df.loc[0, "in_full_calc"], 0)
        self.assertEqual(df.loc[0, "short_qty"], 1)

    def test_otif_needs_both_on_time_and_in_full(self):
        df = make_df([("2026-01-10", "2026-01-10", 100, 100, 0),   # pass
                      ("2026-01-10", "2026-01-12", 100, 100, 0),   # late only
                      ("2026-01-10", "2026-01-10", 100, 90, 0),    # short only
                      ("2026-01-10", "2026-01-12", 100, 90, 0)])   # late and short
        self.assertEqual(df["otif_calc"].tolist(), [1, 0, 0, 0])

    def test_lead_time_is_order_to_delivery(self):
        df = make_df([("2026-01-10", "2026-01-08", 100, 100, 0)])
        self.assertEqual(df.loc[0, "lead_time_days"], 7)


class TestQualityChecks(unittest.TestCase):
    def result(self, df, name):
        qc = p.quality_checks(df)
        return qc.loc[qc["check"] == name, "result"].iloc[0]

    def test_clean_data_passes_all_checks(self):
        df = make_df([("2026-01-10", "2026-01-10", 100, 100, 0)])
        df["on_time"], df["in_full"], df["otif"] = 1, 1, 1
        self.assertTrue((p.quality_checks(df)["result"] == "PASS").all())

    def test_delivery_before_order_is_caught(self):
        df = make_df([("2026-01-10", "2025-12-30", 100, 100, 0)])
        self.assertEqual(self.result(df, "Delivery is not before order date"), "FAIL")

    def test_received_more_than_ordered_is_caught(self):
        df = make_df([("2026-01-10", "2026-01-10", 100, 120, 0)])
        self.assertEqual(self.result(df, "Received is not more than ordered"), "FAIL")

    def test_wrong_flag_in_file_is_caught(self):
        df = make_df([("2026-01-10", "2026-01-12", 100, 100, 0)])   # late, so on_time should be 0
        df["on_time"] = 1                                          # but the file says 1
        self.assertEqual(self.result(df, "on_time flag matches the dates"), "FAIL")

    def test_missing_value_is_caught(self):
        df = make_df([("2026-01-10", "2026-01-10", 100, 100, 0)])
        df.loc[0, "received_qty"] = None
        self.assertEqual(self.result(df, "No missing values"), "FAIL")


class TestMetrics(unittest.TestCase):
    def supplier_rows(self, n_pass, n_fail):
        rows = [("2026-01-10", "2026-01-10", 100, 100, 0)] * n_pass
        rows += [("2026-01-10", "2026-01-12", 100, 100, 0)] * n_fail
        return make_df(rows)

    def test_supplier_at_exactly_85_percent_is_ok(self):
        g = p.group_metrics(self.supplier_rows(17, 3), "supplier_id")   # 17 of 20 = 85%
        self.assertEqual(g.loc[0, "otif_pct"], 85.0)
        self.assertEqual(g.loc[0, "alert_otif_below_85"], "OK")

    def test_supplier_below_85_percent_gets_alert(self):
        g = p.group_metrics(self.supplier_rows(16, 4), "supplier_id")   # 16 of 20 = 80%
        self.assertEqual(g.loc[0, "alert_otif_below_85"], "ALERT")

    def test_defect_rate_is_defect_units_over_received_units(self):
        df = make_df([("2026-01-10", "2026-01-10", 100, 100, 5),
                      ("2026-01-10", "2026-01-10", 100, 100, 5)])
        m = p.overall_metrics(df).set_index("metric")["value"]
        self.assertEqual(m["defect_rate_pct"], 5.0)

    def test_manual_samples_cover_pass_late_and_short(self):
        df = make_df([("2026-01-10", "2026-01-12", 100, 100, 0),
                      ("2026-01-10", "2026-01-10", 100, 100, 0),
                      ("2026-01-10", "2026-01-10", 100, 90, 0)])
        s = p.manual_samples(df)
        self.assertEqual(len(s), 3)
        self.assertEqual(s["otif_calc"].tolist(), [1, 0, 0])

    def test_same_input_gives_same_output(self):
        df = make_df([("2026-01-10", "2026-01-10", 100, 100, 0),
                      ("2026-01-10", "2026-01-12", 100, 90, 3)])
        a = p.group_metrics(df, "supplier_id")
        b = p.group_metrics(df, "supplier_id")
        pd.testing.assert_frame_equal(a, b)


@unittest.skipUnless(REAL_FILE.exists(), "real data file not found")
class TestRealData(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.df = p.derive(p.load(REAL_FILE))

    def test_row_count(self):
        self.assertEqual(len(self.df), 9000)

    def test_baseline_otif_is_72_31_percent(self):
        m = p.overall_metrics(self.df).set_index("metric")["value"]
        self.assertEqual(m["otif_pct"], 72.31)
        self.assertEqual(int(self.df["otif_calc"].sum()), 6508)

    def test_all_13_quality_checks_pass(self):
        qc = p.quality_checks(self.df)
        self.assertEqual(len(qc), 13)
        self.assertTrue((qc["result"] == "PASS").all())

    def test_26_of_40_suppliers_are_below_85_percent(self):
        g = p.group_metrics(self.df, "supplier_id")
        self.assertEqual(len(g), 40)
        self.assertEqual(int((g["alert_otif_below_85"] == "ALERT").sum()), 26)

    def test_three_manual_samples_are_the_expected_orders(self):
        s = p.manual_samples(self.df)
        self.assertEqual(s["po_id"].tolist(), ["PO0001", "PO0008", "PO0011"])
        self.assertEqual(s["otif_calc"].tolist(), [1, 0, 0])


if __name__ == "__main__":
    unittest.main(verbosity=2)
