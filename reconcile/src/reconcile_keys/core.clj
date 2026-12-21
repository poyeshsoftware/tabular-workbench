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
