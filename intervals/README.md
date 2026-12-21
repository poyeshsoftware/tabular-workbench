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

## Recover a partially downloaded file

Three workers report completed byte ranges. Two overlap, the final range
runs beyond the requested end, and seven bytes are missing. Before retrying,
inspect the original ranges. If you merge them first, the overlap disappears.

Run `racket examples/retry.rkt` after installing 1.1. The script simulates
a server that accepts at most three bytes in each request.

```racket
#lang racket/base
(require interval-gaps)
(define expected (span 0 20))
(define received (list (span -2 5) (span 3 8) (span 15 25)))
(for ([b (in-list (coverage-profile expected received))])
  (define r (band-range b))
  (printf "[~a,~a) depth ~a\n" (span-start r) (span-end r) (band-depth b)))
(define requests (retry-plan expected received 3))
(unless (equal? requests (list (span 8 11) (span 11 14) (span 14 15)))
  (error 'retry "unexpected request boundaries"))
(for ([r (in-list requests)])
  (printf "offset=~a count=~a\n" (span-start r) (- (span-end r) (span-start r))))
```

| Window | Depth | Action |
|---|---:|---|
| [0,3) | 1 | Keep the first delivery |
| [3,5) | 2 | Compare the duplicate bytes |
| [5,8) | 1 | Keep the second delivery |
| [8,15) | 0 | Request seven bytes in three chunks |
| [15,20) | 1 | Use the final delivery up to the window end |

The last three lines of output should be

```text
offset=8 count=3
offset=11 count=3
offset=14 count=1
```

A retry operation is a plan, not proof of receipt. On failure, append only
confirmed deliveries and recompute the plan. Once the window is complete
the returned list is empty. If a server uses inclusive byte ranges, send
8–10 for the first request, never 8–11.

## Which question are you asking?

| Function | What it preserves | Typical application |
|---|---|---|
| merge-spans | Union | Normalize unsorted or repeated input |
| covered-length | Number of distinct covered positions | Estimate actual progress |
| uncovered | Missing parts of one window | Check completeness |
| coverage-profile | Number of contributing spans at each segment | Detect holes and duplicate work |
| intersect-spans | Common positions in two sets | Match two independent exports |
| retry-plan | Missing chunks in request order | Respect maximum batch size |

### Compare two sources

```racket
#lang racket/base
(require interval-gaps)
(define ledger (list (span 1 9) (span 4 7)))
(define receipt (list (span 3 5) (span 8 12)))
(define both (intersect-spans ledger receipt))
(unless (equal? both (list (span 3 5) (span 8 9)))
  (error 'audit "unexpected intersection"))
```

The two spans in ledger overlap each other. An overlap count alone would
misidentify some positions as verified by receipt. Intersection first
normalizes each source and then compares the two unions.

## Input and scale

Coordinates must be exact integers in the same units. Convert dates to a
common day index first. Negative coordinates are valid. Equal endpoints
represent no work and must be omitted before constructing a span.

The profile stores endpoints instead of allocating one slot per position.
Retry planning materializes one span per request. With a tiny limit and a
large missing range, call uncovered first and choose the limit deliberately.
Adjacent inputs with equal depth collapse to a single band. Keep the raw
input separately if you need to identify which worker supplied a byte.

## Verification and compatibility

Version 1.1 retains all 1.0 functions. Run `raco test main.rkt` to compare
the interval operations against explicit enumeration on small negative and
positive windows. The tests exercise touching endpoints, nesting, duplicates,
clipping, empty inputs and a window spanning 10 to the power of 30 positions.
