# Tabular Workbench

Small, independent tools for checking everyday CSV imports. Each runs locally. The examples use fictional inventory records.

| Task | Tool |
|---|---|
| Compare yesterday’s inventory with today’s export | [Python CLI and library](python) |
| Map inconsistent header names before importing rows | [JavaScript and TypeScript](headers) |
| Stream large files and reject incomplete records | [PHP and Composer](https://packagist.org/packages/poyeshsoftware/tabular-import) |
| Check required cells and duplicate business keys | [Go](rowcheck) |
| Profile missing values and numeric ranges | [Dart](dart) |

## Try a comparison in a minute

From a checkout with Python 3.10 or newer, run

```sh
python3 python/tabular_changes.py examples/before.csv examples/after.csv --key sku --key region --ignore updated --format html > report.html
```

Open report.html in your browser. The German stock for item 001 went from 12 to 7. Mint disappeared and Ginger arrived. The French record for item 001 is still present. Using only the SKU would merge two different locations, so the tool refuses that comparison.

The [sample inputs](examples) include commas in names, accented text, leading zeros and reordered columns. Use rejected.csv to test missing values and uneven rows. Keep real exports and generated reports outside a public checkout.
