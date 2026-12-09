# One PLN interface, two backends

`lib_pln_unified.metta` takes knowledge in lib_pln's format
(https://github.com/trueagi-io/PLN) and answers a query with lib_pln or with
PeTTaChainer. Its answers have lib_pln's shape whichever backend runs. This page
covers the interface and how lib_pln's input is translated, then compares the
truth-value formulas of the two systems, rule by rule.
`tests/pln_unified.metta` pins both backends' answers to one knowledge base per
rule.

## Setup

PeTTa (https://github.com/trueagi-io/PeTTa) is the host runtime. PeTTaChainer
needs PeTTa's compact-datatypes branch until that is merged upstream; a PeTTa
installed by PeTTaChainer's `uv sync --frozen` works. `lib_pln_unified.metta`
fetches PeTTaChainer with `git-import!` at a pinned commit into `./repos` (relative
to the working directory) on first load. lib_pln is vendored in `third_party/PLN`.

```bash
./test.sh                     # PETTA=<path to petta> if petta is not on PATH
```

To move to a newer PeTTaChainer, change the commit in `lib_pln_unified.metta`
and rerun the tests.

## Use

```metta
!(import! &self <repo>/lib_pln_unified)

(= (PLN.Prior A) (stv 0.5 0.9))          ; lib_pln's (STV A), renamed
(= (PLN.Prior B) (stv 0.6 0.9))
(= (PLN.Prior C) (stv 0.7 0.9))
(= (kb) ((Sentence ((Inheritance A B) (stv 0.25 0.9)) (ab))
         (Sentence ((Inheritance B C) (stv 0.5 0.9)) (bc))))

!(pln-query (kb) (Inheritance A C) 200 50 500)   ; ((stv 0.85 0.179) (ab bc))
!(set-pln-backend pettachainer)
!(pln-query (kb) (Inheritance A C) 200 50 500)   ; ((stv 0.875 0.934) (ab bc))
```

| form | meaning |
|---|---|
| `(set-pln-backend lib_pln \| pettachainer)` | Selects the backend for later queries, process-wide. The default is `lib_pln`. Any other value returns `(Error <value> ..)`. |
| `(pln-query $kb $term $steps)` | lib_pln's `(PLN.Query $kb $term $steps)`: the knowledge base is both tasks and beliefs, with lib_pln's configured queue sizes. |
| `(pln-query $kb $term $steps $tq $bq)` | The same with explicit task and belief queue sizes. |
| `(pln-query $tasks $beliefs $term $steps $tq $bq)` | Tasks and beliefs given separately. |

The answer is `((stv s c) (<id> ...))`, the most confident answer and the ids of
the sentences it rests on, or `()` when there is none. lib_pln picks it with
`BestConfidenceCandidate` over all derivations of the term. PeTTaChainer gives one
merged answer per statement, and the stamp is the set of sentence ids its proof
uses.

**Priors** are written `(= (PLN.Prior <node>) (stv p c))`. lib_pln's prior function
is `STV`, which PeTTa cannot load next to PeTTaChainer's two-argument `STV`; the
vendored copy renames it (`third_party/PLN/PROVENANCE.md`).

**The budget** `$steps` is each backend's own: lib_pln counts task selections,
PeTTaChainer counts backward expansions. They are not comparable, and the same
number does not give the two backends equal effort.

## How lib_pln's input reaches PeTTaChainer

Every `pln-query` call under `pettachainer` builds a fresh PeTTaChainer
knowledge base. All sentences and the query are translated before anything runs.
If a symmetric link is nested in another term, the call returns
`(Error <term> "a symmetric link is only a sentence or a query under PeTTaChainer")`
and compiles nothing.

| lib_pln | PeTTaChainer |
|---|---|
| `(Sentence (<term> (stv s c)) (<id>))` | `(: <id> <term'> (STV s c))`. A stamp of several ids is an error: a PeTTaChainer fact has one proof name. |
| `(Inheritance A B)` | `(Inheritance A B)`, PeTTaChainer's class link, the rule `(Implication (A $x) (B $x))` |
| `(Member a B)` | `(Member a B)`, read as `(B a)` |
| `(Implication X Y)`, `(Not X)` | the same, over translated statements |
| a symbol `P` | the proposition `P` |
| `(Evaluation p (List a b))` | `(p a b)` |
| any other expression, such as `(Dog max)` | itself (already a PeTTaChainer statement; lib_pln reads it as a plain term) |
| `(Concept x)` | `x` |
| `(Equivalence X Y)` sentence, overlap s | `(BiImplication X' Y')` as its two named directions: `(: (bi-forward id) (Implication X' Y') (STV P(Y\|X) c))` and `(: (bi-backward id) (Implication Y' X') (STV P(X\|Y) c))`, with P(Y\|X) = (1 + P(Y)/P(X))·s/(1 + s) from the two `PLN.Prior`s. PeTTaChainer does not invert either direction again. |
| `(Similarity A B)` sentence | the same between classes: `(Implication (Member $x A) (Member $x B))` and back |
| `(PLN.Prior A)` of a class in an `Inheritance` or `Member` | `(set-base-rate kb (Member $x A) (STV p c))` |
| `(PLN.Prior X)` of a statement in an `Implication` | `(set-base-rate kb X' (STV p c))` |
| `(Equivalence X Y)` or `(Similarity A B)` as the query | both directions are asked, `(Implication X' Y')` and back (`Inheritance` for Similarity). With answers x = P(Y\|X) and y = P(X\|Y), the answer is the overlap xy/(x + y − xy), which needs no prior since \|X∩Y\| = x·P(X) = y·P(Y). Its confidence is the lower of the two, because the directions usually share evidence (one is often the other's inversion); a native query that does better is rTreutlein/PeTTaChainer#197. The stamp is the union of both. |
| a symmetric link nested in a term; `IntentionalSimilarity`, `ExtensionalSimilarity` | an error |

Predicates are written bare: `(Evaluation Dog (List max))` or `(Dog max)`. Only
lib_pln's wrapper `(Predicate Dog)` cannot be used on PeTTa, whichever backend
runs. `Predicate` is a PeTTa builtin (`'Predicate'([F|Args], Term) :- Term =..
[F|Args]` in PeTTa's `metta.pl`, used to build Prolog goals), so PeTTa evaluates
`(Predicate Dog)` instead of keeping it as data, and a knowledge base containing
it comes out empty, in lib_pln alone too.

A node without a `PLN.Prior` gets no base rate. lib_pln's rules that read the
prior then derive nothing. PeTTaChainer instead reads the rate from instances in
the knowledge base, and with none takes the centre 0.5 at confidence 0.

## The truth-value formulas

Both systems write a truth value as (strength, confidence). They read confidence
differently.
- **lib_pln** uses c directly. Only revision, abduction and induction convert it to
  an evidence weight, w = c/(1−c), which is k = 1.
- **PeTTaChainer** reads every confidence as an evidence count n = c·k/(1−c), with
  k = 800 (`evidence-confidence-k`). It treats a strength as the mean of a Beta
  distribution with that count, propagates the variance through each formula, and
  converts the result back with c = n/(n+k), where n = s(1−s)/V − 1.

| rule | lib_pln (`third_party/PLN/lib_pln.metta`) | PeTTaChainer (its `third_party/pln_formulas/metta/truth_values.metta`) | strength | confidence |
|---|---|---|---|---|
| **revision** of two independent views | f = (w₁f₁ + w₂f₂)/(w₁+w₂), c = w2c(w₁+w₂), w = c/(1−c) | `merge-stv-fields`: the same with counts n = c·k/(1−c). A view at c = 1 is a point and is not revised with finite evidence. | same | same (k cancels) |
| **modus ponens** A, A→B ⊢ B | s = a·p + **0.02**·(1−a); c = a·p·c_A·c_AB | `CTVModusPonensFormula`: s = a·p + (1−a)·q, where q = P(B\|¬A) is stated in a CTV or derived from the base rates (next row); c from the propagated variance V = a²V_p + (1−a)²V_q + (p−q)²V_a + V_a(V_p+V_q) | same when a = 1; otherwise differs by (1−a)(q − 0.02) | differs: lib_pln multiplies the strengths into c |
| **the negative branch** q = P(B\|¬A) of a rule stated with one strength | fixed at 0.02 | `ImplicationLikelihoodsFormula`: q = (P(B) − P(A)·p)/(1 − P(A)), at confidence ¼·min(c_A, c_B, c_AB), shrunk toward 0.5 by `bayes-shrink`. With no rates, 0.5 at confidence 0. | — | — |
| **deduction** A→B, B→C ⊢ A→C | `Truth_Deduction`: s = p·r + (1−p)(s_C − s_B·r)/(1−s_B); c = p·r·c_AB·c_BC. With inconsistent priors (outside the Fréchet bounds), (stv 1 0). | No separate rule. The query `(Implication A C)` assumes A and chains modus ponens, with P(C\|¬B) from the rates as above, which gives the same strength formula. Inconsistent rates are reconciled first (`ConsistentTriple`, which drains the least-supported evidence), not refused. | same (0.875 vs 0.8747; the gap is the shrink) | differs |
| **inversion** A→B ⊢ B→A | `Truth_inversion`: s unchanged (= P(B\|A)); c = c_B·c_AB·0.6 | `CTVInversionFormula`, Bayes: P(A\|B) = p·s_A/s_B and P(A\|¬B) = (1−p)·s_A/(1−s_B), confidence by the delta method | **differs**: lib_pln does not apply Bayes | differs |
| **abduction** A→C, B→C ⊢ A→B | `Truth_Abduction`: s = p·r·s_B/s_C + s_B(1−p)(1−r)/(1−s_C); c = w2c(p·c_AC·c_BC) | No separate rule: inversion of B→C, then deduction | same (0.6 vs 0.599997) | differs |
| **induction** C→A, C→B ⊢ A→B | `Truth_Induction`: s = p·r·s_C/s_A + (1 − p·s_C/s_A)(s_B − s_C·r)/(1−s_C); c = w2c(r·c_CB·c_CA) | No separate rule: inversion of C→A, then deduction | same (0.64667 vs 0.64668) | differs |
| **negation** | (1−s, c) | `NotFormula`: (1−s, c). A stored `(Not X)` is X at 1−s. | same | same |
| **member deduction** (Member x A), A→B ⊢ (Member x B) | `Truth_Deduction` with the instance's prior `(STV x)`: without one, no answer | `(Member x B)` is `(B x)`: modus ponens through the rule A→B | — | — |
| **and / or** | none | `AndFormula` s₁s₂, `OrFormula` s₁+s₂−s₁s₂, with product variance | — | — |
| **equivalence→implication** (X⇔Y), X ⊢ Y | `Truth_equivalenceToImplication`: s' = (1 + s_Y/s_X)·s/(1 + s) (s'= s when s·c > 0.99), c unchanged; then modus ponens. Both directions use s_Y/s_X, so Y→X gets X→Y's strength. | the translation applies the same formula per direction (s_X/s_Y backwards), then modus ponens | same forwards; **differs backwards** (lib_pln's ratio is the wrong way round) | differs |
| **similarity** | transitive similarity, and symmetric MP from a whole term to its similar term | Member implications both ways, as for equivalence: `(Member x B)` follows from `(Member x A)` | — | — |
| **evaluation implication** | yes | none | — | — |

Two other differences change which answer is returned:

* **Which derivation answers.** lib_pln returns the single most confident
  derivation of the term, whatever rule produced it. In the deduction example its
  answer (0.85, 0.179) is not the deduction (0.875, 0.101). It is induction over the
  inverted link B→A, whose confidence w2c(0.5·0.9·0.486) = 0.179 is higher.
  PeTTaChainer merges every derivation of the statement into one answer: it
  revises independent ones and conditions on shared evidence
  (PeTTaChainer's `docs/metta/overlap_conditioning.md`).
* **Shared evidence.** lib_pln combines two premises only when their stamps are
  disjoint, so revision never counts a sentence twice, but two routes through one
  sentence are never combined. PeTTaChainer tracks evidence sets per proof and
  combines overlapping routes by containment or conditioning.

## Measured (`tests/pln_unified.metta`)

Priors A 0.5, B 0.6, C 0.7, P 0.3, Q 0.5, all at confidence 0.9; every sentence at
confidence 0.9 unless stated.

| case | knowledge | query | lib_pln | PeTTaChainer |
|---|---|---|---|---|
| deduction | A→B 0.25, B→C 0.5 | A→C | 0.850, 0.179 (via induction) | 0.875, 0.934 |
| inversion | same | B→A | 0.250, 0.486 | 0.208, 0.880 |
| modus ponens | P 1.0, P→Q 0.8 | Q | 0.800, 0.648 | 0.800, 0.900 |
| implication inversion | same | Q→P | 0.800, 0.486 | 0.480, 0.731 |
| modus ponens from a negation | ¬P 0.9, P→Q 0.8 | Q | 0.098, 0.065 | 0.414, 0.271 |
| revision | A→B 0.2 and 0.6, each c 0.5 | A→B | 0.400, 0.667 | 0.400, 0.667 |
| member deduction | (Member x A) 1.0, A→B 0.8 | (Member x B) | no answer (no prior for x) | 0.800, 0.900 |
| abduction | A→C 0.8, B→C 0.7 | A→B | 0.600, 0.393 | 0.600, 0.835 |
| induction | C→A 0.6, C→B 0.7 | A→B | 0.647, 0.362 | 0.647, 0.805 |
| evaluation | f(x) 1.0, f(x)→g(x) 0.7 | g(x) | 0.700, 0.567 | 0.700, 0.900 |
| equivalence | Rain⇔Wet 0.4 (priors 0.2, 0.4), Wet 1.0 | Rain | 0.857, 0.694 | 0.429, 0.900 |
| similarity | Dog~Animal 0.5 (priors 0.3, 0.5), (Member max Animal) 1.0 | (Member max Dog) | no answer | 0.533, 0.900 |
| equivalence queried | Rain⇔Wet 0.4, Wet 1.0 | Rain⇔Wet | 0.400, 0.900 (the sentence) | 0.400, 0.900 |
| equivalence from one implication | Rain→Wet 0.857 | Rain⇔Wet | no answer | 0.400, 0.679 |
| statement | (Dog max) 1.0, (Dog max)→(Animal max) 0.9 | (Animal max) | 0.900, 0.729 | 0.900, 0.900 |
| no connection | A→B, B→C | A→D | no answer | no answer |

- **Strengths agree** wherever both systems use the same probability rule: revision, deduction, abduction, induction, and modus ponens from a certain premise.
- **Strengths differ in four places:**
  - **inversion:** lib_pln keeps the strength, where PeTTaChainer applies Bayes;
  - **modus ponens from an uncertain premise:** lib_pln assumes P(Q|¬P) = 0.02, where PeTTaChainer derives 0.37 from the priors;
  - **equivalence read backwards:** lib_pln reuses the forward prior ratio, so P(Rain|Wet) comes out 0.857 instead of 0.429;
  - **lib_pln's answer selection:** it returns its most confident derivation, which may come from another rule.
- **Confidences differ everywhere except revision.**
  - lib_pln's fall with every product of strengths.
  - PeTTaChainer's come from the propagated variance. Along chains they can rise above every premise's confidence (rTreutlein/PeTTaChainer#192).

## Limits

- **Each call compiles its own knowledge base.** Repeated queries of one knowledge
  base pay the compilation every time, and the knowledge bases stay in the
  process.
- **Tasks:** PeTTaChainer reads lib_pln's tasks only as further knowledge, and it
  ignores the queue sizes.
- **Not covered:** transitive similarity and evaluation implication have no
  PeTTaChainer rule. PeTTaChainer's CTVs,
  `And`/`Or`, variables, distributions and existentials have no lib_pln input form.
- **Strict determinism:** lib_pln is outside PeTTa's strict-determinism scope;
  run without `PETTA_STRICT_DET=1`.
