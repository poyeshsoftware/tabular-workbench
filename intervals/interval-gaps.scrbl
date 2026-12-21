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
