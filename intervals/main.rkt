#lang racket/base
(require racket/list racket/contract)
(struct span (start end) #:transparent
  #:guard (lambda (a b who)
            (unless (and (exact-integer? a) (exact-integer? b) (< a b))
              (raise-arguments-error who "expected integer start < end" "start" a "end" b))
            (values a b)))
(provide (struct-out span)
         (contract-out
          [merge-spans (-> (listof span?) (listof span?))]
          [uncovered (-> span? (listof span?) (listof span?))]
          [covered-length (-> (listof span?) exact-nonnegative-integer?)]))

(define (merge-spans xs)
  (reverse
   (for/fold ([out '()]) ([s (in-list (sort xs < #:key span-start))])
     (if (or (null? out) (> (span-start s) (span-end (car out))))
         (cons s out)
         (cons (span (span-start (car out)) (max (span-end (car out)) (span-end s)))
               (cdr out))))))

(define (covered-length xs)
  (for/sum ([s (in-list (merge-spans xs))]) (- (span-end s) (span-start s))))

(define (uncovered window xs)
  (define stop (span-end window))
  (let loop ([cursor (span-start window)] [rest (merge-spans xs)] [out '()])
    (cond
      [(>= cursor stop) (reverse out)]
      [(or (null? rest) (>= (span-start (car rest)) stop))
       (reverse (cons (span cursor stop) out))]
      [else
       (define next (car rest))
       (loop (max cursor (span-end next)) (cdr rest)
             (if (< cursor (span-start next))
                 (cons (span cursor (span-start next)) out) out))])))

(module+ test
  (require rackunit)
  (check-exn exn:fail? (lambda () (span 4 4)))
  (check-equal? (merge-spans (list (span 2 5) (span 1 2) (span 2 3))) (list (span 1 5)))
  (check-equal? (uncovered (span 1 4) '()) (list (span 1 4)))
  (define choices (for*/list ([a (in-range -2 6)] [b (in-range (add1 a) 7)]) (span a b)))
  (for* ([a choices] [b choices])
    (define xs (list a b))
    (define (points spans)
      (remove-duplicates (sort (append-map (lambda (s) (range (span-start s) (span-end s))) spans) <)))
    (check-equal? (covered-length xs) (length (points xs)))
    (check-equal? (points (uncovered (span 0 5) xs)) (remove* (points xs) (range 5)))))
