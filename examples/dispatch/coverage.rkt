#lang racket/base
(require interval-gaps racket/string racket/file racket/runtime-path)
(define-runtime-path file "shipments.tsv")
(define arrivals
  (for/list ([line (in-list (cdr (file->lines file)))])
    (define n (string->number (car (string-split line "\t"))))
    (span n (+ n 1))))
(define requests (retry-plan (span 1 8) arrivals 3))
(unless (equal? requests (list (span 4 5))) (error 'coverage "unexpected gap"))
(displayln requests)
