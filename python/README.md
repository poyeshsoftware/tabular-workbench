# tabular-changes

Compare two UTF-8 CSV exports by business key, even when records and columns have moved. Requires Python 3.10 or newer. No runtime dependencies.

Install with `python -m pip install ./python` from the repository root. Or replace `tabular-changes` with `python python/tabular_changes.py` below to run without installing.

```sh
tabular-changes examples/before.csv examples/after.csv --key sku --key region --ignore updated
tabular-changes examples/before.csv examples/after.csv --key sku --key region --ignore updated --format html > changes.html
```

Use `--format json` for automation, `--delimiter ';'` for semicolon files or `--delimiter tab` for TSV. With `--check`, exit 0 means identical, 1 means differences and 2 means invalid input or usage. Without that flag a successful comparison returns 0. Choose a separate output path to avoid overwriting an input.

```python
from tabular_changes import compare, render_html
from pathlib import Path

diff = compare("examples/before.csv", "examples/after.csv",
               keys=["sku", "region"], ignore=["updated"])
print(diff["changed"])
Path("changes.html").write_text(render_html(diff), encoding="utf-8")
```

IDs, spaces and numbers are exact text. The reader accepts a UTF-8 BOM, quoted delimiters and multiline cells. Completely blank lines are skipped. Missing, blank or duplicate keys, invalid widths and duplicate headers stop the comparison. Errors identify the ending physical line of a bad record. The standard Python CSV field size limit applies.

Added and removed columns appear once as schema changes. Only shared columns count toward changed rows. Ignored columns are omitted even from added and removed records. Both snapshots must fit in memory. Reports can contain private values. Keep them local unless sharing is appropriate.

Run `python -m unittest discover -s python` from the root.

## Example keys for personal logs

For a [backgammon](https://boardgammon.com/) practice journal, compare two exports keyed by session ID and exercise number. Ignore the syncing timestamp. A corrected pip count then appears once under changed fields.

For a [chess](https://boardgammon.com/chess/) tournament archive use event, round and board together. A result corrected after the event will show the original and revised value side by side.

```sh
tabular-changes old.csv new.csv --key event --key round --key board --format html > corrections.html
```

## Investigate a changed value

The included inventory files contain item 001 in two regions. Run the comparison once with only sku as the key. You should get a duplicate-key error. Add region to the key and the two products become distinguishable.

The changed list now contains a single edit when updated is excluded.

```json
{
  "key": {"sku": "001", "region": "DE"},
  "fields": {"stock": {"before": "12", "after": "7"}}
}
```

Item 003 in DE was removed and item 004 in DE was added. Neither appears in the changed list. A change to a key itself also looks like a removal and an addition. Pick a stable identifier when you want to track edits to a display name or category.

## Compare schemas before sending a report

Use the columns section in the JSON to spot newly introduced or retired fields. If a vendor renames quantity to stock, these appear as a removed and an added column. Map the names first if they represent the same measure. Ignoring a field that exists in neither input raises an error so a typo cannot silently change the report.

The HTML output is a self-contained file. It needs no server, JavaScript or external assets. Open it locally or archive it with the job that generated it. It escapes field text for display but still contains the underlying values. Exclude private columns before distributing a copy.
