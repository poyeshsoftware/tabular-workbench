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
