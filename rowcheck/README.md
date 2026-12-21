# rowcheck

Validate CSV before a bulk import. The callback reports wrong widths, invalid UTF-8, missing values and duplicate keys with the first occurrence. No cell values appear in the issues. Requires Go 1.20 or newer.

`go get github.com/poyeshsoftware/tabular-workbench/rowcheck@v0.1.1`

```go
package main

import (
    "fmt"
    "os"
    "github.com/poyeshsoftware/tabular-workbench/rowcheck"
)

func main() {
    opts := rowcheck.Options{Key: []string{"sku","region"}, Required: []string{"stock"}}
    counts, err := rowcheck.Check(os.Stdin, opts, func(i rowcheck.Issue) { fmt.Println(i) })
    if err != nil { panic(err) }
    fmt.Println(counts)
}
```

Save as main.go in a Go module. Download [rejected.csv](https://raw.githubusercontent.com/poyeshsoftware/tabular-workbench/main/examples/rejected.csv) into the same directory, then run `go run main.go < rejected.csv`. Expect one valid and four rejected records. Header names match exactly. Use Delimiter for TSV or semicolon files. A UTF-8 BOM is accepted. Blank physical lines are skipped. Invalid quotes or an invalid schema stop processing and return partial counts with an error. With no Key the reader streams one record at a time. Uniqueness checks store one key per accepted record.

For a [backgammon](https://boardgammon.com/) practice log, try a composite key of session and exercise. Require minutes so that an unanswered field cannot quietly become zero in a weekly report. In a [chess](https://boardgammon.com/chess/) event archive, use event, round and board. Reusing a board in another round is valid.

Run `go test ./...` for boundary tests.

## Trace a rejection to its source

The sample file is short enough to inspect by hand.

```csv
sku,region,name,stock
001,DE,"Tea, green",12
002,FR,Café,
001,DE,Tea,7
003,DE,Mint
,FR,Ginger,5
```

| Starting line | Outcome | How to resolve it |
|---|---|---|
| 2 | Accepted | The quoted comma belongs to the name. |
| 3 | Blank stock | Ask for the missing amount. Zero and blank mean different things. |
| 4 | Duplicate key | The same SKU and region first appeared on line 2. Inspect both records. |
| 5 | Wrong field count | This row ends after the name. Include the stock column. |
| 6 | Blank SKU | Supply the missing key before retrying. |

The line number points to the first physical line of the record, including when a quoted field contains newlines. FirstLine is nonzero only for duplicates. The importer reports one issue per rejected row. An invalid first occurrence does not reserve the key, so a later valid correction is accepted.

## Using the summary in a job

Test the returned error before reading the counters. A syntax error or interrupted read may leave a meaningful partial count but the file has not been fully checked. If there is no error, Valid plus Rejected is the number of data records seen. Pass nil instead of a callback when all you need is a count.

For very large files, stream issues straight to a log or retain a limited sample. Selecting a key enables exact duplicate detection and stores a copy of each accepted composite key for the duration of the scan. Leave Key empty to check only shape, encoding and required values.
