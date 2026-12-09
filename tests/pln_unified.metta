!(import! &self ../lib_pln_unified)

; One lib_pln knowledge base per rule, asked of both backends through
; lib_pln_unified (README.md). Each test pins what the backend
; answers today: the most confident answer and the sentence ids its proof uses.
; The two columns differ where the truth-value formulas differ; the document
; explains every row.

(= (PLN.Prior A) (stv 0.5 0.9))
(= (PLN.Prior B) (stv 0.6 0.9))
(= (PLN.Prior C) (stv 0.7 0.9))
(= (PLN.Prior P) (stv 0.3 0.9))
(= (PLN.Prior Q) (stv 0.5 0.9))
(= (PLN.Prior Rain) (stv 0.2 0.9))
(= (PLN.Prior Wet) (stv 0.4 0.9))
(= (PLN.Prior Dog) (stv 0.3 0.9))
(= (PLN.Prior Animal) (stv 0.5 0.9))

(= (chain-kb)
   ((Sentence ((Inheritance A B) (stv 0.25 0.9)) (ab))
    (Sentence ((Inheritance B C) (stv 0.5 0.9)) (bc))))

(= (rule-kb)
   ((Sentence (P (stv 1.0 0.9)) (p))
    (Sentence ((Implication P Q) (stv 0.8 0.9)) (pq))))

(= (negated-kb)
   ((Sentence ((Not P) (stv 0.9 0.9)) (np))
    (Sentence ((Implication P Q) (stv 0.8 0.9)) (pq))))

(= (revision-kb)
   ((Sentence ((Inheritance A B) (stv 0.2 0.5)) (ab1))
    (Sentence ((Inheritance A B) (stv 0.6 0.5)) (ab2))))

(= (member-kb)
   ((Sentence ((Member x A) (stv 1.0 0.9)) (xa))
    (Sentence ((Inheritance A B) (stv 0.8 0.9)) (ab))))

(= (abduction-kb)
   ((Sentence ((Inheritance A C) (stv 0.8 0.9)) (ac))
    (Sentence ((Inheritance B C) (stv 0.7 0.9)) (bc))))

(= (induction-kb)
   ((Sentence ((Inheritance C A) (stv 0.6 0.9)) (ca))
    (Sentence ((Inheritance C B) (stv 0.7 0.9)) (cb))))

(= (evaluation-kb)
   ((Sentence ((Evaluation f (List x)) (stv 1.0 0.9)) (fx))
    (Sentence ((Implication (Evaluation f (List x)) (Evaluation g (List x))) (stv 0.7 0.9)) (fg))))

; Overlap 0.4 of Rain (0.2) and Wet (0.4): P(Wet|Rain) = 0.857, P(Rain|Wet) = 0.429.
(= (equivalence-kb)
   ((Sentence ((Equivalence Rain Wet) (stv 0.4 0.9)) (rw))
    (Sentence (Wet (stv 1.0 0.9)) (w))))

(= (similarity-kb)
   ((Sentence ((Similarity Dog Animal) (stv 0.5 0.9)) (da))
    (Sentence ((Member max Animal) (stv 1.0 0.9)) (ma))))

(= (rain-wet-kb)
   ((Sentence ((Implication Rain Wet) (stv 0.857 0.9)) (rw))))

; A statement in PeTTaChainer's own form, read by lib_pln as a plain term.
(= (statement-kb)
   ((Sentence ((Dog max) (stv 1.0 0.9)) (d))
    (Sentence ((Implication (Dog max) (Animal max)) (stv 0.9 0.9)) (i))))

; lib_pln
!(set-pln-backend lib_pln)
; deduction
!(test (pln-query (chain-kb) (Inheritance A C) 200 50 500)
   ((stv 0.8499999999999999 0.17945351604168377) (ab bc)))
; inversion
!(test (pln-query (chain-kb) (Inheritance B A) 200 50 500)
   ((stv 0.25 0.48600000000000004) (ab)))
; modus ponens
!(test (pln-query (rule-kb) Q 200 50 500)
   ((stv 0.8 0.6480000000000001) (p pq)))
; implication inversion
!(test (pln-query (rule-kb) (Implication Q P) 200 50 500)
   ((stv 0.8 0.48600000000000004) (pq)))
; modus ponens from a negation
!(test (pln-query (negated-kb) Q 200 50 500)
   ((stv 0.09799999999999999 0.0648) (np pq)))
; revision
!(test (pln-query (revision-kb) (Inheritance A B) 200 50 500)
   ((stv 0.4 0.6666666666666666) (ab1 ab2)))
; member deduction
!(test (pln-query (member-kb) (Member x B) 200 50 500)
   ())
; abduction
!(test (pln-query (abduction-kb) (Inheritance A B) 200 50 500)
   ((stv 0.6 0.3932038834951457) (ac bc)))
