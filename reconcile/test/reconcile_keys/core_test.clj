(ns reconcile-keys.core-test
  (:require [clojure.test :refer :all] [reconcile-keys.core :refer [reconcile]]))
(deftest compare-snapshots
  (let [old [{:id 3} {:id 1} {:id 2} {:id 1}]
        new [{:id 1} {:id 2 :n 4} {:id 4}]
        out (reconcile [:id] old new)]
    (is (= [:removed :ambiguous :changed :added] (mapv :status out)))
    (is (= 2 (count (:before (second out))))))
  (is (= [] (reconcile [:id] [{:id false :t 0}] [{:id false}] {:ignore [:t]})))
  (is (= :unchanged (:status (first (reconcile [:a :b] [{:a 1 :b 2}] [{:a 1 :b 2}] {:unchanged? true})))))
  (is (= :ambiguous (:status (first (reconcile [:id] [] [{:id 0} {:id 0}])))))
  (doseq [ks [[] [:id :id] [:missing]]]
    (is (thrown? Exception (reconcile ks [{:id 1}] [])))))
