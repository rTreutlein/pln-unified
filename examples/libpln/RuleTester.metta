!(import! &self ../../lib_pln_unified)

; RuleTester: trueagi-io/PLN ruletests/RuleTester.metta at ab458c9, with the prior function `STV` written `PLN.Prior`
; and `PLN.Query` written `pln-query`, asked of both backends.
;1. Set up PLN reasoning context
(= (PLN.Prior Thunder) (stv 0.142 1.0))
(= (PLN.Prior Donner) (stv 0.142 1.0))
(= (PLN.Prior A) (stv 0.142 1.0))
(= (PLN.Prior B) (stv 0.142 1.0))
(= (PLN.Prior C) (stv 0.142 1.0))
(= (PLN.Prior Sam) (stv 0.142 1.0))
(= (PLN.Prior Raven) (stv 0.142 1.0))
(= (PLN.Prior Penguin) (stv 0.142 1.0))
(= (PLN.Prior Car) (stv 0.142 1.0))

;2. Query PLN
(= (kb) (;Sam is a raven
         (Sentence ((Inheritance Sam
                                 Raven) (stv 0.99 0.9)) (1))
         ;Thunder and Donner are equivalent
         (Sentence ((Equivalence Thunder
                                 Donner) (stv 0.99 0.9)) (2))
         ;A implies C
         (Sentence ((Implication A
                                 C) (stv 0.3 0.9)) (3))
         ;B implies C
         (Sentence ((Implication B
                                 C) (stv 0.6 0.9)) (4))
         ;Penguins are not cars
         (Sentence ((Not (Inheritance Penguin
                                      Car)) (stv 0.99 0.9)) (5))))



;Inversion


;Equivalence to implication

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query (kb) 
                  (Inheritance Penguin
                               Car) 5)
   ((stv 0.010000000000000009 0.9) (5)))
!(test (pln-query (kb) 
                  (Inheritance Raven
                               Sam) 2)
   ((stv 0.99 0.54) (1)))
!(test (pln-query (kb) 
                  (Implication Thunder
                               Donner) 5)
   ((stv 0.9949748743718593 0.9) (2)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (kb) 
                  (Inheritance Penguin
                               Car) 5)
   ((stv 0.010000000000000009 0.9) (5)))
!(test (pln-query (kb) 
                  (Inheritance Raven
                               Sam) 2)
   ((stv 0.9899764450987473 0.9) (1)))
!(test (pln-query (kb) 
                  (Implication Thunder
                               Donner) 5)
   ((stv 0.9949748743718593 0.9) (2)))
