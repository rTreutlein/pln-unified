!(import! &self ../../lib_pln_unified)

; evaluationWithNegationAndInheritanceInversion: trueagi-io/PLN ruletests/evaluationWithNegationAndInheritanceInversion.metta at ab458c9, with the prior function `STV` written `PLN.Prior`
; and `PLN.Query` written `pln-query`, asked of both backends.
;1. Set up PLN reasoning context
(= (PLN.Prior (Concept X)) (stv 0.5 1.0))
(= (PLN.Prior (Concept D)) (stv 0.5 1.0))

;2. Query PLN

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query (
                   (Sentence ((Evaluation (Predicate IsFat)
                                          (List (Concept X))) (stv 1.0 0.9)) (1))
                   (Sentence ((Not (Inheritance (Concept X)
                                                (Concept D))) (stv 0.2 0.9)) (2)))
                  
                  
                  
                  (Evaluation (Predicate IsFat)
                              (List (Concept D))) 4)
   ((stv 0.8 0.38880000000000003) (1 2)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (
                   (Sentence ((Evaluation (Predicate IsFat)
                                          (List (Concept X))) (stv 1.0 0.9)) (1))
                   (Sentence ((Not (Inheritance (Concept X)
                                                (Concept D))) (stv 0.2 0.9)) (2)))
                  
                  
                  
                  (Evaluation (Predicate IsFat)
                              (List (Concept D))) 4)
   ())
