// Power Query (M) pipeline: combine the 4 regional CSV files, clean them and add Year and Quarter.
// How to use: Excel > Data > Get Data > From Other Sources > Blank Query > Home > Advanced Editor,
// delete everything, paste this code, change the folder path in the Source step, then click Done.
let
    // 1. Read every file in the folder (change this path to where you saved csv_source)
    Source = Folder.Files("C:\Users\HP\Documents\excel-analysis\csv_source"),

    // 2. Keep only .csv files
    CsvOnly = Table.SelectRows(Source, each Text.EndsWith([Name], ".csv")),

    // 3. Parse each file and use its first row as the headers
    Parsed = Table.AddColumn(
        CsvOnly,
        "Data",
        each Table.PromoteHeaders(
            Csv.Document([Content], [Delimiter = ",", Encoding = 65001]),
            [PromoteAllScalars = true]
        )
    ),

    // 4. Stack all the files into one table
    Combined = Table.Combine(Parsed[Data]),

    // 5. Set the data types
    Typed = Table.TransformColumnTypes(
        Combined,
        {
            {"Order ID", type text},
            {"Order Date", type date},
            {"Region", type text},
            {"Category", type text},
            {"Product", type text},
            {"Quantity", Int64.Type},
            {"Unit Price", type number},
            {"Discount %", Int64.Type},
            {"Revenue", type number},
            {"Profit", type number}
        },
        "en-US"
    ),

    // 6. Remove extra spaces from the text columns
    Trimmed = Table.TransformColumns(
        Typed,
        {{"Region", Text.Trim, type text}, {"Category", Text.Trim, type text}, {"Product", Text.Trim, type text}}
    ),

    // 7. Remove duplicate rows
    NoDuplicates = Table.Distinct(Trimmed),

    // 8. Add Year and Quarter (for example 2025-Q1)
    WithYear = Table.AddColumn(NoDuplicates, "Year", each Date.Year([Order Date]), Int64.Type),
    WithQuarter = Table.AddColumn(
        WithYear,
        "Quarter",
        each Text.From(Date.Year([Order Date])) & "-Q" & Text.From(Date.QuarterOfYear([Order Date])),
        type text
    ),

    // 9. Sort by date
    Sorted = Table.Sort(WithQuarter, {{"Order Date", Order.Ascending}})
in
    Sorted
