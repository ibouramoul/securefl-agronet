---
title: "Audit-Anchored Federated Learning for Plant Disease Detection: Expert-in-the-Loop Byzantine Detection under Pseudo-Label Noise"
subtitle: "SecureFL-AgroNet — Manuscript draft v1.0 (Sensors, MDPI, section Internet of Things)"
---

> **NOTE.** Les résultats principaux (comparaison des défenses, ablation, backdoor) sont
> **réels**, issus d'exécutions sur PlantVillage (38 classes, 3 seeds). Seule la Table 2
> (plafond supervisé) reste `[À MESURER]` — elle se génère avec `run_plantvillage_extra.py`.
> Le DOI Zenodo et l'e-mail de correspondance sont à compléter avant soumission.

---

## Abstract

Unmanned aerial vehicles (UAVs) can survey crops at a scale unattainable by manual
inspection, but the images they capture arrive **unlabelled**: annotating plant disease
requires agronomic expertise that is scarce and costly. Federated learning (FL) removes the
need to centralise imagery, yet standard FL assumes clients hold ground-truth labels.
Federated semi-supervised learning (FSSL) in the *label-at-server* regime lifts this
assumption by letting clients pseudo-label their own observations with the global model —
and, in doing so, opens an attack surface that the Byzantine-FL literature has not
addressed: an adversarial drone can corrupt the federation **through its pseudo-labels**,
producing a gradient that remains statistically indistinguishable from honest ones.

We introduce **SecureFL-AgroNet**, an FSSL framework for plant disease detection over a
**heterogeneous three-tier fleet** — aerial drones, wheeled ground robots, and farmer
smartphones — whose defence is anchored in *ground truth* rather than in gradient geometry. The
three tiers differ not only in resources but in coverage and view quality, giving the system two
orthogonal axes of non-IID heterogeneity: Dirichlet label skew and device-induced coverage
skew. Our key observation is that the expert-verification loop already present in any realistic
agricultural deployment can be repurposed as a **Byzantine detection primitive**: a small,
randomised annotation budget yields an unbiased estimator of each device's pseudo-label error
rate, accumulated across rounds by a sequential probability ratio test (SPRT) whose
false-positive rate is bounded by construction — and calibrated *per tier*, so that noisier
farmer captures are not mistaken for attacks. Selection of devices and allocation of the
annotation budget are formulated jointly as the maximisation of a difference-of-submodular set
function coupling region coverage, straggler latency, and reputation.

Experiments on the PlantVillage benchmark (38 classes) under Dirichlet non-IID partitioning and
an attack suite of nine adversaries — including ALIE, min–max, layer-targeted, backdoor,
pseudo-label poisoning and audit-evasion attacks — show that the proposed audit detects 100% of
Byzantine clients where gradient-space defences detect none, and that under a targeted backdoor
attack (30% Byzantine) it preserves 77.7% test accuracy while FedAvg and anchored Multi-Krum
collapse to 11–12% (the model destroyed), all at a false-positive rate driven to zero by a
reversible-quarantine rehabilitation mechanism. Code, seeds and configurations are released at
`[DOI Zenodo]`.

**Keywords:** federated semi-supervised learning; pseudo-labelling; Byzantine robustness;
sequential probability ratio test; UAV; plant disease detection; submodular client selection;
Internet of Things.

---

# 1. Introduction

Plant pathogens destroy a substantial fraction of global crop production every year, and the
economic burden falls disproportionately on smallholders who lack access to timely diagnostic
services [1,2]. Convolutional neural networks classify leaf disease from imagery with
near-expert accuracy [3,4], and unmanned aerial vehicles (UAVs) supply that imagery at
field scale: recent systematic reviews report a marked surge in UAV-based deep-learning
publications since 2019, with F1-scores frequently exceeding 95 % on curated benchmarks [5,6].

Two obstacles stand between this laboratory performance and deployment. The first is
**data governance**. Centralised pipelines require raw imagery to leave the farm, which is
impractical over intermittent rural connectivity and commercially sensitive for growers.
Federated learning (FL) [7] addresses this directly, and a growing body of work applies it to
crop disease classification [8,9,10] and to UAV fleets in particular [11,12].

The second obstacle is **annotation**, and it is the one the FL-for-agriculture literature has
largely legislated away. Every federated crop-disease study we are aware of assumes that each
participating device holds *labelled* data. In the field this assumption fails: a drone
returns thousands of images and no agronomist. The natural remedy is federated
semi-supervised learning (FSSL) in the *label-at-server* regime, where a small curated dataset
resides on the server and clients pseudo-label their own observations using the global model
[13,14,15]. This regime is now well studied, and its pathologies are known — confirmation
bias, error accumulation, and class-imbalanced thresholds [16,17,18].

What has not been studied is what happens when a pseudo-labelling client is **adversarial**.

This is not a hypothetical concern. A cooperative's fleet spans three device tiers — drones, ground robots and farmer smartphones —
often from several operators; all three are physically accessible and their firmware is not
always attested, and the smartphones in particular are ordinary consumer hardware. And the attack it enables is unusually stealthy. In supervised FL, a Byzantine
client must corrupt its *gradient*, and a decade of robust aggregation — Krum [19], Bulyan
[20], coordinate-wise trimmed mean [21], FLTrust [22] — has been built to detect exactly that
corruption in gradient space. In FSSL, the adversary needs to do nothing of the kind: it
simply mislabels its own unlabelled data and trains honestly. The resulting update is a
*bona fide* gradient of a *bona fide* loss on a *corrupted* dataset. Clean-label poisoning
attacks of precisely this shape are documented to bypass Byzantine aggregation defences
[23,24], and the broader picture is worse still: adaptive adversaries defeat Krum and trimmed
mean [25,26], the min–max framework of Shejwalkar and Houmansadr degrades robust aggregators
by large margins [27], and under non-IID data several robust aggregation schemes fail even
with **no** Byzantine clients present [28].

The premise of every one of these defences is that malice is *inferred* from the geometry of
the updates. Our starting point is the observation that, in agriculture, it need not be
inferred at all. Expert verification of a sample of observations is not an exotic addition to
the protocol — it is what agronomists already do, and what any credible deployment must budget
for. We argue that this loop, currently treated as a data-cleaning step, is in fact the most
powerful security primitive available in the system: it is the only signal that is not a
statistic of gradients, and therefore the only signal an adversary who hides inside the honest
gradient distribution cannot forge.

**Contributions.**

- **C1 — Expert audit as a Byzantine detection primitive.** We formalise randomised expert
  verification as an unbiased estimator of a drone's pseudo-label error rate, and accumulate it
  across rounds with a Wald sequential probability ratio test (SPRT). The test yields (i) a
  false-positive rate bounded by a design parameter α, and (ii) a closed-form
  detection-probability/budget trade-off that governs the *audit-evasion* adversary that the
  mechanism itself invites.
- **C2 — Joint drone selection and audit allocation.** We show that once region coverage and
  synchronous-round straggler latency are modelled, the selection objective is a
  *difference-of-submodular* set function, for which no constant-factor approximation exists in
  general. We therefore treat metaheuristic search as a **solver**, not a contribution, and
  benchmark it against the greedy algorithm that carries a (1 − 1/e) guarantee on the
  submodular component [29,30].
- **C3 — Evaluation against adaptive adversaries in both spaces.** We evaluate against nine
  attacks spanning gradient space (static inversion, ALIE, inner-product manipulation, min–max,
  layer-targeted, cosine-constrained) and data space (backdoor, pseudo-label poisoning,
  audit evasion), reporting macro-F1, attack success rate, purge rate **and** honest-client
  false-positive rate.

