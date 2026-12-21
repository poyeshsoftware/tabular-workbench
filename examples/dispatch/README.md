# A dispatch file that passes one check and fails two others

A warehouse promises seven numbered batches. The carrier sends
[shipments.tsv](shipments.tsv). Every line looks consistent. Can the
warehouse close the day? Choose any example below. Each reads the same
original file independently and checks its own result.

The input is deliberately small. It uses literal tabs, no quoting, whole
numbers and an explicit NA for missing minutes. The simple splitting in
the examples relies on this contract. Use a proper parser when fields
can contain separators, quotes or newlines.

| Question | Finding | Which decision changes? |
|---|---|---|
| Does the file have five columns? | All six data records pass | Safe to address columns by position |
| Has every expected batch arrived? | Batch 04 is absent | Ask the carrier to resend it |
| Does every quantity make sense? | Batch 03 sent 5 against 2 ordered | Hold this record for review |
| Can route performance be compared? | South has just one usable duration after filtering | Avoid ranking by average alone |
| What would a confirmed correction change? | Only the sent value in 03 changes | Review one field instead of scanning the entire file |
| Which records fit a legacy feed? | Five lines of eight bytes each after filtering | A partial feed is possible if the receiver accepts it |

Start in this directory. Commands assume a checkout of Tabular Workbench.
Run only the language you use. These are independent exercises, with no
network service or database required after dependencies are installed.

## 1. Check structure with Perl

With Text::CSV installed:

```sh
perl -I../../perl/lib ../../perl/bin/csv-width-check --tab < shipments.tsv
```

Expect six ok, zero short, zero long. The histogram contains only width 5.
A record can have the right number of fields yet describe an impossible
shipment. Structural validation cannot find missing batches either.

## 2. Locate missing IDs with Racket

```sh
raco pkg install --auto interval-gaps
racket coverage.rkt
```

[coverage.rkt](coverage.rkt) converts each ID to a span of length one.
Batch IDs 01 through 07 form the half-open window [1,8). The sole request
is [4,5), which means batch 04 only. This is about arrival, so it counts
the disputed 03 as received. Filtering invalid quantities first would
incorrectly turn a correction request into a retransmission request.

## 3. Validate quantities with Elixir

```sh
(cd ../../contract && MIX_ENV=test mix run ../examples/dispatch/audit.exs)
```

[audit.exs](audit.exs) reads the file lazily. The over_shipment rule
fails on logical record 4. The header occupies record 1, so this refers
to batch 03. Five rows pass. No assumption about which value is wrong
is required to report the discrepancy.

## 4. Compare a hypothetical correction with Clojure

```sh
clojure -cp ../../reconcile/src compare.clj
```

[compare.clj](compare.clj) simulates a second export where the carrier
confirms that batch 03 shipped two units. The event key is the string
"03". The sent field changes from 5 to 2. Neither the original file nor
the inputs used by the other examples change.

## 5. Analyze incomplete timing data with Lua

```sh
luarocks install groupstats 1.1.0-1
lua routes.lua
```

[routes.lua](routes.lua) excludes over-shipments. North has 12, 18 and
15 minutes, a mean of 15 and a sample standard deviation of 3. South has
one missing time and one reading of 9. Treating the missing time as zero
would lower its mean to 4.5 and make a poor comparison look persuasive.

## 6. Produce a fixed-width export with D

Run with LDC and a checkout of the tagged
[column-span source](https://github.com/poyeshsoftware/column-span/tree/v1.1.0).

```sh
git clone --branch v1.1.0 --depth 1 https://github.com/poyeshsoftware/column-span.git /tmp/dispatch-column-span
src=/tmp/dispatch-column-span/source
ldc2 -I"$src" "$src/column_span.d" -run export.d
```

[export.d](export.d) omits the disputed batch and pads the quantity to
three bytes. The first emitted line is `01 N 4` followed by two spaces.
Every line is parsed back to check the original ID. A real export should
also identify the incomplete day in a manifest and prevent automatic
settlement until both outstanding discrepancies are resolved.
