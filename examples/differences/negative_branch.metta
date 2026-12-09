!(import! &self ../../lib_pln_unified)

; The negative branch of an implication: P(Q|P) = 0.8 and P(Q|¬P) = 0.3, with
; P = 0.5. By total probability P(Q) = 0.5·0.8 + 0.5·0.3 = 0.55, and by Bayes
; P(P|Q) = 0.8·0.3 / (0.8·0.3 + 0.3·0.7) = 0.533 (with P's prior 0.3).
;
; lib_pln's modus ponens fixes P(Q|¬P) at 0.02 and never reads the stated
; negative branch: 0.5·0.8 + 0.5·0.02 = 0.41. Its inversion keeps the strength 0.8.
; Under PeTTaChainer the interface joins the two sentences into one CTV, so both
; answers are exact.

(= (PLN.Prior P) (stv 0.3 0.9))
(= (PLN.Prior Q) (stv 0.5 0.9))

(= (kb)
   ((Sentence (P (stv 0.5 0.9)) (p))
    (Sentence ((Implication P Q) (stv 0.8 0.9)) (pq))
    (Sentence ((Implication (Not P) Q) (stv 0.3 0.9)) (npq))))

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query (kb) Q 200 50 500)
   ((stv 0.41000000000000003 0.32400000000000007) (p pq)))
!(test (pln-query (kb) (Implication Q P) 200 50 500)
   ((stv 0.8 0.48600000000000004) (pq)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (kb) Q 200 50 500)
   ((stv 0.55 0.9349404036734785) (npq p pq)))
!(test (pln-query (kb) (Implication Q P) 200 50 500)
   ((stv 0.5333327232598031 0.8311527820184327) (npq pq)))