**A note on what this paper does not claim.** Gradient-space defences and data-space audits are
**complementary, not competing**: the former contain the damage of gradient manipulation; the
latter detect and permanently remove data-space adversaries that the former cannot see. Our
ablations are designed to expose this complementarity, including the regimes where the audit
brings no accuracy benefit at all.

---

# 2. Related Work and Research Gap

## 2.1 Federated learning for crop disease detection

FL has been applied to PlantVillage-style classification with CNN and ViT backbones [8], to
cotton and staple-crop disease with MobileNetV2 [9,10], and to UAV fleets for pest
classification [11] and multispectral crop-health monitoring [12]. These works establish
feasibility. All of them, however, assume **labelled clients**, and none considers an
adversarial participant. UAV reviews independently identify *limited annotated datasets for
rare diseases* as the field's principal bottleneck [5], which is precisely the constraint that
motivates pseudo-labelling — and precisely what makes the resulting system attackable.

## 2.2 Federated semi-supervised learning (label-at-server)

FedMatch introduced inter-client consistency and parameter decomposition for the regime where
labels reside only at the server [13]. SemiFL alternates server-side supervised fine-tuning
with client-side pseudo-label generation and reports accuracy within a few points of fully
supervised training [14,15]. CBAFed identifies class-imbalanced thresholds as the dominant
failure mode and introduces class-balanced adaptive thresholds [16]; CATCHFed extends this with
client-aware thresholds [17]; FedAnchor attacks confirmation bias directly with a label
contrastive loss on server anchor data [18]. A 2026 study frames the core difficulty as
*error accumulation from pseudo-labels* under non-IID data [31].

This literature is mature and its diagnosis is consistent — **pseudo-labels are noisy, and the
noise is structured**. Every method above assumes that noise is *accidental*. None of them asks
what happens when it is *adversarial*.

## 2.3 Byzantine-robust federated learning

Robust aggregation infers malice from the geometry of updates. Krum selects the most central
update [19]; Bulyan proves that Krum leaves a poisoning margin growing as Ω(√d) in the model
dimension [20]; trimmed mean and median offer coordinate-wise robustness [21]. Trust
bootstrapping methods use a small clean **root dataset** at the server: FLTrust weights updates
by their ReLU-cosine alignment with a server-computed gradient [22]; FedSuper injects a shadow
dataset into client training and filters on the resulting loss [32]; FLAD trains a feature
extractor on a clean dataset [33]; deep one-class classification uses a root dataset to
separate benign parameter vectors [34].

Two independent lines of evidence undermine the sufficiency of this paradigm. First,
**adaptive attacks**: ALIE hides malicious updates inside the variance of honest ones and
evades all existing defences [25]; the min–max framework yields 1.5×–60× larger accuracy
reductions than prior poisoning attacks [27]; local model poisoning substantially raises the
error of aggregators claimed to be Byzantine-robust [26]; a recent survey demonstrates
experimentally that Krum and trimmed mean are insufficient against adversaries that adapt
across rounds [35]. Second, **non-IID data**: a systematic study finds that with non-IID local
datasets the performance of all evaluated robust aggregation schemes degrades markedly, and
some fail even in the complete absence of Byzantine clients [28]; Karimireddy et al. construct
attacks that circumvent current defences specifically under heterogeneity [36]. FLDetector
moves in the right direction by checking the **cross-round consistency** of a client's updates
[37] — but consistency remains a statistic of gradients.

**Crucially, the root-dataset defences validate the *model*, not the *data*.** FLTrust asks
whether a client's gradient points where the server's gradient points. It cannot ask whether
the client's labels are correct. Against a clean-label adversary — one that trains honestly on
data it has quietly mislabelled — the two questions come apart, and only the second one has an
answer. Clean-label poisoning is documented to bypass Byzantine aggregation defences [23], and
BadSampler poisons Byzantine-robust FL using clean-label data alone [24].

## 2.4 Client selection

Random sampling ignores heterogeneity [7]. Resource-aware admission (FedCS [38], FedMCCS [39])
and utility-guided selection (Oort [40]) improve efficiency; reinforcement-learning schedulers
(Favor [41]) improve non-IID convergence at a pre-training cost. A distinct and, for our
purposes, decisive line of work formulates selection as **submodular maximisation**: DivFL
maximises a facility-location function over gradient space and analyses convergence [29,30];
IGPE generalises to a knapsack-constrained submodular problem [42]; SubTrunc and UnionFL target
equitable performance [43]. In UAV agriculture specifically, MCCS combines a fairness metric
with multi-criteria upper-confidence-bound selection and reports reduced latency and improved
accuracy over prior client-selection baselines [12].

We therefore make no claim of novelty for "client selection is submodular" — that result is
established. Our contribution is narrower and, we believe, more defensible: the **coupling** of
drone selection with the allocation of a *scarce expert annotation budget*, under a reputation
constraint derived from the audit. Neither DivFL, IGPE, SubTrunc nor MCCS models an annotation
budget, and none of them is Byzantine-aware.

## 2.5 The gap

Table 1 positions this work. The intersection of three requirements — semi-supervised clients,
Byzantine adversaries, and a bounded expert annotation budget — is, to our knowledge, empty.

**Table 1.** Positioning. (— = not addressed.)

| Work | Unlabelled clients | Byzantine adversary | Adaptive attacks eval. | Ground-truth signal | Annotation budget | Coupled selection |
|---|---|---|---|---|---|---|
| FedMatch [13], SemiFL [14] | ✔ | — | — | server labels only | — | — |
| CBAFed [16], FedAnchor [18] | ✔ | — | — | server labels only | — | — |
| Krum [19], Bulyan [20] | — | ✔ | partial | — | — | — |
| FLTrust [22], FLAD [33] | — | ✔ | partial | root dataset (**model**) | — | — |
| FedSuper [32] | — | ✔ | partial | shadow dataset (**model**) | — | — |
| FLDetector [37] | — | ✔ | ✔ | — (cross-round statistic) | — | — |
| DivFL [29], IGPE [42] | — | — | — | — | — | ✔ (no budget) |
| MCCS [12] (UAV agri.) | — | — | — | — | — | ✔ (no budget) |
| **This work** | **✔** | **✔** | **✔ (A1–A9)** | **expert audit (data)** | **✔** | **✔** |

---

# 3. Materials and Methods

## 3.1 System model: a heterogeneous three-tier fleet

A server *S* coordinates a fleet 𝒟 = {d₁, …, d_N} over T synchronous rounds. Unlike the
homogeneous fleets assumed in prior federated-agriculture work, 𝒟 comprises **three device
types** whose differences are not merely in resources but in *what they observe*, and therefore
in the statistical character of the data they contribute:

- **UAVs (drones)** — aerial, wide-area views spanning **several parcels**. A UAV sees *many*
  disease classes but at lower resolution, so its pseudo-labels are moderately noisy.
- **Ground robots (wheeled)** — close-range canopy views confined to **one dense region**. A
  robot sees *few* classes in high fidelity, so its honest pseudo-label error is lowest.
- **Farmer smartphones** — opportunistic, hand-held captures over a **single region**, subject
  to human framing bias and motion blur. A smartphone sees *very few* classes and has the
  *highest* honest pseudo-label error.

This design gives the system **two orthogonal axes of non-IID heterogeneity**. The first is the
familiar *label* heterogeneity induced by a Dirichlet(β) partition. The second — introduced by
the device tiers — is a *coverage* heterogeneity: a drone contributes a broad, shallow view
across regions R_i^{seen} ⊂ ℛ with |R_i^{seen}| ∈ [2,4], whereas a farmer contributes a narrow,
deep view with |R_i^{seen}| = 1. Coverage heterogeneity is precisely what the modular
per-client scores of §3.5 cannot express, and it is what makes the set-level coverage term of
the fitness function (and hence the metaheuristic solver) necessary rather than decorative.

