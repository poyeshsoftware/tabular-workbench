# Tabular Workbench

Use these tools when two exports disagree, a supplier changes its headings or an import rejects a file. Each tool runs locally and can be used on its own. The examples use fictional inventory records.

| Task | Tool |
|---|---|
| Keep all duplicate rows when comparing snapshots | [Clojure](reconcile) · [Clojars](https://clojars.org/org.clojars.poyeshsoftware/reconcile-keys) |
| Count invalid records while keeping a small error sample | [Elixir](contract) · [HexDocs](https://row-contract.hexdocs.pm/readme.html) |
| Find gaps between imported ranges | [Racket](intervals) · [Catalog](https://pkgs.racket-lang.org/package/interval-gaps) |
| Check the width of parsed records | [Perl source and POD](perl/lib/Text/CSV/WidthCheck.pm) |
| Compare sorted exports in one pass | [Dart sorted_row_diff](diff) |
| Compare yesterday’s inventory with today’s export | [Python CLI and library](python) |
| Map inconsistent header names before importing rows | [JavaScript and TypeScript](headers) |
| Stream large files and reject incomplete records | [PHP and Composer](https://packagist.org/packages/poyeshsoftware/tabular-import) |
| Check required cells and duplicate business keys | [Go](rowcheck) |
| Profile missing values and numeric ranges | [Dart](dart) |
| Summarize an iterable by several dimensions | [PHP totals](https://packagist.org/packages/poyeshsoftware/tabular-totals) |
| Compare rolling averages with missing dates | [.NET 8](daily) |
| Export only approved columns | [Ruby](ruby) |
| Identify delimiters without silently guessing ties | [Rust CLI and library](rust) · [crates.io](https://crates.io/crates/dialect-probe) |

## Trace a missing delivery

[Work through a six-record dispatch file](examples/dispatch). Every row has
the right width, but one batch is missing and another shipped more than
ordered. The walkthrough includes independent examples for Perl, Racket,
Elixir, Clojure, Lua and D. Each example includes the expected result.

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

## Diagnose a new supplier feed

1. Start with `dialect-probe --json input.csv` to see which separators produce consistent records. If two fit, check the supplier’s column specification.
2. Review the header plan before importing data. A new field may be harmless. Two aliases for the same required column need an explicit decision.
3. Check record widths, blank business keys and repeated IDs. A repeated key is only a problem when the full identifying combination repeats.
4. Compare the accepted export to the previous snapshot and inspect schema changes before acting on row counts.

These steps describe decisions, not a required installation sequence. A PHP application can use the Composer packages directly, while a command-line user can combine the Rust executable and the Python script.

## Contributing an example

Send a minimal synthetic input, your command or function call, the observed result and the expected output. Include the separator, encoding and exact package version. Keep quoted line breaks intact. Never post production exports or access credentials.
