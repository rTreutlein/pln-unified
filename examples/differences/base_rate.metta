!(import! &self ../../lib_pln_unified)

; Inversion and the base rate: a test detects a rare condition 90% of the time
; (P(Positive|Cancer) = 0.9), the condition has a 1% base rate and 10% of tests are
; positive. Bayes: P(Cancer|Positive) = 0.9·0.01/0.1 = 0.09.
;
; lib_pln's inversion keeps the strength of the link it inverts and answers 0.9,
; the base-rate fallacy. PeTTaChainer applies Bayes with the priors.

(= (PLN.Prior Cancer) (stv 0.01 0.9))
(= (PLN.Prior Positive) (stv 0.1 0.9))

(= (kb)
   ((Sentence ((Implication Cancer Positive) (stv 0.9 0.9)) (sensitivity))))

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query (kb) (Implication Positive Cancer) 200 50 500)
   ((stv 0.9 0.48600000000000004) (sensitivity)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (kb) (Implication Positive Cancer) 200 50 500)
   ((stv 0.09012027363674145 0.45664483904987097) (sensitivity)))
