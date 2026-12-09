# The truth-value formulas

This compares how lib_pln (`third_party/PLN/lib_pln.metta`) and PeTTaChainer (its
`third_party/pln_formulas/metta/truth_values.metta`) compute each rule. A third
column describes a particle approach. **That approach is a proposal: nothing here
computes it.**

## How each system reads (strength, confidence)

- **lib_pln** uses c directly. Only revision, abduction and induction convert it to
  an evidence weight, w = c/(1−c), which is k = 1.
- **PeTTaChainer** reads every confidence as an evidence count n = c·k/(1−c), with
  k = 800 (`evidence-confidence-k`). It treats a strength as the mean of a Beta
  distribution with that count, propagates the variance through each formula, and
  converts the result back with c = n/(n+k), where n = s(1−s)/V − 1.
- **Particles (proposed).** A stated (s, c) is still a Beta, which is exact for
  evidence as it enters. Derived values are not forced back into one:
  - **Index-aligned worlds:** each input is sampled N times, and particle i of
    every premise belongs to one sampled world i. A rule applies its strength
    formula within each world.
  - **Shared premises:** a premise shared by two routes has the same value in
    both, so the correlation follows automatically.
  - **No confidence inside the chain:** the result is a distribution, summarized
    as (mean, c from the variance) only at the answer.

  Why: a product of Betas is not a Beta, and neither is the inversion ratio or
  deduction's formula. PeTTaChainer matches each result's mean and variance to a
  Beta, so the shape is lost at every step. Its confidence then stands for both
  the spread and an evidence count.

In the tables:
- a, p and r are the strengths of A, of the first link and of the second link.
- s_X is the base rate of X.
- θᵢ is a quantity's value in world i.

## Strength

| rule | lib_pln | PeTTaChainer | particles (proposed) |
|---|---|---|---|
| revision | w-weighted mean, w = c/(1−c) | the same, with n = k·c/(1−c) | reweight by the other view's density over the prior |
| modus ponens A, A→B ⊢ B | a·p + **0.02**·(1−a) | a·p + (1−a)·q | aᵢpᵢ + (1−aᵢ)qᵢ |
| negative branch q = P(B\|¬A) | 0.02 | (s_B − s_A·p)/(1−s_A), shrunk ¹ | the same per world; inconsistent worlds dropped ² |
| deduction A→B, B→C ⊢ A→C | p·r + (1−p)(s_C − s_B·r)/(1−s_B) | assume A, then modus ponens ³ | the same per world |
| inversion A→B ⊢ B→A | p (no Bayes) | p·s_A/s_B | pᵢaᵢ/bᵢ |
| abduction A→C, B→C ⊢ A→B | closed form ⁴ | inversion, then deduction | the same per world |
| induction C→A, C→B ⊢ A→B | closed form ⁴ | inversion, then deduction | the same per world |
| negation | 1−s | 1−s | 1−θᵢ |
| member deduction | deduction with the instance's prior ⁵ | `(B x)` by modus ponens | modus ponens |
| and / or | — | s₁s₂, s₁+s₂−s₁s₂ ⁶ | θ₁ᵢθ₂ᵢ, θ₁ᵢ+θ₂ᵢ−θ₁ᵢθ₂ᵢ |
| equivalence → implication | (1+s_Y/s_X)·s/(1+s) both ways ⁷ | the same, ratio flipped backwards | the same per world |
| similarity | transitive; symmetric MP | Member implications both ways | as PeTTaChainer |
| evaluation implication | yes | — | — |

## Confidence

| rule | lib_pln | PeTTaChainer |
|---|---|---|
| revision | w2c(w₁+w₂) | the same (k cancels) |
| modus ponens | a·p·c_A·c_AB | propagated variance ⁸ |
| negative branch | — | ¼·min(c_A, c_B, c_AB) |
| deduction | p·r·c_AB·c_BC | propagated variance |
| inversion | c_B·c_AB·0.6 | delta method ⁹ |
| abduction | w2c(p·c_AC·c_BC) | propagated variance |
| induction | w2c(r·c_CB·c_CA) | propagated variance |
| negation | c | c |
| equivalence → implication | unchanged | propagated variance |

