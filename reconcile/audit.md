# Design an audit that reconciles back to its inputs

## 1. Establish the population

Choose two complete snapshots covering identical sites and time boundaries.
If the second is an incremental feed, a missing row may mean no update.
Do not use removal events for deletion until the feed semantics are known.

## 2. Reconcile row counts

Enable unchanged pairs when comparing counts to a source manifest. A single
ambiguous event can account for several physical rows. Counting events as
rows hides duplicates.

```clojure
(require '[reconcile-keys.core :as r])
(let [a [{:id 2} {:id 2} {:id 5}]
      b [{:id 2} {:id 5}]
      events (r/reconcile [:id] a b {:unchanged? true})
      totals (r/summary events)]
  (assert (= (count a) (:before totals)))
  (assert (= (count b) (:after totals)))
  (assert (= {:ambiguous 1 :unchanged 1} (:by-status totals))))
```

When unchanged pairs are omitted, summary counts only rows represented in
the emitted events. Missing status keys mean zero. Use get with a default
when populating a dashboard.

## 3. Control which fields leave the process

Use :ignore during reconcile to decide whether a pair changed at all.
Use :only during change-report to decide which changed values to disclose.
These decisions are independent. A pair can be changed yet have an empty
visible field map. Passing :ignore to both functions avoids displaying
volatile fields alongside a real change.

```clojure
(require '[reconcile-keys.core :as r])
(let [events (r/reconcile [:id] [{:id 1 :qty 7 :note "A"}]
                                [{:id 1 :qty 7 :note "B"}])]
  (assert (= [{:key [1] :status :changed :fields {}}]
             (r/change-report events {:only [:qty]}))))
```

Keys always appear in the compact report. Do not use contact details as
keys for a report shared outside the import team. Prefer opaque identifiers
or export only summary totals. Field filters are shallow. A permitted map
field exposes its entire nested value.

## 4. Budget memory

Both indexes and the output live in memory. For large snapshots, partition
both files by the same stable key hash before processing, ensuring equal
keys land together. Add counts from disjoint partitions. If original order
matters, retain an ordinal and sort reports after merging. Do not split by
row number because duplicate keys can then evade detection.
