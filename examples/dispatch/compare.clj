(require '[clojure.string :as str] '[reconcile-keys.core :as r])
(def rows
  (mapv (fn [line]
          (let [[id route ordered sent _] (str/split line #"\t")]
            {:id id :route route :ordered (Long/parseLong ordered) :sent (Long/parseLong sent)}))
        (rest (str/split-lines (slurp "shipments.tsv")))))
(def corrected (mapv #(if (= "03" (:id %)) (assoc % :sent 2) %) rows))
(def changes (r/change-report (r/reconcile [:id] rows corrected) {:only [:sent]}))
(assert (= [{:key ["03"] :status :changed :fields {:sent {:before 5 :after 2}}}] changes))
(prn changes)