Particles have no per-rule confidence. Their answer is the spread of the
result's per-world values.

## Agreement

| rule | lib_pln vs PeTTaChainer: strength | lib_pln vs PeTTaChainer: confidence | particle mean vs PeTTaChainer |
|---|---|---|---|
| revision | same | same | same for Beta views |
| modus ponens | same when a = 1 | differs | same if inputs independent ¹⁰ |
| deduction | same (0.875 vs 0.8747) | differs | Jensen gap ¹¹ |
| inversion | **differs** | differs | Jensen gap ¹¹ |
| abduction | same (0.6 vs 0.599997) | differs | Jensen gap |
| induction | same (0.64667 vs 0.64668) | differs | Jensen gap |
| negation | same | same | same |
| and | — | — | same if independent; s² + V if shared ⁶ |
| equivalence → implication | same forwards, **differs backwards** ⁷ | differs | Jensen gap |

## Notes

1. **PeTTaChainer's negative branch.** `ImplicationLikelihoodsFormula` shrinks q
   toward 0.5 with `bayes-shrink`. With no rates, q is 0.5 at confidence 0.
2. **Particles and inconsistent priors.** A world where qᵢ falls outside [0, 1]
   has inconsistent priors. Dropping it conditions on consistency, which replaces
   both PeTTaChainer's `ConsistentTriple` reconciliation and lib_pln's refusal.
3. **Deduction.**
   - PeTTaChainer has no separate rule. The query `(Implication A C)` assumes A and
     chains modus ponens, with P(C|¬B) from the rates. That reproduces the
     deduction formula. The 0.875 vs 0.8747 gap is the shrink.
   - With inconsistent priors (outside the Fréchet bounds), lib_pln returns
     (stv 1 0). PeTTaChainer instead reconciles them first (`ConsistentTriple`,
     which drains the least-supported evidence).
4. **lib_pln's closed forms.**
   - Abduction: s = p·r·s_B/s_C + s_B(1−p)(1−r)/(1−s_C).
   - Induction: s = p·r·s_C/s_A + (1 − p·s_C/s_A)(s_B − s_C·r)/(1−s_C).
5. **lib_pln's member deduction** is `Truth_Deduction` with the instance's prior
   `(STV x)`. Without that prior there is no answer.
6. **Conjunction.**
   - With independent conjuncts, s₁s₂ is the exact mean, whatever the
     confidences; only the shape of the distribution depends on them.
   - When the conjuncts share a population rate θ, the mean is E[θ²] = s² + V.
     PeTTaChainer handles this case by integrating Beta moments (issue #168).
     Particles get it without a special case.
   - PeTTaChainer's existing particle store (`particle-map2-pairs`) would not get
     it: it pairs every particle with every other, which assumes the conjuncts are
     independent.
7. **Equivalence → implication.**
   - lib_pln uses s' = s when s·c > 0.99.
   - Both lib_pln directions use s_Y/s_X, so Y→X gets X→Y's strength. That is
     trueagi-io/PLN#67.
8. **PeTTaChainer's modus ponens variance:**
   V = a²V_p + (1−a)²V_q + (p−q)²V_a + V_a(V_p+V_q).
9. **The delta method linearizes the inversion ratio:**
   V ≈ (s_A/s_B)²V_p + (p/s_B)²V_A + (p·s_A/s_B²)²V_B.
   Particles need no linearization.
10. **Modus ponens with shared premises.** When a, p and q share a premise, the
    particle mean gains the covariance terms.
11. **Jensen gap.** For a nonlinear formula, E[f] ≠ f(E[·]). PeTTaChainer
    evaluates each formula at the means. For inversion the particle mean is higher,
    because E[1/s_B] > 1/E[s_B]. The gap grows as s_B gets smaller and less certain.

## What particles would not settle

- Revision still needs stamps, because a distribution does not record which
  evidence it rests on.
- Probabilities near 0 need many particles, or sampling in log space.
- Repeated revision concentrates the weight on a few particles.
- Results vary with the sampling unless the random numbers are fixed.

## Which derivation answers, and shared evidence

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
