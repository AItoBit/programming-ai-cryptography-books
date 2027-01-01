#lang racket/base
(require (for-syntax racket/base))
(provide pipeline)
(define-syntax pipeline
  (syntax-rules ()
    [(_ seed) seed]
    [(_ seed (name body) more ...)
     (let ([carrier seed])
       (pipeline (let ([name carrier]) body) more ...))]))

;; Deliberately gives a temporary the lexical context of the caller.
(define-syntax (bad-pipeline form)
  (syntax-case form ()
    [(_ seed name body)
     (with-syntax ([leaky (datum->syntax #'name 'carrier)])
       #'(let ([leaky seed]) (let ([name leaky]) body)))]))

(define-syntax (expanded-datum form)
  (syntax-case form ()
    [(_ expr) #`(quote #,(syntax->datum (local-expand #'expr 'expression null)))]))

(module+ main
  (for ([i (in-range 64)])
    (let* ([carrier (+ 100 i)] [name (+ 700 i)] [calls 0]
           [got (pipeline (begin (set! calls (add1 calls)) i)
                          (name (+ name carrier))
                          (x (+ (* 2 x) name)))])
      (unless (and (= got (+ 900 (* 5 i))) (= name (+ 700 i))
                   (= carrier (+ 100 i)) (= calls 1))
        (error 'pipeline "lexical or order mismatch on ~a" i))
      (printf "~a,~a,~a,~a,~a\n" i got carrier name calls)))
  (define result
    (let* ([carrier 100] [good (pipeline 2 (x (+ x carrier)))]
                        [bad (bad-pipeline 2 x (+ x carrier))])
      (list good bad carrier)))
  (unless (equal? result '(102 4 100)) (error 'pipeline "negative control"))
  (unless (= (pipeline 7) 7) (error 'pipeline "empty pipeline"))
  (unless (= (pipeline 3 (x (pipeline x (x (+ x 2)))) (x (* x 2))) 10)
    (error 'pipeline "nested pipeline"))
  (printf "negative,~a,~a,~a\n" (car result) (cadr result) (caddr result))
  (write (expanded-datum (let ([carrier 100]) (pipeline 2 (x (+ x carrier)))))
         (current-error-port))
  (newline (current-error-port)))
