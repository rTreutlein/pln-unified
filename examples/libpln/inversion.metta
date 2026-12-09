!(import! &self ../../lib_pln_unified)

; inversion: trueagi-io/PLN ruletests/inversion.metta at ab458c9, with the prior function `STV` written `PLN.Prior`
; and `PLN.Query` written `pln-query`, asked of both backends.
; manual test to experiment with TV of inversion  (of implication and implication)
;
; important is that it takes Truth of target (right-side of the premise) into account


;1. Set up PLN reasoning context
(= (PLN.Prior A) (stv 0.5 1.0))
(= (PLN.Prior B) (stv 0.5 1.0))

;2. Query PLN

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query ((Sentence ((Inheritance B
                                           A) (stv 0.87 0.81)) (1)))
                  (Inheritance A
                               B) 1)
   ((stv 0.87 0.486) (1)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query ((Sentence ((Inheritance B
                                           A) (stv 0.87 0.81)) (1)))
                  (Inheritance A
                               B) 1)
   ((stv 0.8699783037414472 0.8099999999999998) (1)))
