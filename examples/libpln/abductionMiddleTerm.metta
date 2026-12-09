!(import! &self ../../lib_pln_unified)

; abductionMiddleTerm: trueagi-io/PLN ruletests/abductionMiddleTerm.metta at ab458c9, with the prior function `STV` written `PLN.Prior`
; and `PLN.Query` written `pln-query`, asked of both backends.
; manual test for the Abduction Rule
;
; important is that the shared right-side term of the two premises is passed
; to the truth function as the middle term: two things that are both cars are
; not thereby one another with a strength above 1


;1. Set up PLN reasoning context
(= (PLN.Prior (Concept Car1)) (stv 0.5 1.0))
(= (PLN.Prior (Concept Car2)) (stv 0.5 1.0))
(= (PLN.Prior (Concept Car)) (stv 0.93 1.0))

;2. Query PLN

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query ((Sentence ((Inheritance (Concept Car1)
                                           (Concept Car)) (stv 0.93 0.9)) (1))
                   (Sentence ((Inheritance (Concept Car2)
                                           (Concept Car)) (stv 0.93 0.9)) (2)))
                  (Inheritance (Concept Car1)
                               (Concept Car2)) 1)
   ((stv 0.5 0.4296469514629556) (1 2)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query ((Sentence ((Inheritance (Concept Car1)
                                           (Concept Car)) (stv 0.93 0.9)) (1))
                   (Sentence ((Inheritance (Concept Car2)
                                           (Concept Car)) (stv 0.93 0.9)) (2)))
                  (Inheritance (Concept Car1)
                               (Concept Car2)) 1)
   ((stv 0.5 0.9857282918055226) (1 2)))
