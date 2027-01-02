# OTIF Pipeline: Meesho Supply Chain (Week 3)

A repeatable Python pipeline that checks the purchase order data, calculates baseline OTIF
(On-Time In-Full) metrics and picks three orders for a manual check.

## Requirements
- Python 3.9 or newer
- pandas (`pip install -r requirements.txt`)

## Folder contents
| File | Purpose |
|---|---|
| `otif_pipeline.py` | The pipeline (one command runs everything) |
| `test_otif_pipeline.py` | 22 unit tests |
| `p205_purchase_orders.csv` | Input data (9,000 purchase orders) |
| `output/` | Results created by the pipeline |
| `requirements.txt` | Libraries needed |

## How to run
```
python otif_pipeline.py
```
Optional: `python otif_pipeline.py --input path\to\file.csv --out results`

## How to test
```
python -m unittest -v test_otif_pipeline
```
Expected last lines: `Ran 22 tests ... OK`

## Input columns (p205_purchase_orders.csv)
| Column | Meaning |
|---|---|
| po_id | Purchase order ID (PO0001 to PO9000) |
| supplier_id | Supplier ID (SUP0001 to SUP0040) |
| category_id | Product category ID (CAT0001 to CAT0006) |
| order_date | Date the order was placed |
| committed_delivery_date | Promised delivery date |
| actual_delivery_date | Date the order arrived |
| ordered_qty / received_qty | Units ordered / units received |
| defect_qty | Defective units received |
| on_time, in_full, otif | File flags (1 or 0). The pipeline recalculates them and compares |

## Business rules used
- **On time:** actual delivery date is on or before the committed date (delivery on the promised day counts as on time).
- **In full:** received quantity is at least the ordered quantity (no tolerance).
- **OTIF:** 1 only if on time AND in full. OTIF % = OTIF orders / all orders.
- **Defect rate:** total defect units / total received units.
- **Alert:** a supplier is flagged ALERT when OTIF is below 85% (exactly 85% is OK).
- **Outliers:** found with the IQR rule (below Q1 - 1.5 x IQR or above Q3 + 1.5 x IQR). They are reported, never removed.

## What the pipeline does (in order)
1. `load()`: read the CSV and convert the date columns.
2. `derive()`: recalculate on time, in full and OTIF from raw dates and quantities; add days late, lead time, short quantity and order month.
3. `quality_checks()`: 13 pass/fail checks (completeness, validity, consistency).
4. `outliers()`: count outliers in five columns.
5. `overall_metrics()` and `group_metrics()`: baseline numbers overall and by supplier, category and month.
6. `manual_samples()`: pick one pass, one late-only and one short-only order (the first match by po_id, so it is repeatable).
7. Save all results as CSV files in `output/`.

## Output files
| File | Contents |
|---|---|
| dq_checks.csv | The 13 data-quality checks and their results |
| outliers.csv | Limits and outlier counts (kept, not removed) |
| baseline_overall.csv | Headline metrics (OTIF 72.31%, on-time 79.09%, in-full 90.23%, defect rate 1.88%) |
| baseline_by_supplier.csv | Metrics per supplier with the ALERT flag |
| baseline_by_category.csv | Metrics per category |
| baseline_by_month.csv | Metrics per order month (November 2026 is a partial month) |
| manual_samples.csv | The three orders for the hand check |
| clean_purchase_orders.csv | The full table with the calculated columns |

## Known assumptions to confirm with the client
- In full has no tolerance. A 5% tolerance would change OTIF from 72.31% to 72.63%.
- Every order has a 10-day promised window.
- November 2026 contains orders only up to 15 November.

## Change log
- Week 3: first version of the pipeline.
- Week 4: added 22 unit tests, this README and requirements.txt (reviewer feedback on reproducibility).
