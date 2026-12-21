# Meesho Supply Chain: Supplier Performance Monitoring

Data analyst internship project (Cynaris, simulated client: Meesho, e-commerce, Bangalore).

## Project goal
Build a supplier performance monitoring system from 18 months of purchase order data:
- Calculate **OTIF** (On-Time In-Full), defect rate and lead-time variance per supplier
- Build a **Power BI** dashboard with drill-down: supplier, product category, month
- Alert when OTIF falls **below 85%**
- Tier suppliers A / B / C

**Skills:** SQL, Power BI, DAX, Supply Chain Analytics, Excel, Python

## Folder structure
- `week1/`: stakeholder brief, data inventory, cleaned data
- `week2/`: (coming) EDA and KPIs

## Week 1: Stakeholder brief and data inventory (approved)

**Five analytical questions**
1. Which suppliers are below 85% OTIF, and in which months?
2. Do orders fail more because of late delivery or missing quantity?
3. Which suppliers and product categories have the highest defect rates?
4. Which suppliers have the most variable lead times?
5. Which suppliers are Grade A, B or C, and how has performance changed?

**Data sources**
- `da_journey_records.csv`: purchase orders, 110 rows, Apr 2025 to Sep 2026
- `da_ridership_summary.csv`: monthly supplier summary, 90 rows, 5 suppliers, 4,660 shipments
- `da_bus_routes.csv`: delivery routes, 20 rows

**Key findings**
- No missing values or duplicate rows
- Two lead-time errors found and corrected (PO-2025-0010, PO-2025-0036)
- OTIF is 70.0% in the order file but 85.5% in the monthly summary
- The gap is not caused by suppliers S006 to S010; a plan to reconcile the two files is in the data inventory document
- OTIF verified by hand on 3 sample orders

**Files in week1/**
- `Week1_Data_Inventory_Expanded.docx`: stakeholder brief, five questions, data inventory, OTIF discrepancy plan
- `Client_project_week_1.xlsx`: cleaned data (PO_Clean, Supplier_Monthly, Routes)
- `Meesho_supply_chain_week_1.docx`: Week 1 write-up

## Tools
Excel (manual checks), Python with pandas and matplotlib (profiling, run with an AI assistant), Git and GitHub.
