#lang racket/base
(require racket/file racket/list racket/string)
(struct tok (kind start end) #:transparent)
(struct node (kind start end op left right) #:transparent)
(define (white? x) (memv x '(9 10 12 13 32)))
(define (letter? x) (or (<= 65 x 90) (<= 97 x 122)))
(define (id-tail? x) (or (letter? x) (<= 48 x 57) (= x 95)))
(define (lex bs)
  (define n (bytes-length bs))
  (define (scan pred i)
    (if (and (< i n) (pred (bytes-ref bs i))) (scan pred (add1 i)) i))
  (let loop ([i 0] [rev '()])
    (if (= i n) (reverse rev)
        (let* ([b (bytes-ref bs i)] [j (add1 i)])
          (define-values (kind end)
            (cond [(white? b) (values #\W (scan white? j))]
                  [(= b 35) (values #\C (scan (lambda (c) (not (memv c '(13 10)))) j))]
                  [(letter? b) (values #\A (scan id-tail? j))]
                  [(memv b '(40 41 43)) (values (integer->char b) j)]
                  [else (values #\X j)]))
          (loop end (cons (tok kind i end) rev))))))
(define (tree->string t)
  (define-values (out get) (values (open-output-string) get-output-string))
  (define (emit t)
    (case (node-kind t)
      [(a) (fprintf out "A:~a-~a" (node-start t) (node-end t))]
      [(g) (fprintf out "G:~a-~a(" (node-start t) (node-end t)) (emit (node-left t)) (display ")" out)]
      [(p) (fprintf out "P:~a-~a@~a(" (node-start t) (node-end t) (node-op t))
           (emit (node-left t)) (display "," out) (emit (node-right t)) (display ")" out)]))
  (emit t)
  (get out))
(define (chart v)
  (define n (vector-length v))
  (define factors (build-vector (+ n 1) (lambda (_) (make-vector (+ n 1) #f))))
  (define expressions (build-vector (+ n 1) (lambda (_) (make-vector (+ n 1) #f))))
  (define (ref tab i j) (vector-ref (vector-ref tab i) j))
  (define (write! tab i j t) (vector-set! (vector-ref tab i) j t))
  (define (token i) (vector-ref v i))
  (define (kind i) (tok-kind (token i)))
  (for* ([width (in-range 1 (add1 n))] [i (in-range 0 (add1 (- n width)))])
    (define j (+ i width))
    (define a (token i))
    (define z (token (- j 1)))
    (define factor
      (cond [(and (= width 1) (char=? (tok-kind a) #\A))
             (node 'a (tok-start a) (tok-end a) #f #f #f)]
            [(and (>= width 3) (char=? (tok-kind a) #\() (char=? (tok-kind z) #\)))
             (define inside (ref expressions (add1 i) (sub1 j)))
             (and inside (node 'g (tok-start a) (tok-end z) #f inside #f))]
            [else #f]))
    (write! factors i j factor)
    (define expression
      (or factor
          (for/or ([k (in-range (add1 i) (sub1 j))] #:when (char=? (kind k) #\+))
            (define left (ref expressions i k))
            (define right (ref factors (add1 k) j))
            (and left right (node 'p (node-start left) (node-end right) (tok-start (token k)) left right)))))
    (write! expressions i j expression))
  (ref expressions 0 n))
(define (diagnosis v n)
  (let loop ([i 0] [depth 0] [need? #t])
    (cond [(= i (vector-length v)) (format "incomplete:~a" n)]
          [else
           (define t (vector-ref v i))
           (define c (tok-kind t))
           (cond [(and need? (char=? c #\A)) (loop (add1 i) depth #f)]
                 [(and need? (char=? c #\()) (loop (add1 i) (add1 depth) #t)]
                 [(and (not need?) (char=? c #\+)) (loop (add1 i) depth #t)]
                 [(and (not need?) (> depth 0) (char=? c #\))) (loop (add1 i) (sub1 depth) #f)]
                 [else (format "unexpected:~a" (tok-start t))])])))
(define (inspect bs)
  (define all (lex bs))
  (define v (list->vector (filter (lambda (t) (not (memv (tok-kind t) '(#\W #\C)))) all)))
  (define message
    (if (> (vector-length v) 64)
        (format "limit:~a" (tok-start (vector-ref v 64)))
        (let ([tree (chart v)]) (if tree (string-append "ok:" (tree->string tree)) (diagnosis v (bytes-length bs))))))
  (string-append message "|"
                 (string-join (map (lambda (t) (format "~a:~a-~a" (tok-kind t) (tok-start t) (tok-end t))) all) ",") ))
(for ([p (in-vector (current-command-line-arguments))]) (displayln (inspect (file->bytes p))))