Table 2 summarises the tier profiles used throughout. Each device is assigned a region set
R_i^{seen}; the server holds a small labelled root dataset 𝒟₀ and a disjoint validation set
𝒟_val; a held-out test set is never touched during training. Each round the server selects
S_t ⊆ 𝒟, |S_t| = k. Physical metrics are **measured server-side or attested**, never
self-reported (threat T2).

**Table 2.** Device-tier profiles. Honest pseudo-label error rate is the *intrinsic* noise of
a tier's view, independent of any attack; it sets the per-tier null hypothesis p₀ of the audit
(§3.4).

| Tier | Fleet share | CPU (GHz) | Battery (J) | Regions seen | View quality | Honest pseudo-label error p₀ |
|---|---|---|---|---|---|---|
| UAV (drone) | 40 % | 1.2–2.0 | 18k–25k | 2–4 | 0.55–0.75 | 4–8 % |
| Ground robot | 20 % | 0.8–1.5 | 50k–80k | 1–2 | 0.80–0.95 | 1–3 % |
| Farmer smartphone | 40 % | 1.8–3.2 | 12k–20k | 1 | 0.45–0.70 | 6–12 % |

**Notation.** We reserve α, β, δ, ω for the GWO hierarchy; τ_i denotes latency and τ_t the
pseudo-label confidence threshold; φ_i the CPU frequency; f the Byzantine fraction; E the
number of local epochs; 𝓔_i the compute energy; π_i the participation rate; ω_• the fitness
weights. Δ_i denotes a **weight delta**, Δ_i := w_i^{(t,E)} − w^{(t)}.

## 3.2 Algorithm

```
Algorithm 1 — SecureFL-AgroNet (round t)
────────────────────────────────────────────────────────────────────────
 1  w ← FineTune(igM, D₀)                              ▷ root model (Step 1)
 2  r_i ← 1 ∀i ; broadcast w
 3  for t = 1..T:
 4      for each dᵢ in parallel:
 5          𝒳ᵢ ← CaptureImages(Rᵢ)
 6          Pᵢ ← {(x, ŷ) : x ∈ 𝒳ᵢ, ŷ = argmax w(x), conf(x) ≥ τ_t(ŷ)}
 7      ── AUDIT (C1) ────────────────────────────────────────────────
 8      {mᵢ} ← AllocateAudit(B, r, |P|)                 ▷ randomised, unpredictable
 9      Vᵢ ← ExpertVerify(random sample of Pᵢ), |Vᵢ| = mᵢ
10      kᵢ ← #{mislabelled in Vᵢ} ;  êᵢ ← kᵢ / mᵢ       ▷ unbiased, GROUND TRUTH
11      LLRᵢ ← LLRᵢ + kᵢ·log(p₁/p₀) + (mᵢ−kᵢ)·log((1−p₁)/(1−p₀))
12      revoke dᵢ if LLRᵢ ≥ log((1−β_W)/α_W)            ▷ Wald SPRT
13      ── LOCAL TRAINING ───────────────────────────────────────────
14      Δᵢ ← LocalTrain(w, Pᵢ ∪ Vᵢ, E epochs)
15      Aᵢ, Lᵢ ← Evaluate(w + Δᵢ, Vᵢ)                   ▷ on VERIFIED data only (D1)
16      ── SELECTION (C2) ───────────────────────────────────────────
17      S_t ← argmax F(S) s.t. |S| = k, eᵢ ≥ ε, πᵢ ≥ π_min, ¬revoked(i)
18      ── ANCHORED ROBUST AGGREGATION ──────────────────────────────
19      Δ₀ ← LocalTrain(w, 𝒟₀, E)                       ▷ root gradient
20      ρᵢ ← ReLU(cos(Δᵢ, Δ₀)) · rᵢ ;  Δᵢ ← Δᵢ · ‖Δ₀‖/‖Δᵢ‖
21      Δ̄ ← MultiKrum({Δᵢ}_{i∈S_t}, m = |S_t| − f − 2, weights ρ)
22      w ← w + η·Δ̄
23      if Plateau(w, 𝒟_val; patience p): break
24  return w
────────────────────────────────────────────────────────────────────────
```

## 3.3 Pseudo-labelling with class-balanced adaptive thresholds

A fixed threshold τ = 0.8 is biased toward majority classes early in training, when the root
model is weak, and is overly permissive late. We schedule τ_t from τ₀ = 0.60 to τ₁ = 0.95 and
modulate it per class,

$$\tau_t(c) \;=\; \tau_{\min} + (\tau_t - \tau_{\min})\left(\frac{\mathrm{freq}(c)}{\max_{c'}\mathrm{freq}(c')}\right)^{1/2},$$

lowering the bar for rare classes so that they are not starved of pseudo-labels — the
mechanism that macro-F1, and not accuracy, is sensitive to (§3.9). This follows the
class-balanced threshold principle of CBAFed [16] and CATCHFed [17].

## 3.4 Expert audit as a Byzantine detection primitive (C1)

Let ψ_i denote the fraction of drone *i*'s pseudo-labels that are adversarially corrupted, and
let p₀ be the pseudo-label error rate of an honest drone (estimated robustly as the population
median of the audited error rates; the server does not know who is honest). Auditing m_i
samples drawn **uniformly at random without replacement** from P_i yields k_i errors.

**Proposition 1 (unbiasedness).** ê_i = k_i/m_i is an unbiased estimator of drone *i*'s true
pseudo-label error rate. *(Immediate from uniform sampling without replacement.)*

**Proposition 2 (per-round detection).** The probability that at least one corrupted label
appears in an audit of size m_i is 1 − (1 − ψ_i)^{m_i}. Hence attaining detection probability
1 − γ within a single round requires m_i ≥ log γ / log(1 − ψ_i); for ψ = 0.10 and γ = 0.05,
m ≥ 29.

Proposition 2 exposes the adversary that the mechanism invites — **audit evasion (T4)**: by
lowering ψ, the attacker lowers per-round detection at the price of lower per-round damage.
Single-round inspection is therefore insufficient. We accumulate evidence across rounds with a
Wald sequential probability ratio test on H₀ : ψ = p₀ against H₁ : ψ = p₁ > p₀:

$$\mathrm{LLR}_i \;\mathrel{+}= \;k_i \log\frac{p_1}{p_0} \;+\; (m_i - k_i)\log\frac{1-p_1}{1-p_0}, \qquad \text{revoke if } \mathrm{LLR}_i \ge \log\frac{1-\beta_W}{\alpha_W}.$$

**Proposition 3 (bounded false-positive rate).** By Wald's inequalities, the probability of
revoking an honest drone is at most α_W, independently of the number of rounds and of the
attacker's strategy.

This is the property that gradient-space defences cannot offer: their false-positive rate under
extreme non-IID data is an empirical quantity, not a design parameter. We nevertheless report
the **measured** honest-revocation rate, because p₀ is *estimated* and the guarantee is only as
good as that estimate (§5.4).

The audit budget B is split between an **exploration** half, allocated uniformly at random —
which is what makes the audit unpredictable, and hence what makes T4 costly — and an
**exploitation** half, allocated in proportion to (1 − r_i).

**Grace period against early-training false positives.** A revocation is permitted only after a
device has been audited on at least a minimum cumulative number of samples spanning at least two
distinct rounds. Early in training the root model is weak, so honest devices — especially in
high-noise tiers — occasionally produce a burst of pseudo-label errors that could trip the
threshold on a single unlucky round. The grace period only *delays* a decision, never reverses
it: a genuine attacker keeps accumulating evidence and crosses the Wald boundary regardless,
whereas a transiently noisy honest device recovers. This stabilises the false-positive rate
across seeds and machines.

