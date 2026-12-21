# Text::CSV::WidthCheck

Check the shape of a CSV or TSV export before loading it into a table.
Get a JSON summary for automation, or use the Perl API to stream every
mismatch to an audit log. The check operates on parsed cells, so an
embedded comma or quoted newline does not create a false extra column.

## Run the included example

From this directory with Perl, Text::CSV, JSON::PP and MakeMaker installed:

```sh
perl Makefile.PL
make test
perl -Ilib bin/csv-width-check --limit 1 < examples/orders.csv
```

The final command intentionally exits with status 1. The fixture contains
five data records, two of which have the wrong number of fields.

| Logical record | Content | Count | Result |
|---:|---|---:|---|
| 1 | Column headings | 3 | Establish the expected width |
| 2 | Quoted comma | 3 | Accepted |
| 3 | Description spans two physical lines | 3 | Accepted |
| 4 | Quantity omitted with its delimiter | 2 | Short |
| 5 | Unannounced extra field | 4 | Long |
| 6 | Empty quantity with a trailing delimiter | 3 | Accepted |

With one sample allowed you still see both failures in the totals.

```json
{
  "width": 3,
  "ok": 3,
  "short": 1,
  "long": 1,
  "errors": [{"row": 4, "kind": "short", "actual": 2}],
  "histogram": {"widths": {"2": 1, "3": 3, "4": 1}, "other": 0}
}
```

## Choose a mode

| Input | Arguments | Record numbering |
|---|---|---|
| CSV with headings | No flags | First data record is 2 |
| Headerless CSV | `--width 5` | First record is 1 |
| TSV with headings | `--tab` | First data record is 2 |
| Headerless TSV, totals only | `--tab --width 4 --limit 0` | First record is 1 |

Use explicit width for headerless files. An inferred width is only as
reliable as the header. A semicolon-delimited file read in comma mode can
appear to have one perfectly consistent column. Validate the separator and
field names separately.

## Automate the decision

```sh
status=0
perl -Ilib bin/csv-width-check < examples/orders.csv > report.json || status=$?
case "$status" in
  0) echo "Shape check passed" ;;
  1) echo "Quarantine the file and inspect report.json" ;;
  *) echo "Parser or configuration failure. Discard incomplete output." >&2 ;;
esac
```

Check the status before consuming the report. A malformed quoted field is
a parser failure, not a width mismatch. The CLI reads raw bytes and does
not validate character encodings. It never attempts to repair the file.

## Handle every rejection with bounded memory

```perl
use strict;
use warnings;
use Text::CSV;
use Text::CSV::WidthCheck;

my $csv = Text::CSV->new({binary => 1, auto_diag => 2});
my $header = $csv->getline(*STDIN) or die "Expected a header";
my $check = Text::CSV::WidthCheck->new(
    width => scalar(@$header), start => 2, limit => 1, histogram_limit => 8,
    on_error => sub {
        my ($record, $actual, $kind) = @_;
        print STDERR "record $record: $kind ($actual fields)\n";
    },
);
my $report = $check->scan(sub { $csv->getline(*STDIN) });
printf "%d valid, %d short, %d long\n", @$report{qw(ok short long)};
```

The sample limit bounds saved errors. The callback still fires twice for
the fixture. The histogram retains the first eight distinct widths, with a
separate count for later, previously unseen widths. This protects reports
from a malformed file with thousands of different column counts. The CSV
parser still needs memory for the current row, so impose input size limits
when processing untrusted files.

## Integrate with an existing parser

Use check on a single array reference to decide whether to forward a record.
The module treats empty strings and undefined elements as present cells.
A callback exception stops the scan after that row has been counted.
Calling report returns a detached snapshot. Create a fresh checker per file
if row numbers should restart. See the module POD for method details.
