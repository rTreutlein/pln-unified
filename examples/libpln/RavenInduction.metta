!(import! &self ../../lib_pln_unified)

; RavenInduction: trueagi-io/PLN examples/RavenInduction.metta at ab458c9, with the prior function `STV` written `PLN.Prior`
; and `PLN.Query` written `pln-query`, asked of both backends.
(= (PLN.Prior rv1) (stv 0.25 0.9))
(= (PLN.Prior rv2) (stv 0.25 0.9))
(= (PLN.Prior raven) (stv 0.25 0.9))
(= (PLN.Prior (IntSet black)) (stv 0.25 0.9))

(= (kb)
   ((Sentence ((Inheritance rv1 raven) (stv 0.9 0.9)) (1))
    (Sentence ((Inheritance rv2 raven) (stv 0.9 0.9)) (2))
    (Sentence ((Inheritance rv1 (IntSet black)) (stv 0.8 0.9)) (3))
    (Sentence ((Inheritance rv2 (IntSet black)) (stv 0.0 0.9)) (4))
   ))

; lib_pln
!(set-pln-backend lib_pln)
; upstream expects ((stv 0.38000000000000006 0.6541049798115747) (1 2 3 4))
!(test (pln-query (kb) (Inheritance raven (IntSet black)))
   ((stv 0.7266666666666668 0.3932038834951457) (1 3)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (kb) (Inheritance raven (IntSet black)))
   ((stv 0.4340210632765613 0.5235562706689381) (1 2 3 4)))
