!(import! &self ../../lib_pln_unified)

; Modus ponens from an uncertain premise without a stated negative branch: Rain is
; 0.4 likely and makes Wet 0.9 likely; the priors are Rain 0.3, Wet 0.5.
;
; lib_pln assumes P(Wet|¬Rain) = 0.02: 0.4·0.9 + 0.6·0.02 = 0.372, below Wet's own
; prior. PeTTaChainer derives P(Wet|¬Rain) from the priors,
; (0.5 − 0.3·0.9)/(1 − 0.3) = 0.33, and answers 0.4·0.9 + 0.6·0.33 = 0.557.

(= (PLN.Prior Rain) (stv 0.3 0.9))
(= (PLN.Prior Wet) (stv 0.5 0.9))

(= (kb)
   ((Sentence (Rain (stv 0.4 0.9)) (rain))
    (Sentence ((Implication Rain Wet) (stv 0.9 0.9)) (rule))))

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query (kb) Wet 200 50 500)
   ((stv 0.37200000000000005 0.2916) (rain rule)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (kb) Wet 200 50 500)
   ((stv 0.5572313523672077 0.4656004589958513) (rain rule)))
