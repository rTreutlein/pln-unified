!(import! &self ../../lib_pln_unified)

; Which derivation answers. From A→B 0.25 and B→C 0.5 (priors A 0.5, B 0.6,
; C 0.7), deduction gives A→C = 0.25·0.5 + 0.75·(0.7 − 0.6·0.5)/0.4 = 0.875.
;
; lib_pln returns its single most confident derivation from any rule; here that is
; induction over the inverted link B→A (0.85, 0.179), which outranks the
; deduction (0.875, 0.101). PeTTaChainer merges every derivation of the statement
; into one answer and gives the deduction's strength.

(= (PLN.Prior A) (stv 0.5 0.9))
(= (PLN.Prior B) (stv 0.6 0.9))
(= (PLN.Prior C) (stv 0.7 0.9))

(= (kb)
   ((Sentence ((Inheritance A B) (stv 0.25 0.9)) (ab))
    (Sentence ((Inheritance B C) (stv 0.5 0.9)) (bc))))

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query (kb) (Inheritance A C) 200 50 500)
   ((stv 0.8499999999999999 0.17945351604168377) (ab bc)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (kb) (Inheritance A C) 200 50 500)
   ((stv 0.8746773611612222 0.9338442087952169) (ab bc)))