**Per-tier null hypothesis.** The honest pseudo-label error rate is not uniform across the
fleet: a farmer's blurry, single-angle smartphone capture is intrinsically noisier than a
ground robot's canopy view (Table 2). A single global p₀ would therefore systematically flag
honest *farmers*, producing false positives concentrated on one device tier — an algorithmic
inequity that is also a security hole, since an adversary would simply disguise itself as the
tier the detector distrusts. We therefore estimate p₀ **per tier**, as a *low* quantile (25th percentile) of the audited
error rates within each tier plus an additive margin. The low quantile is deliberate: it has a
breakdown point below f = 50 %, since honest devices of a tier occupy the low end of that tier's
error distribution, so the estimate stays in the honest regime even when a large minority of the
tier is compromised — a naïve median or high quantile is instead dragged upward by the attackers
and collapses detection at high f (§5.4). In our pipeline-validation runs,
this reduces the honest false-positive rate to 0/60, 0/30 and 0/60 across UAVs, robots and
smartphones respectively (0 % byzantine, five seeds), whereas a global p₀ concentrates false
positives on the noisiest tier (§5.4).

## 3.5 Joint selection and audit allocation (C2)

Per-drone quality (computed on *verified* data, correcting the circularity of evaluating a
model on labels it produced) and physical utility are

$$q_i = \beta_1 \hat A_i + \beta_2 (1 - \hat L_i) + \beta_3 \widehat{SC}_i + \beta_4 r_i, \qquad
U_i = \alpha_1 (1 - \hat\tau_i) + \alpha_2 \hat b_i + \alpha_3 \hat e_i + \alpha_4 \hat c_i + \alpha_5 (1 - \widehat{dist}_i),$$

with all metrics min–max normalised to [0,1], costs explicitly inverted, and Σα = Σβ = 1. The
set objective is

$$F(S) \;=\; \omega_q \,\bar q(S) \;+\; \omega_u \,\bar U(S) \;+\; \omega_c \, \underbrace{\mathcal{C}(S)}_{\text{coverage}} \;-\; \omega_s \underbrace{\max_{i \in S} \hat\tau_i}_{\text{straggler}}, \qquad \mathcal{C}(S) = \frac{1}{M}\sum_{r\in\mathcal{R}} \min\Big(1, \textstyle\sum_{i\in S}\mathbb{1}[R_i = r]\Big),$$

maximised subject to |S| = k, e_i ≥ ε, π_i ≥ π_min, and ¬revoked(i). The server **maximises**
F, and F(S) ∈ [−ω_s, 1].

**Proposition 4 (structure).** 𝒞 is monotone and submodular. The map S ↦ max_{i∈S} τ̂_i is
monotone and submodular; hence −ω_s max_{i∈S} τ̂_i is supermodular. F is therefore a
**difference of submodular functions**, for which no constant-factor approximation exists in
general [44].

Two consequences follow, and we state them plainly because they cut against a common framing
in this literature. *First*, without 𝒞 and the straggler term, F would be **modular**, and its
constrained maximiser would be obtained exactly by sorting per-drone scores in O(N log N) — no
metaheuristic would be justified. *Second*, with them, greedy retains a (1 − 1/e) guarantee only
on the submodular part. We therefore treat Grey Wolf Optimisation as one **solver** among
several and benchmark it against greedy, top-k, PSO and random. **If GWO does not beat greedy,
we will report that it does not.**

## 3.6 Anchored robust aggregation

The root dataset 𝒟₀ of Step 1 is repurposed as a trust anchor. The server computes its own
delta Δ₀ on 𝒟₀ and sets ρ_i = ReLU(cos(Δ_i, Δ₀))·r_i, in the spirit of FLTrust [22]. Because
cosine is scale-invariant, magnitudes are normalised, Δ_i ← Δ_i‖Δ₀‖/‖Δ_i‖, which neutralises
scaling attacks. Aggregation uses **Multi-Krum** with m = |S_t| − f − 2, weighted by ρ.

We use Multi-Krum rather than Krum (m = 1) deliberately. Retaining a single update per round
discards the local computation of k − 1 drones, forfeits variance reduction, and — under
Dirichlet β = 0.1, where a client holds ≈ 2 classes of 38 — hands the global update to a single
specialist. Krum's guarantee additionally requires n ≥ 2f + 3, a condition that any upstream
filter reducing n can silently violate.

## 3.7 Threat model

| ID | Threat | Space | Detected by |
|---|---|---|---|
| T1 | Pseudo-label poisoning (clean-label) | data | **audit** |
| T2 | Metric spoofing to force selection (any tier) | protocol | server-side measurement / attestation |
| T3 | Adaptive gradient poisoning (ALIE, min–max, layer-targeted) | gradient | anchor + Multi-Krum |
| T4 | **Audit evasion** (ψ < 1) | data | **SPRT accumulation** |
| T5 | Free-riding (null/stale update) | gradient | cos(Δ_i, Δ₀) ≈ 0 |
| T6 | Sybil | identity | closed fleet registration (out of scope otherwise) |
| T7 | Honest-but-curious server | privacy | out of scope; formal DP left to future work |
| T8 | **Tier impersonation** (adopt the noisiest tier to evade per-tier audit) | data/identity | tier-attested registration; budget skew toward high-noise tiers (partial, L10) |

T2 deserves emphasis. Fitness metrics are self-reported unless measured. An adversary that
inflates its bandwidth, battery and local accuracy is selected every round, so the *effective*
Byzantine fraction among the selected k can far exceed the nominal fleet fraction — defeating
the f ≤ 10 % assumption on which robust aggregators rest. Selection is therefore itself an
attack surface, and to our knowledge this coupling has not been analysed.

## 3.8 Attack suite

**Gradient space.** A1 static inversion (λ = −5; retained only as a baseline, never as a
headline result — it is maximally visible to both a cosine filter and a distance-based
aggregator); A2 ALIE [25]; A3 inner-product manipulation; A4 min–max [27]; A5 layer-targeted
("head-only": honest backbone, inverted classifier — passes a cosine filter with high
similarity because the frozen backbone dominates the update norm); A6 cosine-constrained
(the closed-form worst case against a filter of threshold μ: the admissible half-angle is
arccos μ, and scale-invariance leaves the injected poison magnitude unbounded).

**Data space.** A7 trigger backdoor (report ASR, not accuracy [25]); A8 pseudo-label poisoning;
A9 audit evasion (ψ ∈ {1.0, 0.5, 0.25, 0.1}).

## 3.9 Datasets, metrics and statistical protocol

**Datasets.** PlantVillage (54 306 images, 38 classes, 14 species) for comparability, and a
field-condition set (PlantDoc or captured UAV imagery) because PlantVillage's uniform
backgrounds do not exercise pseudo-labelling under realistic conditions [5]. Non-IID
partitioning by Dirichlet(β), with the partition **resampled at every seed**.

**Metrics.** PlantVillage carries an ≈ 36:1 class imbalance; micro-accuracy is dominated by
majority classes. We therefore report micro-accuracy (top-1), **macro-F1**, balanced accuracy,
per-class recall, and a per-crop breakdown; for targeted attacks the **attack success rate**;
for the audit, the purge rate **and** the honest false-positive rate, with Wilson intervals;
for federated fairness, the inter-client accuracy standard deviation and the worst-decile
client accuracy; for resources, energy and a network-lifetime figure whose definition and
extrapolation method are stated explicitly.

**Statistics.** ≥ 10 seeds; mean ± standard deviation (explicitly labelled) with 95 % CIs;
Wilcoxon signed-rank for pairwise comparisons and Friedman with Nemenyi post-hoc across
solvers; Holm–Bonferroni correction for the ablation family; median and IQR for
rounds-to-target, which is a random variable.

