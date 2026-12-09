;; One PLN interface, two backends: lib_pln's input format, answered by
;; lib_pln or by PeTTaChainer (README.md).
;;
;; Input is lib_pln's:
;;   a knowledge base  ((Sentence (<term> (stv s c)) (<id>)) ...)
;;   node priors       (= (PLN.Prior <node>) (stv p c))
;; `PLN.Prior` is lib_pln's `STV` function renamed (third_party/PLN/PROVENANCE.md):
;; lib_pln's one-argument `STV` and PeTTaChainer's two-argument STV truth value
;; cannot be loaded into one space.
;;
;;   !(set-pln-backend pettachainer)            ; or lib_pln, the default
;;   !(pln-query (kb) (Inheritance A C) 100)
;;   -> ((stv s c) (<id> ...))   the most confident answer and its evidence, or ()
!(import! &self (library lib_import))
!(git-import!
   "https://github.com/rTreutlein/PeTTaChainer.git"
   ""
   "./repos"
   "33cca3436747b94402a7f83f245c3aec43322ddf")
!(import! &self (library PeTTaChainer lib_pettachainer))
!(import! &self third_party/PLN/lib_pln)
;; PeTTa's builtin `Predicate` would evaluate lib_pln's (Predicate p) wrapper
;; instead of keeping it as data; lib_pln's own rule tests remove it the same way.
!(translatePredicate (retractall (Predicate (fun Predicate))))

!(change-state! pln_backend lib_pln)
!(change-state! pln_kb_count 0)

!(change-state! pettachainer_steps from-query)

(= (set-pln-backend $backend)
   (if (is-member $backend (lib_pln pettachainer))
      (change-state! pln_backend $backend)
      (Error $backend "the backend is lib_pln or pettachainer")))

;; lib_pln's query forms with a budget: the knowledge base as tasks and beliefs
;; (with the configured or explicit queue sizes), or tasks and beliefs apart.
;; `$steps` is each backend's own budget: task selections for lib_pln, backward
;; expansions for PeTTaChainer. PeTTaChainer searches backward from the query, so
;; it reads the tasks only as further knowledge and ignores the queue sizes.
(= (pln-query $kb $term)
   (pln-query $kb $term (PLN.Config.MaxSteps)))

(= (pln-query $kb $term $steps)
   (pln-query $kb $kb $term $steps (PLN.Config.TaskQueueSize) (PLN.Config.BeliefQueueSize)))

(= (pln-query $kb $term $steps $taskqueuesize $beliefqueuesize)
   (pln-query $kb $kb $term $steps $taskqueuesize $beliefqueuesize))

(= (pln-query $tasks $beliefs $term $steps $taskqueuesize $beliefqueuesize)
   (case (car-atom (collapse (get-state pln_backend))) (
      (lib_pln (PLN.Query $tasks $beliefs $term $steps $taskqueuesize $beliefqueuesize))
      (pettachainer (pettachainer-query (ConcatUnique $beliefs $tasks) $term (pettachainer-steps $steps))))))

;; PeTTaChainer's budget counts backward expansions, not lib_pln's task
;; selections, so lib_pln's few steps are often too few for it. By default it
;; takes the query's $steps; (set-pettachainer-steps <n>) gives it its own.
(= (set-pettachainer-steps $steps) (change-state! pettachainer_steps $steps))

(= (pettachainer-steps $steps)
   (let $own (car-atom (collapse (get-state pettachainer_steps)))
      (if (== $own from-query) $steps $own)))

