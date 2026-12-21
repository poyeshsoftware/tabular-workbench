# dialect-probe

**Find the separator in a delimited file and see why the other choices failed.** Run the command before a bulk import, or call the Rust library from an upload form. A report shows the field count, how many records were checked and where the first mismatch occurred for each candidate.

[API documentation](https://docs.rs/dialect-probe) · [Example files](https://github.com/poyeshsoftware/tabular-workbench/tree/main/rust/fixtures) · [Source](https://github.com/poyeshsoftware/tabular-workbench/tree/main/rust) · [Report a problem](https://github.com/poyeshsoftware/tabular-workbench/issues)

## Try it with a real export

A supplier sends a file named inventory.csv. Commas appear in product descriptions and decimal prices. The columns are separated by semicolons. Counting commas on a single line would miss that distinction.

```text
sku;description;price
001;"Tea, green";3,50
002;"Coffee, dark";5,25
```

Save those lines as inventory.csv or [download the sample](https://raw.githubusercontent.com/poyeshsoftware/tabular-workbench/main/rust/fixtures/inventory.csv). Install the executable with Cargo and run it locally.

```sh
cargo install dialect-probe --locked
dialect-probe inventory.csv
```

```text
unique
  ','  only one field in the first record
  ';'  3 columns, 3 records
  '\t'  only one field in the first record
  '|'  only one field in the first record
```

The first record counts toward the total. Use the semicolon in your importer. Keep the SKU as a string so that 001 keeps its leading zeros. Decide separately whether the price uses a decimal comma.

## Pick the level of checking

| Task | Command |
|---|---|
| Inspect an entire export | `dialect-probe inventory.csv` |
| Preview the first 100 logical records per candidate | `dialect-probe --limit 100 inventory.csv` |
| Require exactly three fields in every record | `dialect-probe --columns 3 inventory.csv` |
| Check only a known separator | `dialect-probe --delimiter ';' inventory.csv` |
| Compare tab with a custom caret separator | `dialect-probe --delimiter tab --delimiter '^' input.txt` |
| Send a JSON report to a separate file | `dialect-probe --json inventory.csv > layout.json` |
| Inspect a small stream on standard input | `printf 'id\tqty\n001\t12\n' | dialect-probe -` |

The default candidates are comma, semicolon, tab and pipe. The first `--delimiter` replaces those defaults. Repeat it to try several. Choose a single ASCII punctuation character other than a double quote, or use `tab`. Quote shell metacharacters such as pipes and semicolons.

## When more than one answer fits

Consider this [ambiguous export](https://raw.githubusercontent.com/poyeshsoftware/tabular-workbench/main/rust/fixtures/tied.txt).

```text
region,code;price;currency
DE,001;12;EUR
FR,002;13;EUR
```

Every record contains one comma and two semicolons. Both interpretations are consistent. The program returns `ambiguous` and exits with code 3. If your contract specifies three columns, run `dialect-probe --columns 3 tied.txt`. Only the semicolon layout fits. If you have no schema, show both choices to the uploader. More fields alone do not make a layout correct.

## Troubleshoot a broken record

A quoted product name can wrap onto a second physical line. The next row in [uneven.csv](https://raw.githubusercontent.com/poyeshsoftware/tabular-workbench/main/rust/fixtures/uneven.csv) is missing its stock value.

```text
sku,description,stock
001,"Tea,
green",12
002,Coffee
```

Run `dialect-probe --json --delimiter ',' uneven.csv`. The command exits with code 1 and writes this report, formatted here for readability.

```json
{
  "status": "inconsistent",
  "delimiter": null,
  "checks": [{
    "delimiter": ",",
    "columns": 3,
    "records": 3,
    "limit_reached": false,
    "rejection": {"kind": "width", "record": 3, "expected": 3, "found": 2}
  }]
}
```

Record 3 starts on line 4. The diagnostic uses logical records so a newline inside a quoted cell stays with its parent record. If the missing value is intentional, a trailing comma represents an empty third cell. Check required values separately.

### Exit codes for scripts

| Code | Meaning | Suggested action |
|---|---|---|
| 0 | One layout fits | Read the selected delimiter and validate your schema |
| 1 | No layout fits | Check the first rejection for each separator |
| 2 | Invalid options or input error | Read stderr and correct the path, encoding or arguments |
| 3 | Multiple layouts fit | Supply a known width or a narrower list of candidates |

JSON goes to stdout for codes 0, 1 and 3. Each check stops at the first rejection, the record limit or the end of the file. The rejected record is included in its count. A null rejection means the candidate passed the records examined. Reports contain counts and delimiters, without cell contents.

## Use the library in Rust

Add the dependency with `cargo add dialect-probe@0.2`. The original `detect` function remains available for complete UTF-8 strings.

```rust
use dialect_probe::detect;

let layout = detect("id;name\n001;\"tea, green\"").unwrap();
assert_eq!(layout.delimiter, b';');
assert_eq!(layout.columns, 2);
assert_eq!(layout.records, 2);
```

For an import form, use the builder to restrict candidates and get diagnostics even when detection fails.

```rust
use dialect_probe::{Probe, ProbeError};

let probe = Probe::default().delimiters(b",;").unwrap();
let report = probe.inspect("region,code;price;currency\nDE,001;12;EUR");
match report.resolve() {
    Ok(layout) => println!("Use {:?}", layout.delimiter as char),
    Err(ProbeError::Ambiguous(choices)) => assert_eq!(choices.len(), 2),
    Err(ProbeError::Inconsistent) => {
        for check in report.checks {
            eprintln!("{:?} {:?}", check.delimiter as char, check.rejection);
        }
    }
}
```

### Reuse an open file

For large files, pass a reader implementing Read and Seek. The probe starts at the current offset and restores it before returning, so the next step can reuse the same handle. This example uses an in-memory cursor. A std::fs::File works the same way.

```rust
use dialect_probe::Probe;
use std::io::Cursor;

let mut source = Cursor::new(b"sku|qty\n001|12\n002|5");
let report = Probe::default()
    .expected_columns(2)
    .limit(100)
    .inspect_reader(&mut source)?;
let layout = report.resolve()?;
assert_eq!(layout.delimiter, b'|');
assert_eq!(source.position(), 0);
# Ok::<(), Box<dyn std::error::Error>>(())
```

## What the result guarantees

- A match requires at least two nonempty logical records and a consistent width of at least two fields. A header is treated like any other record. Blank lines are skipped. A file with one column cannot establish a delimiter.
- The [csv crate](https://docs.rs/csv) handles double-quoted fields, doubled quotes, CRLF, embedded line breaks and an initial UTF-8 BOM. Its permissive handling of malformed quotes means that a consistent width alone does not prove strict CSV conformance.
- Supply UTF-8. Encoding failures in records read by the probe are input errors. Rejected candidates can stop early. Transcode UTF-16 first. The tool does not infer encodings, header presence, date formats or data types.
- A seekable file can be read once per distinct candidate. Memory depends on the largest record encountered. A missing closing quote can make a single record very large. Limit upload sizes before accepting untrusted input.
- Standard input is buffered up to 8 MiB. Larger streams require a file path. A record limit restricts parsing per candidate, not the number of bytes accepted on stdin.
- A sampled result covers only the records examined. When `limit_reached` is true, the probe stopped without checking for another record. Rerun without a limit before a full import.

## Two small exercises

For a [backgammon](https://boardgammon.com/) practice journal, compare `topic;minutes\nBearing off;12,5` with `topic;minutes\nBearing off;12,5\nOpening rolls;8`. Both use semicolons. The decimal comma is part of the duration.

For a [chess](https://boardgammon.com/chess/) tournament export, try `player,result\n"Martin, Alex",1-0`. The quoted name keeps the record at two fields. Remove the quotes and the width check should fail. These are hand-written examples you can adapt to your own spreadsheet.

## Development and compatibility

From the rust directory run `cargo test` for library, CLI and documentation examples. Run `cargo run -- fixtures/uneven.csv` to reproduce a failed check. Include a short, anonymized sample and the command used when reporting an issue.

Version 0.2 adds the CLI, streaming inspection and diagnostic types. The 0.1 function signature, layout fields and error variants are unchanged. For the release history see the [changelog](https://github.com/poyeshsoftware/tabular-workbench/blob/main/rust/CHANGELOG.md). MIT licensed.
