;; Chez Scheme, using a recursive product and higher-order constraint predicates.
(import (chezscheme))

(define (split str char)
  (let walk ([start 0] [index 0] [parts '()])
    (cond [(= index (string-length str))
           (reverse (cons (substring str start index) parts))]
          [(char=? (string-ref str index) char)
           (walk (+ index 1) (+ index 1) (cons (substring str start index) parts))]
          [else (walk start (+ index 1) parts)])))

(define (join strs separator)
  (if (null? strs) ""
      (let loop ([rest (cdr strs)] [acc (car strs)])
        (if (null? rest) acc
            (loop (cdr rest) (string-append acc separator (car rest)))))))

(define (domain m)
  (filter (lambda (slot) (bitwise-bit-set? m slot)) '(0 1 2 3)))

(define (cartesian domains)
  (if (null? domains) (list '())
      (let ([tails (cartesian (cdr domains))])
        (apply append
          (map (lambda (head) (map (lambda (tail) (cons head tail)) tails))
               (car domains))))))

(define (relations mask edges predicate)
  (map (lambda (edge)
         (lambda (assignment)
           (or (not (bitwise-bit-set? mask (car edge)))
               (predicate (list-ref assignment (cadr edge))
                          (list-ref assignment (caddr edge))))))
       edges))

(define (row fields)
  (let* ([id (car fields)] [ma (cadr fields)] [mb (caddr fields)]
         [mc (cadddr fields)] [d (list-ref fields 4)] [p (list-ref fields 5)]
         [rules (append (relations d '((0 0 1) (1 0 2) (2 1 2)) (lambda (a b) (not (= a b))))
                        (relations p '((0 0 1) (1 0 2) (2 1 0) (3 1 2) (4 2 0) (5 2 1)) <))]
         [solutions (filter (lambda (assignment) (for-all (lambda (r) (r assignment)) rules))
                            (cartesian (map domain (list ma mb mc))))])
    (display (number->string id))
    (display ",")
    (display (join (map (lambda (t) (join (map number->string t) ":")) solutions) "|"))
    (newline)))

(define (run port)
  (let ([line (get-line port)])
    (unless (eof-object? line)
      (row (map string->number (split line #\,)))
      (run port))))

(call-with-input-file (cadr (command-line)) run)
