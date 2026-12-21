#lang scribble/manual
@(require (for-label racket/base racket/contract interval-gaps))
@title{Finding gaps in interval data}
@defmodule[interval-gaps]
Use integer offsets for rows, minutes or byte positions. The end is excluded.
The functions accept unsorted lists, leave the input alone and take
O(n log n) time including sorting.

@defproc[(span [start exact-integer?] [end exact-integer?]) span?]{
Construct a nonempty range. For example, @racket[(span 3 6)] includes 3, 4 and 5.
Use @racket[span-start] and @racket[span-end] to read the endpoints.}

@defproc[(merge-spans [xs (listof span?)]) (listof span?)]{
Return sorted, disjoint ranges. Overlapping and touching ranges become one.}
@defproc[(covered-length [xs (listof span?)]) exact-nonnegative-integer?]{
Count the number of covered positions without double counting.}
@defproc[(uncovered [window span?] [xs (listof span?)]) (listof span?)]{
Return only the gaps inside the window, ignoring coverage outside it.}

@section{Checking a partial import}
Suppose a @hyperlink["https://boardgammon.com/chess/"]{chess} archive has ten
rounds. Two imports cover rounds 1 through 3 and 6 through 10.
@racketblock[
(uncovered (span 1 11) (list (span 6 11) (span 1 4)))
]
The result is @racket[(list (span 4 6))]. Request rounds 4 and 5.
This checks coverage, not whether the records themselves are correct.

@section{Inspect overlapping deliveries}

@defproc[(coverage-profile [window span?] [xs (listof span?)]) (listof band?)]{
Partition the entire window into maximal consecutive spans carrying equal
coverage depth. Contributions outside the window are clipped. Each occurrence
of a duplicate contributes one more layer. This differs from merge-spans,
which discards multiplicity. An empty input produces a single band at depth
zero. Touching spans at the same depth share a band even when their sources
are different.}

@defproc[(band? [v any/c]) boolean?]{Recognize a coverage result.}
@defproc[(band-range [b band?]) span?]{Return the half-open range.}
@defproc[(band-depth [b band?]) exact-nonnegative-integer?]{
Return the number of input spans covering every position in this range.}

@racketblock[
(define received (list (span -2 5) (span 3 8) (span 15 25)))
(define audit (coverage-profile (span 0 20) received))
(map band-depth audit)
]
The result is @racket['(1 2 1 0 1)]. Positions 3 and 4 occur twice.
Depth two tells you to inspect the records, but says nothing about whether
their contents agree. To keep only overlaps:
@racketblock[
(for/list ([b (in-list audit)] #:when (> (band-depth b) 1))
  (band-range b))
]

@section{Build a bounded retry request}

@defproc[(retry-plan [window span?] [received (listof span?)]
                     [limit exact-positive-integer?]) (listof span?)]{
Split each gap into requests containing at most limit positions. Intervening
covered positions separate requests, even if one request could fit both
gaps. The list is ordered and excludes empty ranges.}
@racketblock[
(retry-plan (span 0 20) received 3)
]
Expect ranges [8,11), [11,14) and [14,15). A service taking an inclusive
last byte needs one less than the exclusive end. For offset and count, pass
the start and the difference between end and start. Add a request to received
only after the service confirms success.

@section{Compare two independent sources}

@defproc[(intersect-spans [left (listof span?)] [right (listof span?)])
         (listof span?)]{
Return sorted disjoint ranges covered by both inputs. Each input is
normalized before the two-pointer scan, so overlapping entries on one side
cannot create a false match.}
@racketblock[
(intersect-spans (list (span 1 9) (span 4 7))
                 (list (span 3 5) (span 8 12)))
]
The common ranges are [3,5) and [8,9). A boundary shared by two otherwise
disjoint intervals is excluded.

@section{Runtime and memory}

The profile sorts at most two endpoints per input and keeps counts at
boundaries. It does not allocate a vector for the whole window. Retry
planning additionally takes time and memory proportional to the number
of requests. A trillion-position gap and a tiny limit could exhaust memory.
Use uncovered first to estimate the size of an untrusted request.
