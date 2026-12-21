// Package rowcheck validates CSV files before import and emits no cell contents.
package rowcheck

import (
	"bufio"
	"encoding/csv"
	"fmt"
	"io"
	"strings"
	"unicode/utf8"
)

// Options selects the delimiter, required values and optional unique key.
// A zero delimiter means comma. Keys also require nonblank values.
type Options struct {
	Delimiter     rune
	Required, Key []string
}

// Issue describes a rejected record. Lines are one-based physical start lines.
type Issue struct {
	Line      int
	Reason    string
	FirstLine int // nonzero only for duplicate keys
}

// Summary counts data records, excluding the header and empty lines.
type Summary struct{ Valid, Rejected int }

// Check stops on malformed quoting, invalid headers or read errors.
// It remembers only valid keys. The callback may be nil for counts alone.
func Check(input io.Reader, opt Options, report func(Issue)) (Summary, error) {
	var total Summary
	b := bufio.NewReader(input)
	if prefix, _ := b.Peek(3); string(prefix) == "\ufeff" {
		b.Discard(3)
	}
	r := csv.NewReader(b)
	if opt.Delimiter != 0 {
		r.Comma = opt.Delimiter
	}
	r.FieldsPerRecord = -1
	header, err := r.Read()
	if err != nil {
		return total, fmt.Errorf("read header: %w", err)
	}
	pos := map[string]int{}
	for i, h := range header {
		if _, dup := pos[h]; dup || strings.TrimSpace(h) == "" || !utf8.ValidString(h) {
			return total, fmt.Errorf("invalid header in column %d", i+1)
		}
		pos[h] = i
	}
	required := append(append([]string{}, opt.Required...), opt.Key...)
	for _, h := range required {
		if _, ok := pos[h]; !ok {
			return total, fmt.Errorf("missing header %q", h)
		}
	}
	seen := map[string]int{}
	for {
		row, err := r.Read()
		if err == io.EOF {
			return total, nil
		}
		if err != nil {
			return total, err
		}
		line, _ := r.FieldPos(0)
		issue := Issue{Line: line}
		if len(row) != len(header) {
			issue.Reason = "wrong field count"
		} else {
			for _, v := range row {
				if !utf8.ValidString(v) {
					issue.Reason = "invalid UTF-8"
					break
				}
			}
			for _, h := range required {
				if strings.TrimSpace(row[pos[h]]) == "" {
					issue.Reason = "blank " + h
					break
				}
			}
			if issue.Reason == "" && len(opt.Key) > 0 {
				var key strings.Builder
				for _, h := range opt.Key {
					v := row[pos[h]]
					fmt.Fprintf(&key, "%d:%s", len(v), v)
				}
				k := key.String()
				if first, ok := seen[k]; ok {
					issue.Reason = "duplicate key"
					issue.FirstLine = first
				} else {
					seen[k] = line
				}
			}
		}
		if issue.Reason == "" {
			total.Valid++
		} else {
			total.Rejected++
			if report != nil {
				report(issue)
			}
		}
	}
}
