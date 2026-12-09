!(import! &self ../../lib_pln_unified)

; Equivalence read backwards: Rain (0.2) and Wet (0.4) overlap at 0.4, so
; P(Wet|Rain) = (1 + 0.4/0.2)·0.4/1.4 = 0.857 and P(Rain|Wet) = (1 + 0.2/0.4)·0.4/1.4 = 0.429.
;
; lib_pln (ab458c9) computes both directions with the forward ratio and answers
; 0.857 backwards too; trueagi-io/PLN#67 fixes it. PeTTaChainer gets each direction
; from the translation's own conversion.

(= (PLN.Prior Rain) (stv 0.2 0.9))
(= (PLN.Prior Wet) (stv 0.4 0.9))

(= (kb)
   ((Sentence ((Equivalence Rain Wet) (stv 0.4 0.9)) (rw))))

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query (kb) (Implication Rain Wet) 200 50 500)
   ((stv 0.8571428571428573 0.9) (rw)))
!(test (pln-query (kb) (Implication Wet Rain) 200 50 500)
   ((stv 0.8571428571428573 0.9) (rw)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (kb) (Implication Rain Wet) 200 50 500)
   ((stv 0.8571428571428573 0.9) (rw)))
!(test (pln-query (kb) (Implication Wet Rain) 200 50 500)
   ((stv 0.42857142857142866 0.9) (rw)))
