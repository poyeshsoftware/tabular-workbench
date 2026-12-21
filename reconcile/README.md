# reconcile-keys

Compare two in-memory exports by a composite business key. A plain map
indexed by ID keeps only one duplicate. This library keeps every row for
that key and emits a single ambiguous event for manual resolution.

Leiningen dependency: `[org.clojars.poyeshsoftware/reconcile-keys "0.1.0"]`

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
