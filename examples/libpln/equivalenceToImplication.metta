!(import! &self ../../lib_pln_unified)

; equivalenceToImplication: trueagi-io/PLN ruletests/equivalenceToImplication.metta at ab458c9, with the prior function `STV` written `PLN.Prior`
; and `PLN.Query` written `pln-query`, asked of both backends.
;1. Set up PLN reasoning context
(= (PLN.Prior Anna) (stv 0.5 1.0))
(= (PLN.Prior Frank) (stv 0.5 1.0))

;2. Query PLN

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query ((Sentence ((Equivalence Anna
                                           Frank) (stv 0.98 0.87)) (1)))
                  (Implication Anna
                               Frank) 1)
   ((stv 0.98989898989899 0.87) (1)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query ((Sentence ((Equivalence Anna
                                           Frank) (stv 0.98 0.87)) (1)))
                  (Implication Anna
                               Frank) 1)
   ((stv 0.98989898989899 0.87) (1)))
