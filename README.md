# One PLN interface, two backends

`lib_pln_unified.metta` takes knowledge in lib_pln's format
(https://github.com/trueagi-io/PLN) and answers a query with lib_pln or with
PeTTaChainer. Its answers have lib_pln's shape whichever backend runs. This page
covers the interface and how lib_pln's input is translated, then compares the
truth-value formulas of the two systems, rule by rule.
`tests/pln_unified.metta` pins both backends' answers to one knowledge base per
rule; `examples/` runs lib_pln's own examples on both and shows where they differ
(see Examples).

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
| `(pln-query $kb $term)` | lib_pln's `(PLN.Query $kb $term)`, with lib_pln's configured step budget. |
| `(pln-query $kb $term $steps)` | lib_pln's `(PLN.Query $kb $term $steps)`: the knowledge base is both tasks and beliefs, with lib_pln's configured queue sizes. |
| `(pln-query $kb $term $steps $tq $bq)` | The same with explicit task and belief queue sizes. |
| `(pln-query $tasks $beliefs $term $steps $tq $bq)` | Tasks and beliefs given separately. |
| `(set-pettachainer-steps <n> \| from-query)` | PeTTaChainer's own step budget for later queries. The default, `from-query`, uses the query's `$steps`. |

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
number does not give the two backends equal effort. lib_pln's rule tests run on 1
to 10 steps, far too few for PeTTaChainer, so `set-pettachainer-steps` gives
PeTTaChainer a budget of its own (the examples use 1000).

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
| `(Implication X Y)` and `(Implication (Not X) Y)`, both stated | one fact, `(: (ctv <id> <negative id>) (Implication X' Y') (CTV (STV P(Y\|X) c) (STV P(Y\|¬X) c')))`: the stated negative branch replaces the one PeTTaChainer would derive from the priors, and modus ponens and inversion use it (`examples/differences/negative_branch.metta`). A negative branch alone stays an implication from `(Not X)`. |
| `(Inheritance $v B)` with a variable, as in lib_pln's rules | `(Member $v B)`: the variable ranges over instances of B |
| `(Inheritance (Product a b) R)` (or `Member`) | the relation applied: `(R a b)` |
| a symbol `P` | the proposition `P` |
| `(Evaluation p (List a b))` | `(p a b)` |
| any other expression, such as `(Dog max)` | itself (already a PeTTaChainer statement; lib_pln reads it as a plain term) |
| `(Concept x)`, `(Predicate x)` | `x` |
| `(IntSet p)`, `(ExtSet p)` as a class | `p`, the class of things with the property |
| `(Equivalence X Y)` sentence, overlap s | `(BiImplication X' Y')` as its two named directions: `(: (bi-forward id) (Implication X' Y') (STV P(Y\|X) c))` and `(: (bi-backward id) (Implication Y' X') (STV P(X\|Y) c))`, with P(Y\|X) = (1 + P(Y)/P(X))·s/(1 + s) from the two `PLN.Prior`s. PeTTaChainer does not invert either direction again. |
| `(Similarity A B)` sentence | the same between classes: `(Implication (Member $x A) (Member $x B))` and back |
| `(PLN.Prior A)` of a class in an `Inheritance` or `Member` | `(set-base-rate kb (Member $x A) (STV p c))` |
| `(PLN.Prior X)` of a statement in an `Implication` | `(set-base-rate kb X' (STV p c))` |
| `(Equivalence X Y)` or `(Similarity A B)` as the query | both directions are asked, `(Implication X' Y')` and back (`Inheritance` for Similarity). With answers x = P(Y\|X) and y = P(X\|Y), the answer is the overlap xy/(x + y − xy), which needs no prior since \|X∩Y\| = x·P(X) = y·P(Y). Its confidence is the lower of the two, because the directions usually share evidence (one is often the other's inversion); a native query that does better is rTreutlein/PeTTaChainer#197. The stamp is the union of both. |
| a symmetric link nested in a term; `IntentionalSimilarity`, `ExtensionalSimilarity` | an error |

`Predicate` is a PeTTa builtin, used to build Prolog goals, so PeTTa would evaluate
lib_pln's wrapper `(Predicate Dog)` instead of keeping it as data. The interface
removes the builtin on load, as lib_pln's own rule tests do
(`(translatePredicate (retractall (Predicate (fun Predicate))))`), so the wrapper
works on both backends.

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

### A third point of comparison: particles (proposed, not implemented)

PeTTaChainer's reading is exact for evidence as it enters: s successes in n trials
give a Beta posterior. A derived value is not a Beta, though. A product of Betas
is not one, and neither is the inversion ratio or deduction's formula. Each rule
still projects its result back onto a Beta by matching mean and variance, so the
shape is lost at every step and the loss compounds along a chain. The confidence
c then stands for two things at once: the spread of the result and an evidence
count.

The particle column describes what replacing that projection would give. Nothing
in this repository computes it.
- **Inputs:** a stated (s, c) is still a Beta, with n = c·k/(1−c). It is sampled
  as N particles.
- **Index-aligned worlds:** particle i of every premise belongs to one sampled
  world i. A rule applies its strength formula within each world, so particle i of
  a result is f(particle i of each input). A premise that two routes share then
  has the same value in both. The correlation follows automatically, and the
  conjunction of two members of one population comes out as E[θ²], not E[θ]².
  PeTTaChainer's existing particle store (`particle-map2-pairs`) instead pairs
  every particle with every other, which assumes the inputs are independent.
- **No confidence inside the chain:** the result is a distribution. It is
  summarized as (mean, c from the variance) only at the answer, together with a
  flag when it is far from a Beta (skewed, bimodal).
- **What particles do not settle:**
  - Revision still needs stamps, because a distribution does not record which
    evidence it rests on.
  - Probabilities near 0 need many particles, or sampling in log space.
  - Repeated revision concentrates the weight on a few particles.
  - Results vary with the sampling unless the random numbers are fixed.

In each rule below, a, p and r are the strengths of A, of the first link and of
the second link, s_X is the base rate of X, V is a variance,
and θᵢ is a quantity's value in world i.

### Revision of two independent views

- **lib_pln:** f = (w₁f₁ + w₂f₂)/(w₁+w₂), c = w2c(w₁+w₂), with w = c/(1−c).
- **PeTTaChainer** (`merge-stv-fields`): the same with counts n = c·k/(1−c). A
  view at c = 1 is a point and is not revised with finite evidence.
- **Particles:** multiply the two posteriors and divide out the prior once. View
  1's particles are reweighted by view 2's density (a kernel estimate) over the
  prior. This is valid only when the stamps are disjoint.
- **Compared:** lib_pln and PeTTaChainer give the same strength and the same
  confidence (k cancels). Particles give the same answer when both views are Betas.

### Modus ponens: A, A→B ⊢ B

- **lib_pln:** s = a·p + **0.02**·(1−a); c = a·p·c_A·c_AB.
- **PeTTaChainer** (`CTVModusPonensFormula`): s = a·p + (1−a)·q, where q = P(B|¬A)
  is stated in a CTV or derived from the base rates (next rule). The confidence
  comes from the propagated variance
  V = a²V_p + (1−a)²V_q + (p−q)²V_a + V_a(V_p+V_q).
- **Particles:** bᵢ = aᵢpᵢ + (1−aᵢ)qᵢ in each world.
- **Compared:**
  - lib_pln and PeTTaChainer give the same strength when a = 1. Otherwise they
    differ by (1−a)(q − 0.02).
  - Their confidences differ, because lib_pln multiplies the strengths into c.
  - Particles give PeTTaChainer's mean when a, p and q are independent. When they
    share a premise, the mean gains the covariance terms.

### The negative branch q = P(B|¬A) of a rule stated with one strength

- **lib_pln:** fixed at 0.02.
- **PeTTaChainer** (`ImplicationLikelihoodsFormula`):
  - q = (P(B) − P(A)·p)/(1 − P(A)), at confidence ¼·min(c_A, c_B, c_AB), shrunk
    toward 0.5 by `bayes-shrink`.
  - With no rates, q is 0.5 at confidence 0.
- **Particles:** qᵢ = (P(B)ᵢ − P(A)ᵢ·pᵢ)/(1 − P(A)ᵢ) in each world. A world where
  qᵢ falls outside [0, 1] has inconsistent priors and is dropped. That conditions
  on consistency, so the inputs need no `ConsistentTriple` reconciliation and no
  confidence-0 refusal.

### Deduction: A→B, B→C ⊢ A→C

- **lib_pln** (`Truth_Deduction`):
  - s = p·r + (1−p)(s_C − s_B·r)/(1−s_B); c = p·r·c_AB·c_BC.
  - With inconsistent priors (outside the Fréchet bounds), the result is (stv 1 0).
- **PeTTaChainer:** no separate rule. The query `(Implication A C)` assumes A and
  chains modus ponens, with P(C|¬B) from the rates as above. That gives the same
  strength formula. Inconsistent rates are reconciled first (`ConsistentTriple`,
  which drains the least-supported evidence), not refused.
- **Particles:** the same formula in each world, with inconsistent worlds dropped.
- **Compared:**
  - lib_pln and PeTTaChainer give the same strength (0.875 vs 0.8747; the gap is
    the shrink).
  - Their confidences differ.
  - The particle mean differs from PeTTaChainer's by Jensen's inequality: the
    formula is nonlinear in s_B, so E[f] ≠ f(E[·]).

### Inversion: A→B ⊢ B→A

- **lib_pln** (`Truth_inversion`): s unchanged (= P(B|A)); c = c_B·c_AB·0.6.
- **PeTTaChainer** (`CTVInversionFormula`): Bayes' rule.
  - P(A|B) = p·s_A/s_B, and P(A|¬B) = (1−p)·s_A/(1−s_B).
  - The confidence comes from the delta method, which linearizes the ratio:
    V ≈ (s_A/s_B)²V_p + (p/s_B)²V_A + (p·s_A/s_B²)²V_B.
- **Particles:** pᵢ·aᵢ/bᵢ in each world. This needs no linearization and no
  independence between the inputs.
- **Compared:**
  - The strengths **differ**, because lib_pln does not apply Bayes.
  - The confidences differ.
  - The particle mean is above PeTTaChainer's ratio of means, because
    E[1/s_B] > 1/E[s_B]. The gap grows as s_B gets smaller and less certain.

### Abduction: A→C, B→C ⊢ A→B

- **lib_pln** (`Truth_Abduction`): s = p·r·s_B/s_C + s_B(1−p)(1−r)/(1−s_C);
  c = w2c(p·c_AC·c_BC).
- **PeTTaChainer:** no separate rule. It inverts B→C, then applies deduction.
- **Particles:** the same composition, in each world.
- **Compared:** lib_pln and PeTTaChainer give the same strength (0.6 vs 0.599997),
  and their confidences differ. The particle mean differs from PeTTaChainer's by
  Jensen's inequality, as for inversion.

### Induction: C→A, C→B ⊢ A→B

- **lib_pln** (`Truth_Induction`):
  s = p·r·s_C/s_A + (1 − p·s_C/s_A)(s_B − s_C·r)/(1−s_C); c = w2c(r·c_CB·c_CA).
- **PeTTaChainer:** no separate rule. It inverts C→A, then applies deduction.
- **Particles:** the same composition, in each world.
- **Compared:** lib_pln and PeTTaChainer give the same strength (0.64667 vs
  0.64668), and their confidences differ. The particle mean differs from
  PeTTaChainer's by Jensen's inequality.

### Negation

- **lib_pln:** (1−s, c).
- **PeTTaChainer** (`NotFormula`): (1−s, c). A stored `(Not X)` is X at 1−s.
- **Particles:** 1−θᵢ.
- **Compared:** all three give the same answer.

### Member deduction: (Member x A), A→B ⊢ (Member x B)

- **lib_pln:** `Truth_Deduction` with the instance's prior `(STV x)`. Without one,
  there is no answer.
- **PeTTaChainer:** `(Member x B)` is `(B x)`, so it is modus ponens through the
  rule A→B.
- **Particles:** modus ponens, as above.

### And / Or

- **lib_pln:** none.
- **PeTTaChainer** (`AndFormula`, `OrFormula`): s₁s₂ and s₁+s₂−s₁s₂, with the
  variance of a product. When the conjuncts share a population rate,
  PeTTaChainer integrates the Beta moments, for example E[θⁿ] (issue #168).
- **Particles:** θ₁ᵢθ₂ᵢ, and θ₁ᵢ+θ₂ᵢ−θ₁ᵢθ₂ᵢ.
- **Compared:**
  - With independent conjuncts, particles give s₁s₂ exactly, the same mean as
    PeTTaChainer. Only the shape differs.
  - When the conjuncts share a parameter, the mean is s² + V, and particles get
    that without a special case.

### Equivalence → implication: (X⇔Y), X ⊢ Y

- **lib_pln** (`Truth_equivalenceToImplication`):
  - s' = (1 + s_Y/s_X)·s/(1 + s), with s' = s when s·c > 0.99. The confidence is
    unchanged. Modus ponens follows.
  - Both directions use s_Y/s_X, so Y→X gets X→Y's strength.
- **PeTTaChainer:** the translation applies the same formula in each direction,
  with s_X/s_Y backwards, then modus ponens.
- **Particles:** the same formula in each world.
- **Compared:**
  - lib_pln and PeTTaChainer give the same strength forwards. Backwards they
    **differ**, because lib_pln's ratio is the wrong way round.
  - Their confidences differ.
  - The particle mean differs from PeTTaChainer's by Jensen's inequality, through
    the ratio.

### Similarity

- **lib_pln:** transitive similarity, and symmetric modus ponens from a whole term
  to its similar term.
- **PeTTaChainer:** Member implications in both directions, as for equivalence:
  `(Member x B)` follows from `(Member x A)`.
- **Particles:** as PeTTaChainer.

### Evaluation implication

- **lib_pln:** yes.
- **PeTTaChainer:** none.

### Which derivation answers, and shared evidence

Two other differences change which answer is returned:

* **Which derivation answers.** lib_pln returns the single most confident
  derivation of the term, whatever rule produced it. In the deduction example its
  answer (0.85, 0.179) is not the deduction (0.875, 0.101). It is induction over the
  inverted link B→A, whose confidence w2c(0.5·0.9·0.486) = 0.179 is higher.
  PeTTaChainer merges every derivation of the statement into one answer: it
  revises independent ones and conditions on shared evidence
  (PeTTaChainer's `docs/metta/overlap_conditioning.md`). Particles would merge the
  same way.
* **Shared evidence.** lib_pln combines two premises only when their stamps are
  disjoint, so revision never counts a sentence twice, but two routes through one
  sentence are never combined. PeTTaChainer tracks evidence sets per proof and
  combines overlapping routes by containment or conditioning. With index-aligned
  particles, routes that share a premise are already correlated within each
  world, but revision would still need the stamps.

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

## Examples

`./test.sh` runs every example on both backends and checks the pinned answers.
Each table gives (strength, confidence). PeTTaChainer runs with 1000 steps.

### lib_pln's own (`examples/libpln/`)

trueagi-io/PLN's examples and rule tests at ab458c9. The knowledge bases are as
upstream, with `STV` written `PLN.Prior`. `Direct.metta` is not ported: it
compiles implications into MeTTa functions with `=>` and does not use `PLN.Query`.

| example | query | lib_pln | PeTTaChainer |
|---|---|---|---|
| DeductionRevision | A→D over two paths | 0.500, 0.304 | 0.500, 0.507 |
| FlyingRaven | Sam flies | 0.970, 0.693 | 0.956, 0.059 |
| | Pingu flies | 0.010, 0.802 | 0.302, 0.030 |
| RavenInduction | ravens are black | 0.727, 0.393 ¹ | 0.434, 0.524 |
| Robot | objects to bring | frisbee, orange | frisbee, orange |
| Smokes | Edward cancerous | 0.600, 0.486 | 0.600, 0.900 |
| Toothbrush | X removed (7 steps) | 0.901, 0.478 | 0.972, 0.272 |
| abductionMiddleTerm | Car1→Car2 | 0.500, 0.430 | 0.500, 0.986 |
| equivalenceToImplication | Anna→Frank | 0.990, 0.870 | 0.990, 0.870 |
| evaluationImplicationRuleA | IsFat(Tom) | 1.000, 0.729 | no answer ² |
| evaluationWithNegationAndInheritanceInversion | IsFat(D) | 0.800, 0.389 | no answer ² |
| inductionMiddleTerm | A→B | 0.430, 0.327 | 0.430, 0.402 |
| inversion | A→B (equal priors) | 0.870, 0.486 | 0.870, 0.810 |
| memberDeductionA | Tom ∈ SpeciesCats | 0.750, 0.375 | 0.750, 0.500 |
| RuleTester | Penguin→Car | 0.010, 0.900 | 0.010, 0.900 |
| | Raven→Sam | 0.990, 0.540 | 0.990, 0.900 |
| | Thunder→Donner | 0.995, 0.900 | 0.995, 0.900 |
| transitiveSimilarity | A~C | 1.000, 0.445 | 1.000, 0.471 |

¹ Upstream expects (0.38, 0.654); the upstream file imports `lib_patrick` and does
not load as it is, so its expectation is older than the library.
² Evaluation implication, a rule between predicates applied through an
inheritance, has no PeTTaChainer rule.

In FlyingRaven every prior is 0.16, so P(Penguin) = P(Bird): "penguins are birds"
at 0.99 then makes nearly every bird a penguin, which contradicts "birds fly" at
0.99. lib_pln answers each query from its single most confident derivation and
never meets the contradiction. PeTTaChainer merges every route, and the conflict
shows as confidences near 0. `examples/differences/exceptions.metta` repeats it
with realistic priors.

### Where the two differ (`examples/differences/`)

Each file states the knowledge, the correct answer where there is one, and why
the backends differ.

| file | query | correct | lib_pln | PeTTaChainer |
|---|---|---|---|---|
| `negative_branch` | P(Q), with P(Q\|P) = 0.8 and P(Q\|¬P) = 0.3 stated | 0.55 | 0.410, 0.324 (assumes 0.02) | 0.550, 0.935 |
| | P(P\|Q) | 0.533 | 0.800, 0.486 | 0.533, 0.831 |
| `base_rate` | P(Cancer\|Positive), 1% base rate, 90% sensitivity | 0.09 | 0.900, 0.486 | 0.090, 0.457 |
| `uncertain_premise` | Wet from Rain 0.4 and Rain→Wet 0.9 | 0.557 (with P(Wet\|¬Rain) from the priors) | 0.372, 0.292 | 0.557, 0.466 |
| `chain_confidence` | A1→A3 over two links of 0.9 | — | 0.820, 0.656 | 0.820, 0.893 |
| | A1→A6 over five | — | 0.664, 0.177 | 0.664, 0.791 |
| `equivalence_backward` | Wet→Rain from Rain⇔Wet 0.4 | 0.429 | 0.857, 0.900 (trueagi-io/PLN#67) | 0.429, 0.900 |
| `exceptions` | Sam flies (realistic priors) | high | −0.044, 0.772 | 0.945, 0.119 |
| | Pingu flies | near 0 | 0.010, 0.802 | 0.299, 0.028 |
| `answer_selection` | A→C by deduction | 0.875 | 0.850, 0.179 (induction) | 0.875, 0.934 |

- **Where PeTTaChainer is right and lib_pln is not:** the stated negative branch,
  the base rate, the uncertain premise and the backward equivalence. lib_pln
  either fixes P(B|¬A) at 0.02 or keeps a conditional's strength when inverting.
- **Where neither is right:**
  - **The exception.** lib_pln's Sam answer leaves [0, 1].
  - **Pingu.** PeTTaChainer revises the general route with the specific one
    instead of letting the more specific class decide, and only its low
    confidence signals the conflict.
- **Confidence:** the confidences differ throughout. Neither system's confidence
  is calibrated yet.

## Limits

- **Each call compiles its own knowledge base.** Repeated queries of one knowledge
  base pay the compilation every time, and the knowledge bases stay in the
  process.
- **Tasks:** PeTTaChainer reads lib_pln's tasks only as further knowledge, and it
  ignores the queue sizes.
- **Not covered:** transitive similarity and evaluation implication have no
  PeTTaChainer rule, and neither backend lets a more specific class override a
  default (`examples/differences/exceptions.metta`). PeTTaChainer's CTVs,
  `And`/`Or`, variables, distributions and existentials have no lib_pln input form.
- **Strict determinism:** lib_pln is outside PeTTa's strict-determinism scope;
  run without `PETTA_STRICT_DET=1`.
