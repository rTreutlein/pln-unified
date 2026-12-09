!(import! &self ../../lib_pln_unified)

; evaluationImplicationRuleA: trueagi-io/PLN ruletests/evaluationImplicationRuleA.metta at ab458c9, with the prior function `STV` written `PLN.Prior`
; and `PLN.Query` written `pln-query`, asked of both backends.
;1. Set up PLN reasoning context
(= (PLN.Prior (List (Concept Tom))) (stv 0.25 1.0))
(= (PLN.Prior (List (Concept Cat))) (stv 0.25 1.0))
(= (PLN.Prior (Predicate IsFat)) (stv 0.25 1.0))
(= (PLN.Prior (Predicate IsReallyFat)) (stv 0.25 1.0))

;2. Query PLN

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query (
                   (Sentence ((Evaluation (Predicate IsReallyFat)
                                          (List (Concept Cat))) (stv 1.0 0.9)) (1))
                   
                   (Sentence ((Implication (Predicate IsReallyFat)
                                           (Predicate IsFat)) (stv 1.0 0.9)) (2))
                   
                   
                   (Sentence ((Inheritance (Concept Tom)
                                           (Concept Cat)) (stv 1.0 0.9)) (3)))
                  
                  (Evaluation (Predicate IsFat)
                              (List (Concept Tom))) 10)
   ((stv 1.0 0.7290000000000001) (1 2 3)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (
                   (Sentence ((Evaluation (Predicate IsReallyFat)
                                          (List (Concept Cat))) (stv 1.0 0.9)) (1))
                   
                   (Sentence ((Implication (Predicate IsReallyFat)
                                           (Predicate IsFat)) (stv 1.0 0.9)) (2))
                   
                   
                   (Sentence ((Inheritance (Concept Tom)
                                           (Concept Cat)) (stv 1.0 0.9)) (3)))
                  
                  (Evaluation (Predicate IsFat)
                              (List (Concept Tom))) 10)
   ())
