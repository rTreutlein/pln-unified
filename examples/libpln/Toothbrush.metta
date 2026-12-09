!(import! &self ../../lib_pln_unified)

; Toothbrush: trueagi-io/PLN examples/Toothbrush.metta at ab458c9, with the prior function `STV` written `PLN.Prior`
; and `PLN.Query` written `pln-query`, asked of both backends.
(= (PLN.Prior X) (stv 0.1 0.99))
(= (PLN.Prior madeOfPlastic) (stv 0.1 0.99))
(= (PLN.Prior heated) (stv 0.1 0.99))
(= (PLN.Prior melted) (stv 0.1 0.99))
(= (PLN.Prior pliable) (stv 0.1 0.99))
(= (PLN.Prior screwlike) (stv 0.1 0.99))
(= (PLN.Prior hardened) (stv 0.1 0.99))
(= (PLN.Prior removed) (stv 0.1 0.99))
(= (PLN.Prior opLighter) (stv 0.1 0.99))
(= (PLN.Prior opReshape) (stv 0.1 0.99))
(= (PLN.Prior opWait) (stv 0.1 0.99))
(= (PLN.Prior opUnscrew) (stv 0.1 0.99))

(= (kb)
   (;Implications
    ; If something is made of plastic, applying the lighter on it will make it heatedIf something is made of plastic, applying the lighter on it will make it heated
    (Sentence ((Implication (Inheritance $X
                                         madeOfPlastic)
                            (Implication (Operation   $X
                                                      opLighter)
                                         (Inheritance $X
                                                      heated))) (stv 0.99 0.99)) (2))

    ; If it's heated it will be melted
    (Sentence ((Implication (Inheritance $X
                                         heated)
                            (Inheritance $X
                                         melted)) (stv 0.99 0.99)) (3))

    ; If it's melted it will be pliable
    (Sentence ((Implication (Inheritance $X
                                         melted)
                            (Inheritance $X
                                         pliable)) (stv 0.99 0.99)) (4))

    ; If it's pliable and reshape is applied, it will be screwlike
    (Sentence ((Implication (Inheritance $X
                                         pliable)
                            (Implication (Operation   $X
                                                      opReshape)
                                         (Inheritance $X
                                                      screwlike))) (stv 0.99 0.99)) (5))

    ; If it's screwlike and we opWait, it will be hardened
    (Sentence ((Implication (Inheritance $X
                                         screwlike)
                            (Implication (Operation   $X
                                                      opWait)
                                         (Inheritance $X
                                                      hardened))) (stv 0.99 0.99)) (6))

     ; If it's hardened, we can use it for opUnscrewing to remove the screw
    (Sentence ((Implication (Inheritance $X
                                         hardened)
                            (Implication (Operation   $X
                                                      opUnscrew)
                                         (Inheritance $X
                                                      removed))) (stv 0.99 0.99)) (7))
    (Sentence ((Inheritance X
                            madeOfPlastic) (stv 0.99 0.99)) (10))
    ; We apply the lighter to it
    (Sentence ((Operation X
                          opLighter) (stv 0.99 0.99)) (11))
    (Sentence ((Operation X
                          opReshape) (stv 0.99 0.99)) (12))
    (Sentence ((Operation X
                          opWait) (stv 0.99 0.99)) (13))    
    (Sentence ((Operation X
                          opUnscrew) (stv 0.99 0.99)) (14))))

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query (kb)
                  (Inheritance X
                               removed)
                  )
   ((stv 0.9013534742103302 0.4776362988903337) (2 3 4 5 6 7 10 11 12 13 14)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (kb)
                  (Inheritance X
                               removed)
                  )
   ((stv 0.9721234607404268 0.27165739788684196) (2 3 4 5 6 7 10 11 12 13 14)))