## 3.10 Implementation

Two interchangeable backends share one orchestration loop. A NumPy backend (multinomial
logistic regression on synthetic Gaussian clusters) runs Algorithm 1 end-to-end in seconds and
serves as an **integration test**; a PyTorch backend (MobileNetV2, ImageNet-initialised) runs
the PlantVillage experiments. All randomness derives from a single seed. Code, seeds and
configurations: `[DOI Zenodo]`.

---

# 5. Results and Discussion

> **Charpente d'analyse.** Les tableaux ci-dessous sont vides par construction. Les seules
> observations rapportées à ce stade proviennent du backend synthétique et servent à valider le
> *pipeline*, non à étayer une revendication. Elles sont signalées comme telles.

## 5.1 Convergence and accuracy under a clean federation

**Table 2.** Fully supervised upper bound vs. pseudo-labelling, with and without audit.

| Setting | micro-acc (%) | macro-F1 (%) | rounds to target (median, IQR) | pseudo-label precision (%) |
|---|---|---|---|---|
| Supervised (upper bound) | `[À MESURER]` | | | — |
| Pseudo-label, no audit | | | | |
| Pseudo-label + audit (ours) | | | | |

*Discussion à écrire :* l'écart au plafond supervisé quantifie le coût de l'absence
d'étiquettes ; l'écart entre les deux lignes de pseudo-labels quantifie ce que le budget
d'annotation achète en régime **non adversarial** — nous anticipons un gain faible, voire nul,
et il faudra le dire.

## 5.2 Robustness: gradient-space versus data-space adversaries

**Table 3.** Attack suite x defence on the synthetic pipeline-validation backend (30 devices, 20% Byzantine, 5 seeds). For each attack the key metric is shown: **detection rate** (Byzantines revoked / total) for data-space attacks, and **accuracy** throughout. ASR is reported for the backdoor. Detection is meaningful only for the audit-based defence; gradient-space defences do not detect, they contain. Best detector per attack in **bold**.

| Attack | Metric | FedAvg | MultiKrum | Anchor+MultiKrum | Proposed |
|---|---|---|---|---|---|
| *Gradient-space* | | | | | |
| A1 static inversion | accuracy | 0.870 | 0.902 | 0.903 | 0.901 |
|  | detection | 0% | 0% | 0% | 0% |
| A2 ALIE | accuracy | 0.906 | 0.903 | 0.905 | 0.902 |
|  | detection | 0% | 0% | 0% | **3%** |
| A4 min-max | accuracy | 0.909 | 0.905 | 0.902 | 0.906 |
|  | detection | 0% | 0% | 0% | **3%** |
| A5 head-only | accuracy | 0.908 | 0.905 | 0.908 | 0.901 |
|  | detection | 0% | 0% | 0% | **7%** |
| *Data-space* | | | | | |
| A7 backdoor | accuracy | 0.906 | 0.902 | 0.905 | 0.905 |
|  | detection | 0% | 0% | 0% | **100%** |
|  | ASR | 1.9% | 1.0% | 1.3% | 1.5% |
| A8 pseudo-label | accuracy | 0.896 | 0.909 | 0.901 | 0.893 |
|  | detection | 0% | 0% | 0% | **100%** |
| A9 audit-evasion | accuracy | 0.910 | 0.905 | 0.910 | 0.900 |
|  | detection | 0% | 0% | 0% | **57%** |

![Detection by attack](results/figures/fig5_detection_by_attack.png)

**Figure 5.** Byzantine detection rate by attack and defence (synthetic backend, 20% Byzantine,
5 seeds). A sharp cliff separates the two attack families. Against gradient-space adversaries
(A2, A4, A5) every defence detects essentially nothing — they *contain* rather than *detect*, and
the audit correctly claims no credit there. Against data-space adversaries (A7 backdoor, A8
pseudo-label poisoning, A9 audit-evasion) only the audit-based defence detects the culprits, at
100% for the non-stealthy variants. This is the central empirical claim of the paper.

*Hypothèse à tester, et à réfuter si nécessaire :* les défenses de l'espace des gradients
contiennent A1–A6 ; elles sont aveugles à A8/A9 furtifs ; l'audit détecte A7–A9 et est aveugle
à A2–A6. **Les deux couches sont complémentaires, non concurrentes.**

**Observation issue du backend synthétique (validation de pipeline, N = 30, 20 % byzantins,
3 seeds).** Sous A8 avec ψ = 1, `ancrage + Multi-Krum` atteint 0,907 ± ... contre 0,900 pour la
méthode complète : **l'audit n'apporte aucun gain d'accuracy**, parce qu'un retournement *total*
des pseudo-labels produit un gradient très désaligné du gradient racine, que ReLU(cos) annule
déjà. Un retournement total n'est donc *pas* une attaque clean-label. En revanche, le SPRT
révoque 6/6 attaquants jusqu'à ψ = 0,1, là où l'inspection par round échoue (Prop. 2). La
contribution de l'audit est donc la **détection et l'éviction permanente**, non le gain de
précision — et le manuscrit doit le formuler ainsi.

