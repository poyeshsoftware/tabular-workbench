# rowcheck

Validate CSV before a bulk import. The callback reports wrong widths, invalid UTF-8, missing values and duplicate keys with the first occurrence. No cell values appear in the issues. Requires Go 1.20 or newer.

`go get github.com/poyeshsoftware/tabular-workbench/rowcheck@v0.1.0`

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

Save as main.go and run `go run main.go < examples/rejected.csv` from the example checkout inside a Go module. Expect one valid and four rejected records. Header names match exactly. Use Delimiter for TSV or semicolon files. A UTF-8 BOM is accepted. Blank physical lines are skipped. Invalid quotes or an invalid schema stop processing and return partial counts with an error. With no Key the reader streams one record at a time. Uniqueness checks store one key per accepted record.

For a [backgammon](https://boardgammon.com/) practice log, try a composite key of session and exercise. Require minutes so that an unanswered field cannot quietly become zero in a weekly report. In a [chess](https://boardgammon.com/chess/) event archive, use event, round and board. Reusing a board in another round is valid.

Run `go test ./...` for boundary tests.
