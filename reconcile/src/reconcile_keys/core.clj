(ns reconcile-keys.core
  "Compare in-memory snapshots of maps without overwriting duplicate keys.")

(defn- index-rows [ks rows side]
  (reduce (fn [idx [i row]]
            (when-not (and (map? row) (every? #(some? (get row %)) ks))
              (throw (ex-info "Expected a map with non-nil key fields"
                              {:side side :row (inc i)})))
            (let [k (mapv #(get row %) ks)]
              (-> idx
                  (update :order conj k)
                  (update-in [:groups k] (fnil conj []) row))))
          {:order [] :groups {}} (map-indexed vector rows)))

(defn reconcile
  "Compare rows by an ordered vector of field names. Returns one event per
  composite key in first-seen order, with vectors :before and :after.
  :ignore omits volatile fields from equality only. Set :unchanged? true
  to include identical pairs. Multiple matches always yield :ambiguous."
  ([ks before after] (reconcile ks before after {}))
  ([ks before after {:keys [ignore unchanged?] :or {ignore []}}]
   (when-not (and (vector? ks) (seq ks) (= ks (vec (distinct ks))))
     (throw (ex-info "Expected a nonempty vector of distinct keys" {})))
   (let [a (index-rows ks before :before)
         b (index-rows ks after :after)
         clean #(apply dissoc % ignore)]
     (into []
           (keep (fn [k]
                   (let [x (get (:groups a) k [])
                         y (get (:groups b) k [])
                         kind (cond
                                (or (> (count x) 1) (> (count y) 1)) :ambiguous
                                (empty? x) :added
                                (empty? y) :removed
                                (= (clean (first x)) (clean (first y))) :unchanged
                                :else :changed)]
                     (when (or unchanged? (not= :unchanged kind))
                       {:key k :status kind :before x :after y}))))
           (distinct (concat (:order a) (:order b)))))))

(defn field-changes
  "Describe edits on a single :changed pair. Values that are present but
  nil remain distinguishable from absent fields. Use :ignore to suppress
  volatile columns or :only to allow-list the fields exposed in a report.
  An ambiguous match has no unique pair and returns nil."
  ([event] (field-changes event {}))
  ([{:keys [before after status]} {:keys [ignore only]}]
   (when (= status :changed)
     (when-not (= 1 (count before) (count after))
       (throw (ex-info "Expected one record on each side" {})))
     (let [old (first before)
           new (first after)
           excluded (set ignore)
           fields (or only (concat (keys old) (keys new)))]
       (into {}
             (keep (fn [k]
                     (when (and (not (contains? excluded k))
                                (not= (find old k) (find new k)))
                       [k (cond-> {}
                            (contains? old k) (assoc :before (get old k))
                            (contains? new k) (assoc :after (get new k)))])))
             (distinct fields))))))

(defn summary
  "Count keys by status and count the rows represented on either side.
  When reconcile omits unchanged pairs, these totals cover emitted events
  only. Use :unchanged? true for a full inventory."
  [events]
  (reduce (fn [acc {:keys [status before after]}]
            (-> acc
                (update :keys inc)
                (update :before + (count before))
                (update :after + (count after))
                (update-in [:by-status status] (fnil inc 0))))
          {:keys 0 :before 0 :after 0 :by-status {}}
          events))

(defn change-report
  "Produce one compact audit entry per key, excluding full records.
  The :only and :ignore options affect changed field values. Key values
  remain visible. Duplicate groups emit counts without inferred edits."
  ([events] (change-report events {}))
  ([events opts]
   (mapv (fn [event]
           (cond-> (select-keys event [:key :status])
             (= :changed (:status event))
             (assoc :fields (field-changes event opts))
             (= :ambiguous (:status event))
             (assoc :before-count (count (:before event))
                    :after-count (count (:after event)))))
         events)))
