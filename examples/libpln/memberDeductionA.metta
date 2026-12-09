!(import! &self ../../lib_pln_unified)

; memberDeductionA: trueagi-io/PLN ruletests/memberDeductionA.metta at ab458c9, with the prior function `STV` written `PLN.Prior`
; and `PLN.Query` written `pln-query`, asked of both backends.
; manual test for Member deduction Rule
; makes use of Inheritance To Member Rule
; makes use of Revision Rule


;1. Set up PLN reasoning context
(= (PLN.Prior (Concept Tom)) (stv 0.333 1.0))
(= (PLN.Prior (Concept SpeciesA)) (stv 0.333 1.0))
(= (PLN.Prior (Concept SpeciesCats)) (stv 0.333 1.0))

;2. Query PLN

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query (
                   
                   (Sentence ((Member (Concept Tom)
                                      (Concept SpeciesA)) (stv 1.0 1.0)) (1))
                   
                   
                   (Sentence ((Inheritance (Concept SpeciesA)
                                           (Concept SpeciesCats)) (stv 0.75 0.5)) (2))
                   
                   (Sentence ((Inheritance (Concept Tom)
                                           (Concept SpeciesCats)) (stv 0.7 0.5)) (3)))
                  
                  (Member (Concept Tom)
                          (Concept SpeciesCats)) 1)
   ((stv 0.75 0.375) (1 2)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (
                   
                   (Sentence ((Member (Concept Tom)
                                      (Concept SpeciesA)) (stv 1.0 1.0)) (1))
                   
                   
                   (Sentence ((Inheritance (Concept SpeciesA)
                                           (Concept SpeciesCats)) (stv 0.75 0.5)) (2))
                   
                   (Sentence ((Inheritance (Concept Tom)
                                           (Concept SpeciesCats)) (stv 0.7 0.5)) (3)))
                  
                  (Member (Concept Tom)
                          (Concept SpeciesCats)) 1)
   ((stv 0.75 0.5) (1 2)))
