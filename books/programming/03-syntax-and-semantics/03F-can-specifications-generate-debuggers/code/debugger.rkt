#lang racket/base
(require redex/reduction-semantics racket/list racket/match racket/port json)

(define-language Debug
  (n natural)
  (C (skip n) (bump n n) (set n n) (seq n C C) (repeat n n C) (zero n C C))
  (E hole (seq n E C))
  (S (cfg C n n)))

(define core
  (reduction-relation Debug #:domain S
    (--> (cfg (in-hole E (bump n_id n_k)) n_s n_old)
         (cfg (in-hole E (skip n_id)) ,(+ (term n_s) (term n_k)) n_id) bump)
    (--> (cfg (in-hole E (set n_id n_k)) n_s n_old)
         (cfg (in-hole E (skip n_id)) n_k n_id) set)
    (--> (cfg (in-hole E (seq n_id (skip n_child) C)) n_s n_old)
         (cfg (in-hole E C) n_s n_id) handoff)))

(define extended
  (extend-reduction-relation core Debug
    (--> (cfg (in-hole E (repeat n_id 0 C)) n_s n_old)
         (cfg (in-hole E (skip n_id)) n_s n_id) repeat-done)
    (--> (cfg (in-hole E (repeat n_id n_count C)) n_s n_old)
         (cfg (in-hole E (seq n_id C (repeat n_id ,(sub1 (term n_count)) C))) n_s n_id)
         (side-condition (positive? (term n_count))) repeat-next)
    (--> (cfg (in-hole E (zero n_id C_yes C_no)) 0 n_old)
         (cfg (in-hole E C_yes) 0 n_id) zero-yes)
    (--> (cfg (in-hole E (zero n_id C_yes C_no)) n_s n_old)
         (cfg (in-hole E C_no) n_s n_id)
         (side-condition (positive? (term n_s))) zero-no)))

(define (decode ast)
  (cons (string->symbol (car ast))
        (for/list ([arg (in-list (cdr ast))]) (if (list? arg) (decode arg) arg))))
(define (encode ast)
  (cons (symbol->string (car ast))
        (for/list ([arg (in-list (cdr ast))]) (if (list? arg) (encode arg) arg))))

;; Only these rules drive execution and name the next event. The adapter never
;; inspects a command constructor other than the terminal case.
(define (trace rules ast initial budget)
  (let loop ([s (list 'cfg ast initial 0)] [fuel budget] [events '()])
    (match s
      [(list 'cfg (list 'skip _) final _) (hasheq 'events (reverse events) 'final final)]
      [_
       (when (zero? fuel) (error 'trace "budget exhausted"))
       (match (apply-reduction-relation/tag-with-names rules s)
         [(list (list label (and next (list 'cfg cmd state source))))
          (loop next (sub1 fuel)
                (cons (hasheq 'rule label 'source source 'ast (encode cmd) 'state state) events))]
         [results (error 'trace "expected one successor; found ~a for ~a" (length results) s)])])))

(module+ main
  (define input (read-json))
  (write-json
   (for/list ([job (in-list input)])
     (define results
       (trace (if (hash-ref job 'core) core extended)
              (decode (hash-ref job 'ast)) (hash-ref job 'initial) 300))
     (hash-set results 'name (hash-ref job 'name))))
  (newline))

(module+ test
  (require rackunit)
  (check-equal? (trace core '(skip 0) 6 0) (hasheq 'events '() 'final 6))
  (check-exn #rx"budget exhausted" (lambda () (trace extended '(bump 2 1) 0 0)))
  (check-exn #rx"found 0" (lambda () (trace core '(repeat 0 1 (bump 1 1)) 0 20)))
  (check-equal? (hash-ref (trace extended '(repeat 0 2 (bump 1 3)) 0 20) 'final) 6))