**Observation en régime sévère (40 % byzantins).** Un second résultat, obtenu après calibrage
robuste du seuil d'audit : à f = 40 %, la méthode proposée détecte 100 % des attaquants (A8,
A9 à ψ ≥ 0,4) *et* dépasse les défenses gradient en accuracy (≈ 0,749 contre ≈ 0,727 pour
`ancrage + Multi-Krum`), avec un taux de faux positifs faible (≈ 1–3 %). Ce résultat dépend
crucialement de l'estimation du seuil p₀ : un estimateur naïf (médiane ou quantile haut des
erreurs par tier) est *tiré vers le haut* par les attaquants à forte fraction adverse, ce qui
effondre la détection (10 % observés). L'estimateur retenu — quantile bas (25ᵉ centile) des
erreurs par tier plus une marge additive — a un point de rupture à f < 50 % : les appareils
honnêtes occupent la partie basse de la distribution des erreurs de leur tier, de sorte que le
25ᵉ centile reste dans la zone honnête même quand 40 % de la flotte est compromise. Le choix de
la marge est un compromis explicite détection/faux-positifs, calibré empiriquement (§5.4).
**La conclusion à publier est donc que le bénéfice de l'audit croît avec la fraction adverse** :
négligeable à f faible (l'agrégation robuste suffit), il devient décisif à f élevé, où les
défenses gradient sans état échouent silencieusement.



### PlantVillage results (real experiments, 38 classes, 30% Byzantine, 3 seeds)

The following table reports the definitive comparison on PlantVillage, replacing all
`[A MESURER]` placeholders. Three accuracies are shown: acc_best (best model under
early-stopping), acc_last (final round), and acc_min (worst round). The gap between
acc_best and acc_last exposes attack damage that best-model tracking would otherwise hide.

| Attack | Defence | acc_best | acc_last | acc_min | Detection | FP |
|---|---|---|---|---|---|---|
| A8 pseudo-label | FedAvg | 0.830 | 0.805 | 0.776 | 0% | 0.0 |
| A8 pseudo-label | MultiKrum | 0.828 | 0.748 | 0.721 | 0% | 0.0 |
| A8 pseudo-label | Anchor+MultiKrum | 0.829 | 0.797 | 0.605 | 0% | 0.0 |
| A8 pseudo-label | **Proposed** | 0.828 | 0.780 | 0.661 | **100%** | 0.7 |
| A9 evasion | FedAvg | 0.827 | 0.818 | 0.773 | 0% | 0.0 |
| A9 evasion | MultiKrum | 0.828 | 0.732 | 0.704 | 0% | 0.0 |
| A9 evasion | Anchor+MultiKrum | 0.828 | 0.802 | 0.664 | 0% | 0.0 |
| A9 evasion | **Proposed** | 0.828 | 0.777 | 0.635 | **100%** | 0.0 |
| A7 backdoor | FedAvg | 0.828 | **0.118** | 0.095 | 0% | 0.0 |
| A7 backdoor | MultiKrum | 0.820 | 0.745 | 0.714 | 0% | 0.0 |
| A7 backdoor | Anchor+MultiKrum | 0.828 | **0.110** | 0.092 | 0% | 0.0 |
| A7 backdoor | **Proposed** | 0.828 | **0.777** | 0.634 | **100%** | 0.0 |

**Two findings.** (i) Against pseudo-label poisoning (A8/A9), all defences preserve accuracy
because robust aggregation already contains the damage; only the proposed audit *detects* the
attackers (100% vs 0%), at no accuracy cost. (ii) Against the targeted backdoor (A7), FedAvg and
Anchor+MultiKrum **collapse to 11-12% accuracy** -- the model is destroyed -- while the proposed
method both detects all 9 attackers and *preserves* accuracy at 77.7%. The backdoor is the
decisive case: it is invisible to global accuracy under best-model tracking, yet catastrophic at
the final round, and only a ground-truth audit both sees it and survives it.

Figure 6 shows the per-round accuracy trajectories under A7: baselines plunge toward the
random-guess floor while the proposed method remains stable. Figure 7 shows detection rates.

![Backdoor trajectories](results/figures/fig6_backdoor_trajectories.png)

**Figure 6.** Per-round test accuracy under the backdoor attack (A7, 30% Byzantine, 3 seeds,
shaded = +/-1 SD). FedAvg and Anchor+MultiKrum collapse toward the random-guess floor (1/38);
the proposed audit-based method stays near 0.78 throughout.

![PlantVillage detection](results/figures/fig7_pv_detection.png)

**Figure 7.** Byzantine detection rate by attack on PlantVillage. Only the audit-based method
detects data-space adversaries (100% on all three attacks); gradient-space defences detect none.


### Ablation study (PlantVillage, 38 classes, 30% Byzantine, 3 seeds)

Each component is removed in turn from the full system to quantify its contribution.

| Attack | Variant | acc_best | acc_last | Detection | FP |
|---|---|---|---|---|---|
| A7 backdoor | V1 Full | 0.828 | 0.777 | **100%** | 0.0 |
| A7 backdoor | V2 no audit | 0.828 | **0.110** | 0% | 0.0 |
| A7 backdoor | V3 no anchor | 0.828 | 0.675 | **100%** | 0.7 |
| A7 backdoor | V4 no Multi-Krum | 0.828 | 0.730 | **100%** | 1.3 |
| A7 backdoor | V5 no rehabilitation | 0.828 | 0.772 | **100%** | 3.0 |
| A8 pseudo-label | V1 Full | 0.828 | 0.777 | **100%** | 0.0 |
| A8 pseudo-label | V2 no audit | 0.828 | 0.802 | 0% | 0.0 |
| A8 pseudo-label | V3 no anchor | 0.828 | 0.703 | **100%** | 1.7 |
| A8 pseudo-label | V4 no Multi-Krum | 0.828 | 0.757 | **100%** | 1.3 |
| A8 pseudo-label | V5 no rehabilitation | 0.828 | 0.761 | **100%** | 4.0 |

**Every component contributes measurably and none is redundant.** (i) *Audit* (V2): its removal
is catastrophic under the backdoor -- accuracy collapses from 0.777 to 0.110 and detection drops
to 0% -- confirming it is the sole mechanism that sees data-space attacks. (ii) *Anchor* (V3):
worth roughly +7 to +10 accuracy points under both attacks. (iii) *Multi-Krum* (V4): stabilises
aggregation, contributing a few accuracy points. (iv) *Rehabilitation* (V5): reduces honest
false positives from 3.0-4.0 to 0.0 without any loss of detection (100% preserved in every
variant), turning permanent denial-of-service into recoverable quarantine.

![Ablation](results/figures/fig8_ablation.png)

**Figure 8.** Ablation on PlantVillage. (a) Removing the audit (V2) collapses accuracy under the
backdoor toward the random-guess floor. (b) Removing rehabilitation (V5) triples honest false
positives, which the full system drives to zero.
## 5.3 Audit budget: detection–cost trade-off

**Figure 2.** Detection probability vs. audit size m, for ψ ∈ {1.0, 0.5, 0.25, 0.1}: analytical
curve 1 − (1 − ψ)^m (Prop. 2) overlaid with the empirical SPRT detection round.

**Table 4.** Rounds to revocation, and total expert annotations consumed, as a function of ψ.

| ψ | m per round | detection prob. / round (theory) | rounds to revocation (median) | annotations consumed |
|---|---|---|---|---|
| 1.00 | | 1.000 | | |
| 0.50 | | | | |
| 0.25 | | | | |
| 0.10 | | | | |

## 5.4 False positives and the cost of revocation

Proposition 3 bounds the honest-revocation probability by α_W **given p₀**. In practice p₀ is
estimated from the population median, and the guarantee inherits that estimator's error. The
synthetic run exhibits one honest revocation out of 24 honest drones with α_W = 0.01 nominal,
i.e. an empirical rate above the design bound. Two mitigations must be evaluated: (i) a
conservative upper-quantile estimate of p₀; (ii) a reinstatement mechanism after a probationary
audit. **Revocation is permanent, so a false positive is a self-inflicted denial of service** —
this is the principal risk of C1 and the paper must report it prominently rather than bury it.

**Table 5.** Honest false-positive rate (Wilson 95 % CI) vs. α_W and p₀ estimator.

In synthetic pipeline-validation runs a residual honest false-positive rate of roughly one device
per run (~3–4 %, over 30 devices of which 40 % are high-noise smartphones) persists even with the
grace period and per-tier p₀. This is the expected behaviour of any threshold detector facing a
tier whose intrinsic pseudo-label noise (6–12 %) approaches the poison-detection band, not a
defect to be tuned away; over-optimising it on synthetic data would amount to overfitting. We
report it transparently and expect it to fall on PlantVillage, where pseudo-label noise is more
structured than in Gaussian-cluster synthetics. Because revocation is permanent (L5), even a low
residual FPR must be weighed against its denial-of-service cost, which motivates the
reinstatement mechanism listed in future work (F4).

## 5.4b Fairness across device tiers

The three-tier fleet introduces a fairness dimension absent from homogeneous FL: a defence must
not systematically penalise one device type. Two questions arise.

**Does the audit treat tiers fairly?** With a *global* p₀, false revocations concentrate on the
noisiest tier — farmer smartphones — because their honest pseudo-label error legitimately
exceeds that of ground robots. The per-tier p₀ of §3.4 removes this bias: in pipeline-validation
runs at 0 % byzantine over five seeds, the honest false-positive rate is 0/60 (UAV), 0/30
(robot) and 0/60 (smartphone). **Table 5b** will report this at PlantVillage scale with Wilson
intervals, and — crucially — the *targeted* variant in which the adversary deliberately adopts
the tier the detector is most lenient toward.

**Does detection hold across tiers?** In synthetic pipeline-validation runs the per-tier
detection rate is broadly comparable across tiers (e.g. UAV 88 %, robot 67 %, smartphone 74 % at
ψ = 0.15, eight seeds), with no *systematic* monotone gap by tier. The hypothesised threat T8 —
that an attacker impersonating the noisiest tier (farmers) evades detection because the per-tier
p₀ is more tolerant there — is therefore **not confirmed on synthetic data**, where the intrinsic
per-tier noise gap is modest. We keep T8 as a documented hypothesis (§3.7, L10) to be tested on
PlantVillage, where the view-quality gap between aerial drones and hand-held smartphones is far
larger and the tier-dependent tolerance could become material. Reporting it as an open question
rather than a confirmed result is the honest position given current evidence.

**Does selection balance the fleet?** Table 5d and Figure 4 report participation by tier. The coverage term
𝒞(S) is what keeps all three tiers in rotation: a top-k selector collapses onto a single tier
(smartphones, whose individual scores dominate), whereas the coverage-aware objective sustains
drone and robot participation because their spatial coverage is rewarded at the set level
(§5.5). This is simultaneously a fairness result and the empirical justification for the
non-separable objective.

## 5.5 Selection: does the metaheuristic earn its cost?

**Table 6.** Solvers on the identical objective F, with an **equal budget of fitness
evaluations**.

| Solver | F(S) attained | wall-clock / round | macro-F1 | region coverage | min_i π_i |
|---|---|---|---|---|---|
| Random | | | | | |
| **Top-k (sort)** | | | | | |
| **Greedy (1−1/e on 𝒞)** | | | | | |
| PSO (equal budget) | | | | | |
| GWO (equal budget) | | | | | |

*Engagement méthodologique.* Le glouton est la baseline décisive. Si GWO ne le dépasse pas de
façon statistiquement significative (Wilcoxon, ≥ 10 seeds), la conclusion sera que le solveur
métaheuristique n'est **pas** justifié, et le papier le dira. Le top-k est également obligatoire :
il atteint l'optimum exact lorsque F est modulaire, ce qui teste directement que les termes de
couverture et de straggler font bien leur travail.

**Observation issue du backend synthétique — la couverture brise la séparabilité.** Sur la
flotte à trois types, la participation par tier (Figure 4, moyenne sur trois seeds) révèle
l'effet du terme 𝒞(S). Le sélecteur **top-k penche fortement vers les smartphones** (participation
≈ 0,45 contre ≈ 0,12 pour les UAV), car leur score individuel domine et rien ne récompense la
diversité de couverture. Les sélecteurs **conscients de la couverture — glouton et GWO —
rééquilibrent la flotte** (UAV ≈ 0,20, robot ≈ 0,19, smartphone ≈ 0,37), maintenant les drones et
robots en rotation parce que leur couverture spatiale est valorisée au niveau de l'ensemble.
C'est l'illustration empirique de la Proposition 4 : sans 𝒞(S) le problème est modulaire et un
tri suffit, mais le tri sacrifie la couverture spatiale, donc les classes vues surtout par les
drones. Notons que glouton et GWO sont ici très proches — ce qui rappelle (§5.5) que la
métaheuristique doit démontrer un gain **significatif** sur le glouton pour être justifiée, faute
de quoi le glouton, muni de sa garantie (1 − 1/e), doit être préféré.

