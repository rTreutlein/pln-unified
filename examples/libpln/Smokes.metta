!(import! &self ../../lib_pln_unified)

; Smokes: trueagi-io/PLN examples/Smokes.metta at ab458c9, with the prior function `STV` written `PLN.Prior`
; and `PLN.Query` written `pln-query`, asked of both backends.
(= (PLN.Prior Anna) (stv 0.1667 0.9))
(= (PLN.Prior Bob) (stv 0.1667 0.9))
(= (PLN.Prior Edward) (stv 0.1667 0.9))
(= (PLN.Prior Frank) (stv 0.1667 0.9))
(= (PLN.Prior Gary) (stv 0.1667 0.9))
(= (PLN.Prior Helen) (stv 0.1667 0.9))

(= (kb)
   ((Sentence ((Implication (Inheritance (Product $1 $2) friend)
                            (Implication (Inheritance $1
                                                      (IntSet smokes))
                                         (Inheritance $2
                                                      (IntSet smokes))))
               (stv 0.4 0.9)) (1))
    (Sentence ((Implication (Inheritance $1
                                         (IntSet smokes))
                            (Inheritance $1
                                         (IntSet cancerous)))
               (stv 0.6 0.9)) (2))
    (Sentence ((Inheritance (Product Anna Bob)
                            friend) 
               (stv 1.0 0.9)) (3))
    (Sentence ((Inheritance (Product Anna Edward)
                            friend)
               (stv 1.0 0.9)) (4))
    (Sentence ((Inheritance (Product Anna Frank)
                            friend)
               (stv 1.0 0.9)) (5))
    (Sentence ((Inheritance (Product Edward Frank)
                            friend)
               (stv 1.0 0.9)) (6))
    (Sentence ((Inheritance (Product Gary Helen)
                            friend)
               (stv 1.0 0.9)) (7))
    (Sentence ((Inheritance (Product Gary Frank)
                            friend)
               (stv 0.0 0.9)) (8))
    (Sentence ((Inheritance Anna
                            (IntSet smokes))
               (stv 1.0 0.9)) (9))
    (Sentence ((Inheritance Edward
                            (IntSet smokes))
               (stv 1.0 0.9)) (10))))

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query (kb)
                  (Inheritance Edward
                               (IntSet cancerous)))
   ((stv 0.6 0.486) (2 10)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (kb)
                  (Inheritance Edward
                               (IntSet cancerous)))
   ((stv 0.6 0.8999999649826753) (2 10)))
