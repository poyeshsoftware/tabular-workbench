# reconcile-keys

Compare two in-memory exports by a composite business key. A plain map
indexed by ID keeps only one duplicate. This library keeps every row for
that key and emits a single ambiguous event for manual resolution.

Leiningen dependency: `[org.clojars.poyeshsoftware/reconcile-keys "0.2.0"]`

```clojure
(require '[reconcile-keys.core :refer [reconcile]])
(def old [{:shop "A" :sku "001" :qty 4 :sync 8}
          {:shop "B" :sku "001" :qty 2}])
(def current [{:shop "A" :sku "001" :qty 4 :sync 9}
              {:shop "B" :sku "001" :qty 3}
              {:shop "B" :sku "001" :qty 5}])
(reconcile [:shop :sku] old current {:ignore [:sync]})
```

Only B produces an event. Its status is `:ambiguous` and its two new
records are both in `:after`. The ignored sync field remains available on
the original records. Keys appear in the order first encountered in the
old export, followed by new keys in incoming order.

For a [chess](https://boardgammon.com/chess/) event archive, key on event,
round and board together. For [backgammon](https://boardgammon.com/)
practice logs, use session and exercise IDs. Never infer a deletion from
a partial snapshot without checking the reporting period.

A unique pair yields `:changed` or, with `:unchanged? true`, `:unchanged`.
One-sided keys yield `:added` or `:removed` unless duplicated. Each event
contains a key vector and before/after vectors. Nil or missing key fields
raise an exception with the side and one-based row number. Normalize blank
strings before use. Inputs must fit in memory. Run `lein test` from here.

## Compare two warehouse snapshots

The same product code can be used at multiple sites. If a delivery is
split into two rows, a last-write-wins index silently drops part of it.
This example keeps every matching record and flags the group for review.

Run `clojure -cp src examples/inventory.clj` with Clojure 1.11 from the
reconcile directory, or evaluate the code in a REPL with the dependency
above. The assertions double as an executable specification.

```clojure
(require '[reconcile-keys.core :as r])

(def monday [{:site "S" :sku "01" :qty 12 :sync 1}
             {:site "N" :sku "01" :qty 7}
             {:site "N" :sku "02" :qty 4}])
(def tuesday [{:site "S" :sku "01" :qty 9 :sync 2}
              {:site "N" :sku "01" :qty 7}
              {:site "N" :sku "02" :qty 1}
              {:site "N" :sku "02" :qty 3}
              {:site "N" :sku "03" :qty 0}])
(def events (r/reconcile [:site :sku] monday tuesday
                         {:ignore [:sync] :unchanged? true}))
(def review (r/change-report events {:only [:qty]}))

(assert (= {:before 12 :after 9} (get-in review [0 :fields :qty])))
(assert (= 2 (:after-count (nth review 2))))
(assert (= {:keys 4 :before 3 :after 5
            :by-status {:changed 1 :unchanged 1 :ambiguous 1 :added 1}}
           (r/summary events)))
(doseq [entry review] (prn entry))
```

Four keys represent eight input rows across the two days.

| Site / SKU | Status | Interpretation |
|---|---|---|
| S / 01 | changed | Quantity fell from 12 to 9. The sync counter is excluded. |
| N / 01 | unchanged | Neither relevant value changed. |
| N / 02 | ambiguous | The new file has two rows. Confirm whether they represent bins or duplicates. |
| N / 03 | added | Zero is an observed balance. |

Do not infer that the two quantities for N / 02 should be added. If the
supplier supplies a stable bin identifier, add it to the key. If the data
is already aggregated, a duplicate may indicate a replayed export.

## Pick a return shape

| Function | Output | Keeps complete input records? |
|---|---|---|
| reconcile | Vector of events in first-seen order | Yes |
| field-changes | Map of differing fields for a changed pair | Only the selected values |
| change-report | One compact entry per event | No full records |
| summary | Counts of events, represented rows and statuses | No |

For scripts using tools.deps, place this coordinate in your deps.edn.

```edn
{:deps {org.clojars.poyeshsoftware/reconcile-keys {:mvn/version "0.2.0"}}}
```

### Tell a deleted value from an explicit nil

```clojure
(require '[reconcile-keys.core :as r])
(def event
  (first (r/reconcile [:id] [{:id 1 :note nil}] [{:id 1 :flag nil}])))
(assert (= {:note {:before nil} :flag {:after nil}}
           (r/field-changes event)))
```

The presence of a side in the delta matters. Looking up a value with get
alone collapses both states into nil. Use contains? on the change map.

### Troubleshoot an invalid key

```clojure
(require '[reconcile-keys.core :as r])
(try
  (r/reconcile [:sku] [] [{:sku "001"} {:sku nil}])
  (catch clojure.lang.ExceptionInfo e
    (assert (= {:side :after :row 2} (ex-data e)))))
```

The position is one-based in the supplied sequence. If a parser already
removed a header, the source line may differ. Never use an empty key vector.
A missing part would group unrelated rows under the same identity.

Version 0.2 adds the three report helpers without changing the event schema.
Run `lein test` for the suite. See the [audit guide](https://github.com/poyeshsoftware/tabular-workbench/blob/main/reconcile/audit.md)
for privacy, filtering and completeness checks.
