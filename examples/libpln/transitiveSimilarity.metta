!(import! &self ../../lib_pln_unified)

; transitiveSimilarity: trueagi-io/PLN ruletests/transitiveSimilarity.metta at ab458c9, with the prior function `STV` written `PLN.Prior`
; and `PLN.Query` written `pln-query`, asked of both backends.
; manual test for transitive similarity


;1. Set up PLN reasoning context
(= (PLN.Prior A) (stv 0.333 1.0))
(= (PLN.Prior B) (stv 0.333 1.0))
(= (PLN.Prior C) (stv 0.333 1.0))

;2. Query PLN

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query (
                   (Sentence ((Similarity A B) (stv 1.0 0.89)) (1))
                   
                   (Sentence ((Similarity B C) (stv 1.0 0.5)) (2)))
                  (Similarity A C))
   ((stv 1.0 0.445) (1 2)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (
                   (Sentence ((Similarity A B) (stv 1.0 0.89)) (1))
                   
                   (Sentence ((Similarity B C) (stv 1.0 0.5)) (2)))
                  (Similarity A C))
   ((stv 1.0 0.47087868293695395) (1 2)))