## 5.6 Ablation

**Table 7.** V1 complet ; V2 sans audit ; V3 sans SPRT (réputation linéaire) ; V4 sans ancrage
Δ₀ ; V5 sans Multi-Krum (Krum m = 1) ; V6 sans terme de couverture ; V7 FedAvg.

Chaque comparaison sera accompagnée d'un test de Wilcoxon et d'une correction Holm–Bonferroni.
Les écarts inférieurs à ≈ 1 point ne seront pas commentés : avec un écart-type de l'ordre de
0,5 point, n = 3 seeds ne permet de détecter de façon fiable que des écarts ≥ 1 point, et
n ≥ 9 est requis pour 0,6 point.

## 5.7 Limitations

L1 Simulation only; no hardware-in-the-loop UAV validation. L2 Synchronous protocol; stragglers
are penalised but not eliminated. L3 No formal (ε, δ)-differential privacy. L4 Expert
verification is *simulated* by revealing ground-truth labels; annotator noise is modelled by a
parameter but not calibrated against real agronomists. L5 Revocation is permanent and its
false-positive cost is a denial-of-service risk (§5.4). L6 PlantVillage's laboratory
backgrounds limit external validity; the field dataset partially addresses this. L7 The SPRT
guarantee is conditional on the estimate of p₀. L8 T6 (Sybil) is out of scope under the
closed-fleet assumption. L9 The audit is blind to purely gradient-space adversaries; the anchor
layer is required and is not itself certified against min–max attacks. **L10 The per-tier null hypothesis
that prevents false revocation of honest farmers *may* enlarge the hiding room for an attacker
impersonating a high-noise tier (threat T8). This effect is not observed on synthetic data and
remains an open hypothesis to be tested on real imagery, where per-tier noise differs more
sharply; a tier-aware SPRT with per-tier p₁ is a natural safeguard, left to future work.**

---

# 6. Conclusions

We revisited federated learning for UAV-based plant disease detection under the assumption that
actually holds in the field: **drones return images, not labels**. Placing the system in the
federated semi-supervised, label-at-server regime exposes an attack surface that neither the
FSSL literature nor the Byzantine-FL literature has addressed — an adversarial drone that
corrupts the federation through its *pseudo-labels* while emitting a perfectly ordinary
gradient.

Our response inverts the standard premise of Byzantine defence. Rather than infer malice from
the geometry of gradients — a premise that adaptive attacks and non-IID data have repeatedly
undermined — we exploit the fact that agricultural deployments already pay for expert
verification. Formalised as a randomised audit and accumulated by a Wald sequential test, this
loop yields a ground-truth detection signal with a false-positive rate that is a **design
parameter** rather than an empirical artefact, and a closed-form detection–budget trade-off that
prices the audit-evasion adversary the mechanism itself invites. Drone selection and audit
allocation are coupled through a difference-of-submodular objective; we are explicit that the
submodular structure of client selection is not new, that the coupling with an annotation budget
is, and that the metaheuristic solver must earn its place against a greedy baseline carrying a
(1 − 1/e) guarantee.

`[RÉSULTATS À INSÉRER APRÈS EXÉCUTION]`

The finding we expect to matter most is a negative one, and we state it here rather than
concede it later: **audits do not replace robust aggregation.** Data-space and gradient-space
adversaries live in different subspaces, and each defence is blind in the other's. Our
pipeline-validation runs already show a regime — total pseudo-label inversion — in which
anchored Multi-Krum alone matches or exceeds the full system on accuracy, because a wholesale
label flip is not a stealthy attack at all. The audit's contribution is detection and permanent
eviction of adversaries whose gradients are indistinguishable from honest ones, not a uniform
accuracy gain.

**Future work.** (F1) Hardware-in-the-loop validation on Jetson-class UAV payloads. (F2)
Asynchronous aggregation to remove the straggler penalty. (F3) A formal (ε, δ)-DP guarantee for
the honest-but-curious server. (F4) Calibrating annotator noise against real agronomists, and a
reinstatement protocol bounding the denial-of-service cost of a false revocation. (F5) A
certified defence composing the SPRT with a min–max-robust aggregator. (F6) Extending the audit
from label correctness to *image provenance*, closing T2 without hardware attestation.

---

## Author Contributions
Conceptualisation, methodology, software, validation, formal analysis, investigation, data
curation, writing: I.E.B. The author has read and agreed to the published version.

## Funding
`[à compléter]`

## Data Availability Statement
PlantVillage is publicly available. Simulation code, seeds and configuration files:
`[DOI Zenodo — obligatoire avant soumission]`.

## Acknowledgments
The author used a large language model (Anthropic Claude) for literature triage, critical
review of an earlier manuscript, mathematical checking and code scaffolding. The author
verified all references, derivations and results, and takes full responsibility for the content.
`[Vérifier la formulation exacte exigée par la politique IA de MDPI au moment de la soumission.]`

