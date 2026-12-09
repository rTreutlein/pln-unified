!(import! &self ../../lib_pln_unified)

; An exception to a default: birds fly, penguins are birds that do not fly. This is
; trueagi-io/PLN's FlyingRaven with realistic priors in place of the uniform 0.16
; (examples/libpln/FlyingRaven.metta has the original).
;
; lib_pln answers each query by its most confident derivation. With these priors
; its answer for Sam leaves [0, 1]: a strength below 0.
; PeTTaChainer merges every route into one answer. For Pingu it revises the
; general route (Pingu → Bird → flies) with the specific one (Pingu → Penguin →
; not flies) instead of letting the specific class override, and the conflict
; shows as a low confidence. Neither handles the exception the way a reader would.

(= (PLN.Prior Sam) (stv 0.001 0.9))
(= (PLN.Prior Pingu) (stv 0.001 0.9))
(= (PLN.Prior Penguin) (stv 0.01 0.9))
(= (PLN.Prior Raven) (stv 0.02 0.9))
(= (PLN.Prior Bird) (stv 0.16 0.9))
(= (PLN.Prior (IntSet flies)) (stv 0.16 0.9))

(= (kb)
   ((Sentence ((Inheritance Sam Raven) (stv 0.99 0.9)) (1))
    (Sentence ((Inheritance Pingu Penguin) (stv 0.99 0.9)) (2))
    (Sentence ((Implication (Inheritance $1 Penguin) (Not (Inheritance $1 (IntSet flies)))) (stv 1.0 0.9)) (3))
    (Sentence ((Inheritance Raven Bird) (stv 0.99 0.9)) (4))
    (Sentence ((Inheritance Penguin Bird) (stv 0.99 0.9)) (5))
    (Sentence ((Inheritance Bird (IntSet flies)) (stv 0.99 0.9)) (6))))

; lib_pln
!(set-pln-backend lib_pln)
!(test (pln-query (kb) (Inheritance Sam (IntSet flies)))
   ((stv -0.043672172619047434 0.7722152962982786) (1 3 4 5)))
!(test (pln-query (kb) (Inheritance Pingu (IntSet flies)))
   ((stv 0.009800000000000031 0.8019000000000001) (2 3)))
; pettachainer
!(set-pln-backend pettachainer)
!(set-pettachainer-steps 1000)
!(test (pln-query (kb) (Inheritance Sam (IntSet flies)))
   ((stv 0.9453807683879565 0.11889535827948287) (1 3 4 5 6)))
!(test (pln-query (kb) (Inheritance Pingu (IntSet flies)))
   ((stv 0.2992603516914552 0.028188461130938057) (1 2 3 5 6)))
