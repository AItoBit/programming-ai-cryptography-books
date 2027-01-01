(require '[clojure.string :as str] '[clojure.java.io :as io])

(def shifts [4 2 0])
(def empty-snap {:root nil :size 0})
(defn children [node] (if (nil? node) [nil nil nil nil] (:children node)))
(defn digits [i shift] (bit-and 3 (bit-shift-right i shift)))

(defn write-node [node path i value]
  (if-let [shift (first path)]
    (let [j (digits i shift)
          slots (children node)
          [changed copied] (write-node (slots j) (next path) i value)]
      [{:children (assoc slots j changed)} (+ copied (if (nil? node) 0 1))])
    [{:value value} (if (nil? node) 0 1)]))

(defn read-at [snap i]
  (when-not (<= 0 i (dec (:size snap))) (throw (ex-info "bounds" {:index i})))
  (:value (reduce (fn [node shift] ((children node) (digits i shift))) (:root snap) shifts)))

(defn values [snap] (str/join ";" (map #(read-at snap %) (range (:size snap)))))

(defn execute [{:keys [history archive]} line]
  (let [[action a b] (str/split line #" ")
        current (peek history)
        fail (fn [msg] [history archive msg 0 0])]
    (case action
      "undo" (if (= 1 (count history)) (fail "empty-history") [(pop history) archive "ok" 0 0])
      "get" (let [i (parse-long a)]
              (if (<= 0 i (dec (:size current)))
                (fail (str "value:" (read-at current i)))
                (fail "bounds")))
      ("set" "append")
      (let [append? (= action "append")
            i (if append? (:size current) (parse-long a))
            val (parse-long (if append? a b))]
        (cond
          (and append? (= 64 i)) (fail "capacity")
          (or (< i 0) (and (not append?) (>= i (:size current)))) (fail "bounds")
          :else
          (let [[root copies] (write-node (:root current) shifts i val)
                snap {:root root :size (+ (:size current) (if append? 1 0))}]
            [(conj history snap) (conj archive snap) "ok" copies (- 4 copies)])))
      (throw (ex-info "unknown operation" {:action action})))))

(defn replay [lines]
  (loop [state {:history [empty-snap] :archive [empty-snap]} n 1 remaining (seq lines)]
    (when remaining
      (let [[history archive status copied fresh] (execute state (first remaining))]
        (println (str/join "," [n status copied fresh (values (peek history))
                                 (str/join "|" (map values archive))]))
        (recur {:history history :archive archive} (inc n) (next remaining))))))

(let [full (reduce (fn [snap i] {:root (first (write-node (:root snap) shifts i i)) :size (inc i)})
                   empty-snap (range 64))
      changed (assoc full :root (first (write-node (:root full) shifts 0 999)))]
  (assert (identical? ((children (:root full)) 1) ((children (:root changed)) 1)))
  (assert (= [0 999] [(read-at full 0) (read-at changed 0)])))

(with-open [reader (io/reader (first *command-line-args*))]
  (replay (line-seq reader)))

