!(import! &self ../../lib_pln_unified)

; Confidence along a chain of five links, each 0.9 at confidence 0.9.
;
; lib_pln multiplies strengths into the confidence at every step, so it falls
; fast. PeTTaChainer propagates the variance of a Beta with 800 pseudo-counts per
; unit of evidence; its confidence stays high, and along chains it can even rise
; above the premises' (rTreutlein/PeTTaChainer#192). Neither is calibrated yet.

(= (PLN.Prior A1) (stv 0.5 0.9))
(= (PLN.Prior A2) (stv 0.5 0.9))
(= (PLN.Prior A3) (stv 0.5 0.9))
(= (PLN.Prior A4) (stv 0.5 0.9))
(= (PLN.Prior A5) (stv 0.5 0.9))
(= (PLN.Prior A6) (stv 0.5 0.9))

(= (kb)
   ((Sentence ((Inheritance A1 A2) (stv 0.9 0.9)) (l1))
    (Sentence ((Inheritance A2 A3) (stv 0.9 0.9)) (l2))
    (Sentence ((Inheritance A3 A4) (stv 0.9 0.9)) (l3))
    (Sentence ((Inheritance A4 A5) (stv 0.9 0.9)) (l4))
    (Sentence ((Inheritance A5 A6) (stv 0.9 0.9)) (l5))))

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query (kb) (Inheritance A1 A3) 500 50 500)
   ((stv 0.8200000000000001 0.6561000000000001) (l1 l2)))
!(test (pln-query (kb) (Inheritance A1 A6) 500 50 500)
   ((stv 0.6638400000000001 0.1772452456411696) (l1 l2 l3 l4 l5)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (kb) (Inheritance A1 A3) 500 50 500)
   ((stv 0.8200344148094697 0.8934739728599124) (l1 l2)))
!(test (pln-query (kb) (Inheritance A1 A6) 500 50 500)
   ((stv 0.6640659507366669 0.7912606122323046) (l1 l2 l3 l4 l5)))