; induction
!(test (pln-query (induction-kb) (Inheritance A B) 200 50 500)
   ((stv 0.6466666666666666 0.3618379068283344) (ca cb)))
; evaluation
!(test (pln-query (evaluation-kb) (Evaluation g (List x)) 200 50 500)
   ((stv 0.7 0.567) (fg fx)))
; equivalence queried: lib_pln answers the stated sentence, and derives none
; from implications
!(test (pln-query (equivalence-kb) (Equivalence Rain Wet) 200 50 500)
   ((stv 0.4 0.9) (rw)))
!(test (pln-query (rain-wet-kb) (Equivalence Rain Wet) 200 50 500)
   ())
; equivalence, read backwards with the forward direction's prior ratio
!(test (pln-query (equivalence-kb) Rain 200 50 500)
   ((stv 0.8571428571428573 0.6942857142857145) (rw w)))
; similarity: symmetric modus ponens applies to a whole term, not to its members
!(test (pln-query (similarity-kb) (Member max Dog) 200 50 500)
   ())
; a PeTTaChainer statement
!(test (pln-query (statement-kb) (Animal max) 200 50 500)
   ((stv 0.9 0.7290000000000001) (d i)))
; no connection
!(test (pln-query (chain-kb) (Inheritance A D) 200 50 500)
   ())

; pettachainer
!(set-pln-backend pettachainer)
; deduction
!(test (pln-query (chain-kb) (Inheritance A C) 200 50 500)
   ((stv 0.8746773611612222 0.9338442087952169) (ab bc)))
; inversion
!(test (pln-query (chain-kb) (Inheritance B A) 200 50 500)
   ((stv 0.2083414268612127 0.8799263757752318) (ab)))
; modus ponens
!(test (pln-query (rule-kb) Q 200 50 500)
   ((stv 0.8 0.8999998961471182) (p pq)))
; implication inversion
!(test (pln-query (rule-kb) (Implication Q P) 200 50 500)
   ((stv 0.48000389368656754 0.7311866028990321) (pq)))
; modus ponens from a negation
!(test (pln-query (negated-kb) Q 200 50 500)
   ((stv 0.41438527141310855 0.2709738978871922) (np pq)))
; revision
!(test (pln-query (revision-kb) (Inheritance A B) 200 50 500)
   ((stv 0.4 0.6666666666666666) (ab1 ab2)))
; member deduction
!(test (pln-query (member-kb) (Member x B) 200 50 500)
   ((stv 0.8 0.8999999094349376) (ab xa)))
; abduction
!(test (pln-query (abduction-kb) (Inheritance A B) 200 50 500)
   ((stv 0.5999972222993806 0.8346264738670736) (ac bc)))
; induction
!(test (pln-query (induction-kb) (Inheritance A B) 200 50 500)
   ((stv 0.6466815053274465 0.8051984611875946) (ca cb)))
; evaluation
!(test (pln-query (evaluation-kb) (Evaluation g (List x)) 200 50 500)
   ((stv 0.7 0.8999999471230719) (fg fx)))
; equivalence, as a BiImplication with each direction's conditional
!(test (pln-query (equivalence-kb) Rain 200 50 500)
   ((stv 0.42857142857142866 0.8999999466837393) (rw w)))
; similarity, between classes
!(test (pln-query (similarity-kb) (Member max Dog) 200 50 500)
   ((stv 0.5333333333333333 0.8999999212554707) (da ma)))
; a symmetric query: the overlap xy/(x + y − xy) of the two directions, at the
; lower confidence; with one direction stated the other is its inversion
!(test (pln-query (equivalence-kb) (Equivalence Rain Wet) 200 50 500)
   ((stv 0.4000000000000001 0.9) (rw)))
!(test (pln-query (rain-wet-kb) (Equivalence Rain Wet) 200 50 500)
   ((stv 0.39991670037918176 0.6792001187619372) (rw)))
!(test (pln-query (similarity-kb) (Similarity Dog Animal) 200 50 500)
   ((stv 0.5000023435852168 0.9000059996400216) (da)))
; a PeTTaChainer statement
!(test (pln-query (statement-kb) (Animal max) 200 50 500)
   ((stv 0.9 0.8999997566206795) (d i)))
; no connection
!(test (pln-query (chain-kb) (Inheritance A D) 200 50 500)
   ())

; A symmetric link nested in another term returns its error and runs nothing.
!(test (pln-query ((Sentence ((Implication (Similarity A B) P) (stv 0.5 0.9)) (s))) P 200 50 500)
   (Error (Similarity A B) "a symmetric link is only a sentence or a query under PeTTaChainer"))
!(test (set-pln-backend nars) (Error nars "the backend is lib_pln or pettachainer"))
