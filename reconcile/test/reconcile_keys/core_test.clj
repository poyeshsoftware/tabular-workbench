(ns reconcile-keys.core-test
  (:require [clojure.test :refer :all] [reconcile-keys.core :refer [reconcile field-changes change-report summary]]))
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

(deftest audit-reports
  (let [rows (reconcile [:id] [{:id 1 :old nil :email "private"}]
                               [{:id 1 :new nil :email "different"}])
        event (first rows)]
    (is (= {:old {:before nil} :new {:after nil}}
           (field-changes event {:ignore [:email]})))
    (is (= [{:key [1] :status :changed :fields {}}] (change-report rows {:only []})))
    (is (= {:new {:after nil}} (field-changes event {:only [:new :email] :ignore [:email]}))))
  (let [items (reconcile [:id] [{:id 1} {:id 1}] [{:id 1}])]
    (is (= [{:key [1] :status :ambiguous :before-count 2 :after-count 1}]
           (change-report items)))
    (is (nil? (field-changes (first items)))))
  (is (= {:keys 0 :before 0 :after 0 :by-status {}} (summary [])))
  (doseq [n (range 50)]
    (let [xs (mapv #(hash-map :id (mod % 9)) (range n))
          ys (conj xs {:id 10})
          totals (summary (reconcile [:id] xs ys {:unchanged? true}))]
      (is (= n (:before totals)))
      (is (= (inc n) (:after totals))))))
