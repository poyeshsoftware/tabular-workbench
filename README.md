# Tabular Workbench

Small, independent tools for checking everyday CSV imports. Each runs locally. The examples use fictional inventory records.

| Task | Tool |
|---|---|
| Compare yesterday’s inventory with today’s export | [Python CLI and library](python) |
| Map inconsistent header names before importing rows | [JavaScript and TypeScript](headers) |
| Stream large files and reject incomplete records | [PHP and Composer](https://packagist.org/packages/poyeshsoftware/tabular-import) |
| Check required cells and duplicate business keys | [Go](rowcheck) |
| Profile missing values and numeric ranges | [Dart](dart) |
| Summarize an iterable by several dimensions | [PHP totals](https://packagist.org/packages/poyeshsoftware/tabular-totals) |
| Export only approved columns | [Ruby](ruby) |
| Identify delimiters without silently guessing ties | [Rust](rust) |

## Try a comparison in a minute

From a checkout with Python 3.10 or newer, run

```sh
python3 python/tabular_changes.py examples/before.csv examples/after.csv --key sku --key region --ignore updated --format html > report.html
```

Open report.html in your browser. The German stock for item 001 went from 12 to 7. Mint disappeared and Ginger arrived. The French record for item 001 is still present. Using only the SKU would merge two different locations, so the tool refuses that comparison.

The [sample inputs](examples) include commas in names, accented text, leading zeros and reordered columns. Use rejected.csv to test missing values and uneven rows. Keep real exports and generated reports outside a public checkout.

## Published packages

Use [JSR](https://jsr.io/@poyeshsoftware/csv-header-plan) for the header mapper, [Go packages](https://pkg.go.dev/github.com/poyeshsoftware/tabular-workbench/rowcheck) for streaming checks and [pub.dev](https://pub.dev/packages/tabular_profile) for the Dart profiler. The two PHP packages install separately with Composer. Download the Python wheel, Ruby gem, Rust archive or JavaScript tarball from [GitHub releases](https://github.com/poyeshsoftware/tabular-workbench/releases).

## Adapt the examples

For a [backgammon](https://boardgammon.com/) session journal, replace sku and region with session and exercise, and stock with minutes. A [chess](https://boardgammon.com/chess/) tournament might instead use event, round and board as keys, with result as the field to compare. Only use anonymized data in public examples.
