!(import! &self ../../lib_pln_unified)

; FlyingRaven: trueagi-io/PLN examples/FlyingRaven.metta at ab458c9, with the prior function `STV` written `PLN.Prior`
; and `PLN.Query` written `pln-query`, asked of both backends.
(= (PLN.Prior Sam) (stv 0.16 0.9))
(= (PLN.Prior Pingu) (stv 0.16 0.9))
(= (PLN.Prior Penguin) (stv 0.16 0.9))
(= (PLN.Prior Raven) (stv 0.16 0.9))
(= (PLN.Prior Bird) (stv 0.16 0.9))
(= (PLN.Prior (IntSet flies)) (stv 0.16 0.9))

(= (kb)
   ((Sentence ((Inheritance Sam
                            Raven)
               (stv 0.99 0.9)) (1))
    
    (Sentence ((Inheritance Pingu
                            Penguin)
               (stv 0.99 0.9)) (2))
    
    (Sentence ((Implication (Inheritance $1
                                         Penguin)
                            (Not (Inheritance $1
                                              (IntSet flies))))
               (stv 1.0 0.9)) (3))

    (Sentence ((Inheritance Raven
                            Bird)
               (stv 0.99 0.9)) (4))
    
    (Sentence ((Inheritance Penguin
                            Bird)
               (stv 0.99 0.9)) (5))

    (Sentence ((Inheritance Bird
                            (IntSet flies))
               (stv 0.99 0.9)) (6))))

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query (kb)
                  (Inheritance Sam
                               (IntSet flies)))
   ((stv 0.9703557256235827 0.6932852196717858) (1 4 6)))
!(test (pln-query (kb)
                  (Inheritance Pingu
                               (IntSet flies)))
   ((stv 0.009800000000000031 0.8019000000000001) (2 3)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (kb)
                  (Inheritance Sam
                               (IntSet flies)))
   ((stv 0.9562880082626725 0.05939861506097292) (1 3 4 5 6)))
!(test (pln-query (kb)
                  (Inheritance Pingu
                               (IntSet flies)))
   ((stv 0.30174609474698 0.029649869429056258) (1 2 3 5 6)))