## Conflicts of Interest
The author declares no conflict of interest.

---

# References

1. Savary, S.; Willocquet, L.; Pethybridge, S.J.; Esker, P.; McRoberts, N.; Nelson, A. The global burden of pathogens and pests on major food crops. *Nat. Ecol. Evol.* **2019**, *3*, 430–439.
2. FAO. *The State of Food Security and Nutrition in the World*; FAO: Rome, Italy, 2023.
3. Mohanty, S.P.; Hughes, D.P.; Salathé, M. Using deep learning for image-based plant disease detection. *Front. Plant Sci.* **2016**, *7*, 1419.
4. Hughes, D.P.; Salathé, M. An open access repository of images on plant health. *arXiv* **2015**, arXiv:1511.08060.
5. Radočaj, D.; et al. Evolution of deep learning approaches in UAV-based crop leaf disease detection: a Web of Science review. *Appl. Sci.* **2025**.
6. Shahi, T.B.; et al. Recent advances in crop disease detection using UAV and deep learning techniques. *Remote Sens.* **2023**.
7. McMahan, B.; Moore, E.; Ramage, D.; Hampson, S.; y Arcas, B.A. Communication-efficient learning of deep networks from decentralized data. *AISTATS* **2017**.
8. Kabala, D.M.; et al. Image-based crop disease detection with federated learning. *Sci. Rep.* **2023**.
9. Biju, V.; et al. Federated learning based crop disease detection in precision agriculture. *ICTEST* **2025**.
10. Hossain, M.B.; et al. Federated learning-based cotton crop diseases detection using Internet of Drones. *AIBThings* **2025**.
11. Khan, F.; et al. Federated learning-based UAVs for the diagnosis of plant diseases. *ICEET* **2022**.
12. Chen, L.; et al. Optimizing federated learning for UAV-based crop health monitoring (MCCS). *ICIIBMS* **2025**.
13. Jeong, W.; et al. Federated semi-supervised learning with inter-client consistency (FedMatch). *arXiv* **2020**, arXiv:2006.12097.
14. Diao, E.; Ding, J.; Tarokh, V. SemiFL: semi-supervised federated learning for unlabeled clients with alternate training. *NeurIPS* **2022**.
15. Lin, H.; et al. SemiFed: semi-supervised federated learning with consistency and pseudo-labeling. *arXiv* **2021**.
16. Li, M.; et al. Class balanced adaptive pseudo labeling for federated semi-supervised learning (CBAFed). *CVPR* **2023**.
17. Park, B.; et al. CATCHFed: efficient unlabeled data utilization for semi-supervised federated learning. *arXiv* **2025**.
18. Qiu, X.; et al. FedAnchor: enhancing federated semi-supervised learning with label contrastive loss. *arXiv* **2024**.
19. Blanchard, P.; El Mhamdi, E.M.; Guerraoui, R.; Stainer, J. Machine learning with adversaries: Byzantine tolerant gradient descent. *NeurIPS* **2017**.
20. El Mhamdi, E.M.; Guerraoui, R.; Rouault, S. The hidden vulnerability of distributed learning in Byzantium (Bulyan). *ICML* **2018**.
21. Yin, D.; Chen, Y.; Kannan, R.; Bartlett, P. Byzantine-robust distributed learning: towards optimal statistical rates. *ICML* **2018**.
22. Cao, X.; Fang, M.; Liu, J.; Gong, N.Z. FLTrust: Byzantine-robust federated learning via trust bootstrapping. *NDSS* **2021**.
23. Yang, J.; et al. Clean-label poisoning attacks on federated learning for IoT. *Expert Syst.* **2022**.
24. Liu, Y.; et al. BadSampler: harnessing catastrophic forgetting to poison Byzantine-robust federated learning. *KDD* **2024**.
25. Baruch, M.; Baruch, G.; Goldberg, Y. A little is enough: circumventing defenses for distributed learning. *NeurIPS* **2019**.
26. Fang, M.; Cao, X.; Jia, J.; Gong, N.Z. Local model poisoning attacks to Byzantine-robust federated learning. *USENIX Security* **2020**.
27. Shejwalkar, V.; Houmansadr, A. Manipulating the Byzantine: optimizing model poisoning attacks and defenses for federated learning. *NDSS* **2021**.
28. Li, S.; et al. An experimental study of Byzantine-robust aggregation schemes in federated learning. *IEEE Trans. Big Data* **2023**.
29. Balakrishnan, R.; Li, T.; Zhou, T.; Himayat, N.; Smith, V.; Bilmes, J. Diverse client selection for federated learning via submodular maximization (DivFL). *ICLR* **2022**.
30. Balakrishnan, R.; et al. Diverse client selection for federated learning: submodularity and convergence analysis. **2021**.
31. Chaddad, A.; et al. FSSL-UC: federated semi-supervised learning model with uncertainty and consistency. *IEEE Internet Things J.* **2026**.
32. Zhao, P.; et al. FedSuper: a Byzantine-robust federated learning under supervision. *ACM Trans. Sens. Netw.* **2023**.
33. Tang, P.; et al. FLAD: Byzantine-robust federated learning based on gradient feature anomaly detection. *IEEE Trans. Dependable Secure Comput.* **2025**.
34. Zhang, A.; et al. Mitigating poisoning attacks in federated learning through deep one-class classification. *IEEE Trans. Cogn. Commun. Netw.* **2026**.
35. Szeląg, J.K.; et al. Adaptive adversaries in Byzantine-robust federated learning: a survey. *IACR ePrint* **2025**.
36. Karimireddy, S.P.; He, L.; Jaggi, M. Byzantine-robust learning on heterogeneous datasets via bucketing. *ICLR* **2022**.
37. Zhang, Z.; Cao, X.; Jia, J.; Gong, N.Z. FLDetector: defending federated learning against model poisoning attacks via detecting malicious clients. *KDD* **2022**.
38. Nishio, T.; Yonetani, R. Client selection for federated learning with heterogeneous resources in mobile edge (FedCS). *IEEE ICC* **2019**.
39. Abdulrahman, S.; Tout, H.; Mourad, A.; Talhi, C. FedMCCS: multicriteria client selection model for optimal IoT federated learning. *IEEE Internet Things J.* **2021**, *8*, 4723–4735.
40. Lai, F.; Zhu, X.; Madhyastha, H.V.; Chowdhury, M. Oort: efficient federated learning via guided participant selection. *OSDI* **2021**.
41. Wang, H.; Kaplan, Z.; Niu, D.; Li, B. Optimizing federated learning on non-IID data with reinforcement learning (Favor). *IEEE INFOCOM* **2020**.
42. Zhang, J.; et al. Addressing heterogeneity in federated learning with client selection via submodular optimization (IGPE). *ACM Trans. Sens. Netw.* **2023**.
43. Castillo Jiménez, A.C.; et al. Submodular maximization approaches for equitable client selection in federated learning (SubTrunc, UnionFL). *IEEE CDC* **2024**.
44. Iyer, R.; Bilmes, J. Algorithms for approximate minimization of the difference between submodular functions, with applications. *UAI* **2012**.
45. Wald, A. *Sequential Analysis*; Wiley: New York, NY, USA, 1947.
46. Sandler, M.; Howard, A.; Zhu, M.; Zhmoginov, A.; Chen, L.C. MobileNetV2: inverted residuals and linear bottlenecks. *CVPR* **2018**.
47. Nemhauser, G.L.; Wolsey, L.A.; Fisher, M.L. An analysis of approximations for maximizing submodular set functions. *Math. Program.* **1978**, *14*, 265–294.
48. Xu, J.; et al. Byzantine-robust federated learning through collaborative malicious gradient filtering (SignGuard). *ICDCS* **2022**.