;; Every sentence and the query are translated first; a term that cannot be
;; translated returns its error and runs nothing. Each call then compiles its
;; sentences into a knowledge base of its own, sets the priors lib_pln would read
;; as base rates, and answers in lib_pln's shape: the most confident answer
;; (lib_pln's BestConfidenceCandidate) with the sentence ids its proof uses as the
;; stamp. An answer at confidence 0 carries no evidence and is no answer, as
;; lib_pln derives none. A symmetric query asks for both implications and
;; answers their overlap (pettachainer-overlap).
(= (pettachainer-query $sentences $term $steps)
   (let* (($goal (pettachainer-goal $term))
          ($facts (collapse (let (Sentence ($t (stv $s $c)) $stamp) (superpose $sentences)
                               (case $stamp (
                                  (($id) (pettachainer-sentence-fact $sentences $id $t $s $c))
                                  ($_other (Error $stamp "PeTTaChainer names a sentence by one id")))))))
          ($errors (collapse (translation-error (cons-atom $goal $facts)))))
      (if (== $errors ())
         (let* (($kb (let $n (+ 1 (car-atom (collapse (get-state pln_kb_count))))
                        (let $_ (change-state! pln_kb_count $n) (atom_concat pln_kb_ $n))))
                ($terms (cons-atom $term (collapse (let (Sentence ($t $_tv) $_stamp) (superpose $sentences) $t))))
                ($nodes (unique-atom (collapse (let $t (superpose $terms) (prior-node $t)))))
                ($_priors (collapse (let ($kind $node) (superpose $nodes)
                                       (let (stv $p $c) (PLN.Prior $node)
                                          (set-base-rate $kb (base-rate-pattern $kind $node) (STV $p $c))))))
                ($_added (collapse (let $fact (superpose $facts) (compileadd $kb $fact))))
                ($ids (collapse (let (Sentence $_tv ($id)) (superpose $sentences) $id))))
            (case $goal (
               ((overlap $forward $backward)
                  (pettachainer-overlap (pettachainer-answer $kb $steps $forward $ids)
                                        (pettachainer-answer $kb $steps $backward $ids)))
               ($_statement (pettachainer-answer $kb $steps $goal $ids)))))
         (car-atom $errors))))

(= (pettachainer-answer $kb $steps $goal $ids)
   (BestConfidenceCandidate
      (collapse (let (: $proof $_answer (STV $s $c)) (query $steps $kb (: $_prf $goal $_tv))
                   (if (> $c 0.0)
                      ((stv $s $c) (sort-atom (unique-atom (collapse (proof-id $proof $ids)))))
                      (empty))))))

;; The overlap |A∩B|/|A∪B| of x = P(B|A) and y = P(A|B) is xy/(x + y − xy): no
;; prior is needed, as |A∩B| = x·P(A) = y·P(B). The two directions usually share
;; evidence (one is often the other's Bayes inversion), so the answer takes the
;; lower confidence rather than combining them as independent (rTreutlein/PeTTaChainer#197).
(= (pettachainer-overlap $forward $backward)
   (case ($forward $backward) (
      ((((stv $x $cx) $fids) ((stv $y $cy) $bids))
         ((stv (if (> (+ $x $y) 0.0) (/ (* $x $y) (- (+ $x $y) (* $x $y))) 0.0) (min $cx $cy))
          (sort-atom (unique-atom (union-atom $fids $bids)))))
      ($_none ()))))

;; A query is a statement, or for a symmetric link both its implications.
(= (pettachainer-goal $term)
   (case $term (
      ((Equivalence $a $b)
         (let* (($a2 (pettachainer-statement $a)) ($b2 (pettachainer-statement $b)))
            (overlap (Implication $a2 $b2) (Implication $b2 $a2))))
      ((Similarity $a $b)
         (let* (($a2 (pettachainer-name $a)) ($b2 (pettachainer-name $b)))
            (overlap (Inheritance $a2 $b2) (Inheritance $b2 $a2))))
      ($_other (pettachainer-statement $term)))))

;; An implication and its negative branch, (Implication A B) and
;; (Implication (Not A) B), are the two halves of one PeTTaChainer CTV: P(B|A)
;; and P(B|¬A). They become one fact named (ctv <id> <negative id>), so the
;; negative branch is stated rather than derived from the rates, and modus ponens
;; and inversion read both halves. A negative branch with no positive half stays
;; an implication from (Not A).
(= (pettachainer-sentence-fact $sentences $id $term $s $c)
   (case (implication-half $sentences $term) (
      ((positive $nid $ns $nc)
         (let (Implication $a $b) $term
            (: (ctv $id $nid) (Implication (pettachainer-statement $a) (pettachainer-statement $b))
               (CTV (STV $s $c) (STV $ns $nc)))))
      (negative (empty))
      ($_none (pettachainer-fact $id $term $s $c)))))

(= (implication-half $sentences $term)
   (case $term (
      ((Implication (Not $a) $b)
         (if (== () (collapse (let (Sentence ((Implication $pa $pb) $_tv) $_stamp) (superpose $sentences)
                                 (if (and (== $pa $a) (== $pb $b)) found (empty)))))
            none
            negative))
      ((Implication $a $b)
         (let $found (collapse (let (Sentence ((Implication (Not $na) $nb) (stv $ns $nc)) ($nid)) (superpose $sentences)
                                  (if (and (== $na $a) (== $nb $b)) (positive $nid $ns $nc) (empty))))
            (if (== $found ()) none (car-atom $found))))
      ($_other none))))

;; A sentence is one PeTTaChainer fact, except a symmetric link. lib_pln's
;; Equivalence and Similarity strength is the overlap |A∩B|/|A∪B|; each direction
;; becomes the implication lib_pln's equivalence-to-implication rule derives,
;; P(B|A) = (1 + P(B)/P(A))·s/(1 + s), under PeTTaChainer's own names for the two
;; directions of a BiImplication, which it does not invert again. Similarity is
;; between classes, Equivalence between statements.
(= (pettachainer-fact $id $term $s $c)
   (case $term (
      ((Equivalence $a $b)
         (bidirectional-facts $id (pettachainer-statement $a) (pettachainer-statement $b) (PLN.Prior $a) (PLN.Prior $b) $s $c))
      ((Similarity $a $b)
         (bidirectional-facts $id (Member $x (pettachainer-name $a)) (Member $x (pettachainer-name $b)) (PLN.Prior $a) (PLN.Prior $b) $s $c))
      ($_other (: $id (pettachainer-statement $term) (STV $s $c))))))

(= (bidirectional-facts $id $a $b (stv $pa $_ca) (stv $pb $_cb) $s $c)
   (let* (($forward (overlap-conditional $pa $pb $s))
          ($backward (overlap-conditional $pb $pa $s)))
      (superpose ((: (bi-forward $id) (Implication $a $b) (STV $forward $c))
                  (: (bi-backward $id) (Implication $b $a) (STV $backward $c))))))

(= (overlap-conditional $pa $pb $s)
   (if (> $pa 0.0) (min 1.0 (/ (* (+ 1.0 (/ $pb $pa)) $s) (+ 1.0 $s))) $s))

(= (translation-error $x)
   (if (is-expr $x)
      (case $x (
         ((Error $atom $message) (Error $atom $message))
         ($_other (let $part (superpose $x) (translation-error $part)))))
      (empty)))

;; The nodes whose lib_pln prior a term reads: a link's two classes (an instance's
;; prior is never read as a rate), an implication's two statements.
(= (prior-node $term)
   (case $term (
      ((Inheritance $a $b) (if (product? $a) (empty) (superpose ((class $a) (class $b)))))
      ((Member $instance $b) (if (product? $instance) (empty) (class $b)))
      ((Implication $a $b) (superpose ((statement $a) (statement $b))))
      ((Equivalence $a $b) (superpose ((statement $a) (statement $b))))
      ((Similarity $a $b) (superpose ((class $a) (class $b))))
      ($_other (empty)))))

(= (base-rate-pattern class $node) (Member $x (pettachainer-name $node)))
(= (base-rate-pattern statement $node) (pettachainer-statement $node))

;; lib_pln's terms as PeTTaChainer statements. `Inheritance` and `Member` are
;; PeTTaChainer's own (PeTTaChainer LANGUAGE_SPEC, "Member and Inheritance"), an `Evaluation` is
;; its predicate applied to its arguments, any other expression such as (Dog max)
;; is already a PeTTaChainer statement, and a symbol is a proposition. A node is a
;; symbol: (Concept x) and (Predicate x) are x, and the property set (IntSet p)
;; (or (ExtSet p)) is the class p of things that have it. A product in a link,
;; (Inheritance (Product a b) friend), is the relation applied: (friend a b). A
;; link from a variable, as in lib_pln's rules (Implication (Inheritance $1 Penguin)
;; ...), ranges over instances: (Member $1 Penguin). A symmetric link is a sentence of its own
;; (pettachainer-fact) or a query (pettachainer-goal), not a statement to nest.
(= (pettachainer-statement $term)
   (if (is-expr $term)
      (case $term (
         ((Inheritance $a $b)
            (if (product? $a) (relation $b $a)
               (if (is-var $a) (Member $a (pettachainer-name $b))
                  (Inheritance (pettachainer-name $a) (pettachainer-name $b)))))
         ((Member $a $b)
            (if (product? $a) (relation $b $a) (Member (pettachainer-name $a) (pettachainer-name $b))))
         ((Implication $a $b) (Implication (pettachainer-statement $a) (pettachainer-statement $b)))
         ((Not $a) (Not (pettachainer-statement $a)))
         ((Evaluation $predicate $list)
            (let $args (cdr-atom $list)
               (cons-atom (pettachainer-name $predicate) (collapse (let $arg (superpose $args) (pettachainer-name $arg))))))
         ($_other
            (if (is-member (car-atom $term) (Equivalence Similarity IntentionalSimilarity ExtensionalSimilarity))
               (Error $term "a symmetric link is only a sentence or a query under PeTTaChainer")
               (cons-atom (car-atom $term) (collapse (let $arg (superpose (cdr-atom $term)) (pettachainer-name $arg))))))))
      $term))

(= (pettachainer-name $node)
   (if (is-expr $node)
      (if (is-member (car-atom $node) (Concept Predicate IntSet ExtSet)) (car-atom (cdr-atom $node)) $node)
      $node))

(= (product? $node) (if (is-expr $node) (== (car-atom $node) Product) False))

(= (relation $relation $product)
   (cons-atom (pettachainer-name $relation)
      (collapse (let $arg (superpose (cdr-atom $product)) (pettachainer-name $arg)))))

(= (proof-id $proof $ids)
   (if (is-expr $proof)
      (proof-id (superpose $proof) $ids)
      (if (is-member $proof $ids) $proof (empty))))
