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

[`docs/truth_value_formulas.md`](docs/truth_value_formulas.md) compares the
formulas rule by rule: lib_pln, PeTTaChainer, and a proposed particle approach.
The main differences:
- lib_pln fixes P(B|¬A) at 0.02 and does not apply Bayes in inversion.
- lib_pln's equivalence ratio is the wrong way round backwards
  (trueagi-io/PLN#67).
- lib_pln answers with its single most confident derivation, while PeTTaChainer
  merges all of them.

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
