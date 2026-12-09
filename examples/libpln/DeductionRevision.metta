!(import! &self ../../lib_pln_unified)

; DeductionRevision: trueagi-io/PLN examples/DeductionRevision.metta at ab458c9, with the prior function `STV` written `PLN.Prior`
; and `PLN.Query` written `pln-query`, asked of both backends.
(= (PLN.Prior A) (stv 0.5 0.9))
(= (PLN.Prior B) (stv 0.25 0.9))
(= (PLN.Prior C) (stv 0.25 0.9))
(= (PLN.Prior D) (stv 0.5 0.9))

(= (kb)
   ((Sentence ((Inheritance A B) (stv 0.25 0.9)) (1))
    (Sentence ((Inheritance A C) (stv 0.25 0.9)) (2))
    (Sentence ((Inheritance B D) (stv 0.5 0.9)) (3))
    (Sentence ((Inheritance C D) (stv 0.5 0.9)) (4))
   ))

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query (kb) (Inheritance A D) 100 30 100)
   ((stv 0.5 0.30429942952553224) (1 2 3 4)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (kb) (Inheritance A D) 100 30 100)
   ((stv 0.5 0.5074948071325299) (1 2 3 4)))
