(require '[clojure.java.io :as io]
         '[clojure.string :as str])

(defn number! [token bound]
  (when-not (re-matches #"[0-9]+" token) (throw (ex-info "decimal token" {})))
  (let [n (Long/parseLong token)]
    (when (> n bound) (throw (ex-info "numeric bound" {})))
    n))

(defn packet! [line]
  (let [[tag token extra] (str/split (or line "") #" " -1)]
    (when (or extra (not token)) (throw (ex-info "event record" {})))
    (let [t (number! token 1000000000)]
      (case tag "E" t "W" (- -1 t) (throw (ex-info "unknown packet" {}))))))

(defn flush-through! [^java.util.TreeMap counts end]
  (loop []
    (when (and (not (.isEmpty counts)) (<= (.firstKey counts) end))
      (let [entry (.pollFirstEntry counts)]
        (println (str "F," (.getKey entry) "," (.getValue entry))))
      (recur))))

(defn replay! [^java.io.BufferedReader input push?]
  (let [counts (java.util.TreeMap.)
        state (long-array 5)]
    (letfn [(accept! [cmd]
              (if (neg? cmd)
                (let [next (- -1 cmd)]
                  (when (< next (aget state 0)) (throw (ex-info "watermark regression" {})))
                  (aset-long state 0 next)
                  (flush-through! counts next))
                (let [end (* 10 (inc (quot cmd 10)))]
                  (if (<= end (aget state 0))
                    (aset-long state 2 (inc (aget state 2)))
                    (do (aset-long state 1 (inc (aget state 1)))
                        (.put counts end (inc (long (or (.get counts end) 0))))
                        (aset-long state 3 (max (aget state 3) (.size counts))))))))]
      (loop []
        (when-let [header (.readLine input)]
          (let [[tag count extra] (str/split header #" " -1)]
            (when (or (not= tag "B") (not count) extra) (throw (ex-info "burst header" {})))
            (let [n (int (number! count 1048576))]
              (if push?
                (let [queue (long-array n)]
                  (aset-long state 4 (max (aget state 4) n))
                  (dotimes [i n] (aset-long queue i (packet! (.readLine input))))
                  (dotimes [i n] (accept! (aget queue i))))
                (dotimes [_ n] (accept! (packet! (.readLine input)))))))
          (recur)))
      (flush-through! counts Long/MAX_VALUE)
      (println (str "S," (aget state 1) "," (aget state 2) "," (aget state 3)
                    "," (aget state 4) "," (* 8 (aget state 4)))))))

(let [[mode filename & extra] *command-line-args*]
  (when (or (not (#{"push" "pull"} mode)) (not filename) extra)
    (throw (ex-info "mode and file required" {})))
  (with-open [input (io/reader filename :encoding "UTF-8")]
    (replay! input (= mode "push"))))
