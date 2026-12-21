# interval-gaps

Find missing rows in partial imports without enumerating every row.
Install with `raco pkg install interval-gaps`. Only Racket base is required at runtime.

```racket
#lang racket/base
(require interval-gaps)
(define parts (list (span 0 12) (span 8 15) (span 19 22)))
(covered-length parts)            ; 18
(uncovered (span 0 20) parts)     ; (list (span 15 19))
```

All spans are half-open integer intervals. The example covers rows 0 to 14 and
19 to 21. The requested window ends before 20, so the missing rows are 15–18.
For a [chess](https://boardgammon.com/chess/) tournament archive, use round
numbers as offsets and add one to the last inclusive round. Split tournaments
before checking them so coverage from one event cannot hide gaps in another.

Use `merge-spans` to normalize adjacent or overlapping spans. Invalid bounds
raise an exception. Sorting takes O(n log n) time for n ranges. The tests
compare the compact result with explicit sets of positions on small inputs.
Run `raco test main.rkt` to reproduce them.
