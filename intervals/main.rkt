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

;; Profile only boundaries, even when coordinates are far apart.
(struct band (range depth) #:transparent)
(provide band? band-range band-depth
         (contract-out
          [coverage-profile (-> span? (listof span?) (listof band?))]
          [retry-plan (-> span? (listof span?) exact-positive-integer? (listof span?))]
          [intersect-spans (-> (listof span?) (listof span?) (listof span?))]))

(define (coverage-profile window xs)
  (define lo (span-start window))
  (define hi (span-end window))
  (define deltas (make-hash (list (cons lo 0) (cons hi 0))))
  (for ([s (in-list xs)])
    (define a (max lo (span-start s)))
    (define b (min hi (span-end s)))
    (when (< a b)
      (hash-update! deltas a add1 0)
      (hash-update! deltas b sub1 0)))
  (define boundaries
    (sort (for/list ([(k v) (in-hash deltas)]
                     #:when (or (= k lo) (= k hi) (not (zero? v)))) k) <))
  (define-values (rev depth)
    (for/fold ([result '()] [count 0])
              ([a (in-list boundaries)] [b (in-list (cdr boundaries))])
      (define next (+ count (hash-ref deltas a)))
      (values (cons (band (span a b) next) result) next)))
  (reverse rev))

(define (retry-plan window received limit)
  (for*/list ([gap (in-list (uncovered window received))]
              [a (in-range (span-start gap) (span-end gap) limit)])
    (span a (min (span-end gap) (+ a limit)))))

(define (intersect-spans left right)
  (let loop ([xs (merge-spans left)] [ys (merge-spans right)] [result '()])
    (cond
      [(or (null? xs) (null? ys)) (reverse result)]
      [else
       (define x (car xs))
       (define y (car ys))
       (define a (max (span-start x) (span-start y)))
       (define b (min (span-end x) (span-end y)))
       (loop (if (= b (span-end x)) (cdr xs) xs)
             (if (= b (span-end y)) (cdr ys) ys)
             (if (< a b) (cons (span a b) result) result))])))

(module+ test
  (define window (span 0 5))
  (check-equal? (map band-depth (coverage-profile window (list (span 0 3) (span 3 5)))) '(1))
  (check-equal? (map band-depth (coverage-profile (span 0 (expt 10 30)) '())) '(0))
  (check-equal? (retry-plan (span 0 9) '() 4) (list (span 0 4) (span 4 8) (span 8 9)))
  (for* ([x choices] [y choices])
    (define ranges (list x y))
    (define result (coverage-profile window ranges))
    (define (positions s) (range (span-start s) (span-end s)))
    (check-equal? (append-map (lambda (b) (positions (band-range b))) result) (range 5))
    (check-equal? (append-map (lambda (b) (make-list (length (positions (band-range b))) (band-depth b))) result)
                  (for/list ([i (in-range 5)])
                    (count (lambda (s) (member i (positions s))) ranges)))
    (check-equal? (append-map positions (intersect-spans (list x) (list y)))
                  (filter (lambda (i) (member i (positions y))) (positions x)))
    (check-equal? (merge-spans (retry-plan window ranges 2)) (uncovered window ranges))))
