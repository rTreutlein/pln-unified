!(import! &self ../../lib_pln_unified)

; inductionMiddleTerm: trueagi-io/PLN ruletests/inductionMiddleTerm.metta at ab458c9, with the prior function `STV` written `PLN.Prior`
; and `PLN.Query` written `pln-query`, asked of both backends.
; manual test for the Induction Rule
;
; important is that the shared left-side term of the two premises is passed
; to the truth function as the middle term


;1. Set up PLN reasoning context
(= (PLN.Prior (Concept A)) (stv 0.5 1.0))
(= (PLN.Prior (Concept B)) (stv 0.4 1.0))
(= (PLN.Prior (Concept C)) (stv 0.2 1.0))

;2. Query PLN

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query ((Sentence ((Inheritance (Concept C)
                                           (Concept A)) (stv 0.8 0.9)) (1))
                   (Sentence ((Inheritance (Concept C)
                                           (Concept B)) (stv 0.6 0.9)) (2)))
                  (Inheritance (Concept A)
                               (Concept B)) 1)
   ((stv 0.43 0.3270524899057874) (1 2)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query ((Sentence ((Inheritance (Concept C)
                                           (Concept A)) (stv 0.8 0.9)) (1))
                   (Sentence ((Inheritance (Concept C)
                                           (Concept B)) (stv 0.6 0.9)) (2)))
                  (Inheritance (Concept A)
                               (Concept B)) 1)
   ((stv 0.4300869248841349 0.4021184104864237) (1 2)))
