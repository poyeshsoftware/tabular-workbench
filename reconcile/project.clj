(defproject org.clojars.poyeshsoftware/reconcile-keys "0.2.0"
  :description "Reconcile sequences of maps using composite keys without losing duplicate records"
  :url "https://github.com/poyeshsoftware/tabular-workbench/tree/main/reconcile"
  :license {:name "MIT" :url "https://opensource.org/license/mit"}
  :scm {:name "git" :url "https://github.com/poyeshsoftware/tabular-workbench"}
  :dependencies [[org.clojure/clojure "1.11.1"]]
  :deploy-repositories [["clojars-release" {:url "https://repo.clojars.org/"
                                    :username "poyeshsoftware" :password :env/clojars_token
                                    :sign-releases false}]])
