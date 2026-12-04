# Artificial Neural Networks for Flow-Regime Identification and Fracture Conductivity Estimation in Vertically Fractured Wells: Verification of a 2015 System, a Rebuilt Estimator, and a Field-Data Evaluation

**Long Thanh Vo**
*Directed research originally conducted at the University of Southern California (2015); verification, rebuild, and field evaluation completed December 2026.*

---

## Abstract

A 2015 study trained a cascade of back-propagation neural networks (BPNNs) on synthetic pressure-transient patterns generated from the Cinco-Ley analytical model, to identify the flow regime of a vertically fractured well (bilinear, early linear, formation linear, or pseudo-radial flow, with or without wellbore storage) and to estimate the dimensionless fracture conductivity, FCD. This paper reports three things. First, the 2015 system was re-executed in its original environment (MATLAB R2016a, the author's own code and weights): it is accurate and reproducible — every published table entry was recovered to within 0.0022, and a fresh 200-pattern cascade test was classified 200/200. Second, the estimator was rebuilt and extended: a dedicated FCD regressor, a formal identifiability analysis, window augmentation, a pressure-plus-derivative input, and a hybrid stage in which the network's estimate seeds a genetic-algorithm / least-absolute-value fit. On synthetic examinations the rebuild is far stronger than the 2015 system (regime classification 34.27% → 92.22%; FCD seed within a factor of two of truth, 63.62% → 82.43%). Third — and this is the result the paper is organized around — the systems were graded against published interpretations of real well tests. There, accuracy is weak and is reported without adjustment: the frozen strict system issued exactly one field call in a one-shot prospective test and its regime was wrong; across eight cleanly graded single-regime field records, the network's top-ranked regime was correct once and its top two were correct six times; a forward-fit ranking performed worse (0/8 and 5/8). Synthetic accuracy did not transfer to field accuracy, and this paper treats that transfer failure — its measurement and its causes — as the primary finding. The work concludes with an advisory operating mode, motivated directly by the field evidence, in which the system presents ranked candidate regimes with the evidence for and against each, and a human analyst makes the identification. A segmented mapper that describes each record portion by portion was also built and graded under the same protocol: it improved the field point estimate over the frozen system (28.4% vs 11.1% of graded log-time span) without establishing the improvement, failed its predeclared advancement criterion, and was not promoted — while forward fitting on human-selected windows achieved the program's best field score (70.2%), identifying where the missing information actually resides.

---

## 1. Introduction

Pressure-transient analysis of a vertically fractured well proceeds in two steps: identify which flow regimes the test exhibits, then estimate the parameters those regimes expose — principally the dimensionless fracture conductivity, FCD. The regimes have characteristic signatures (quarter-slope for bilinear flow, half-slope for linear flow, a stabilized derivative for pseudo-radial flow), but real tests are short, noisy, and frequently show only fragments of the ideal sequence.

The 2015 study asked whether a neural network could perform the identification step directly from the pressure pattern, and supply an FCD estimate good enough to seed a classical curve fit. Networks were trained entirely on synthetic patterns: Cinco-Ley model responses with Monte-Carlo-sampled parameters, presented as interleaved time–pressure vectors. The study reported high classification accuracy on held-out synthetic patterns, and was candid about one weak network (BPNN7) in its verification tables.

Two questions were left open in 2015, and they are the questions of this paper:

1. **Is the published work reproducible?** (Section 2)
2. **Does synthetic accuracy become field accuracy?** (Sections 4–6)

The second question governs the paper. Synthetic data is only as good as its application: a model that classifies synthetic patterns at 92% but cannot identify the regime of a real buildup has demonstrated something about its training set, not about wells. Accordingly, every synthetic result in this paper is reported together with the corresponding field result, and conclusions are drawn from the field results.

## 2. Verification of the 2015 system

The original code, trained weights, and data were re-executed in MATLAB R2016a on the author's machine, using the paper's own verification scripts.

- **All published values reproduce.** Every row of the paper's Tables 5–7 was recovered to within 0.0022 of the printed value.
- **A fresh cascade test is decisive.** Two hundred newly generated patterns passed through the full network cascade were classified 200/200.
- **The admitted weakness is an artifact of the verification script, not the network.** The paper reported BPNN7 scoring 0.7024 on formation-linear and 0.2953 on bilinear patterns. Re-running the paper's own verification script reproduces those exact numbers. Inspection showed the weakness lies in how that script constructs its input vectors, not in the trained weights (the July 11, 2015 weight file, trained on 2,011 patterns). The network itself was misjudged by its own test harness — a caution that applies to several results later in this paper, in both directions.

**Conclusion of verification:** the 2015 paper is accurate as published, and its synthetic claims are reproducible. Nothing in the remainder of this paper revises the 2015 synthetic results; what it revises is what those results were taken to imply about real wells.

## 3. The rebuilt estimator

### 3.1 An FCD regressor and the identifiability ceiling

The 2015 system identified regimes; FCD estimation was indirect. A dedicated regressor (100-50-1, trained on 33,000 noiseless synthetic patterns) was built to estimate log₁₀ FCD directly. On held-out synthetic patterns: median absolute error 0.183 dex; 63.62% of estimates within a factor of two of truth; 97.85% within a factor of ten. Under realistic gauge noise (σ = 0.01, i.e. ~1% of signal — the benchmark adopted for this project, with σ = 0.02 as the scored ceiling), performance was essentially unchanged (63.53% within 2×): the estimator is noise-robust at field-realistic levels.

An identifiability analysis then established what no estimator can exceed, because the information is absent from the data:

- Bilinear-flow amplitude scales as 1/√FCD — FCD is recoverable from bilinear data.
- Early linear flow exposes only the combination √(NFD)/FCD, not FCD separately.
- Bilinear flow with wellbore storage exposes only a storage combination.
- Formation linear flow carries **zero** FCD information.

These are properties of the physics, not of any network, and they bound every method — including the classical fits the field results are graded against.

### 3.2 Phase 2 rebuild

The estimator was rebuilt from scratch with four changes: (i) **window augmentation** — training on sub-windows of patterns, not only complete patterns, doubling the corpus to 36,000 training / 4,800 validation / 6,000 examination patterns; (ii) one fixed, documented **time-mapping convention** for short windows (the 2015 paper left this undefined, which Section 5 shows is consequential); (iii) a **two-channel input** — pressure and Bourdet derivative; and (iv) the **hybrid stage** the 2015 work had proposed but not implemented: the network's FCD estimate seeds a genetic-algorithm / least-absolute-value forward fit, with physics vetoes and an explicit "unresolved" verdict replacing forced answers.

On the locked synthetic examination, classification of the correct regime rose from 34.27% (the frozen 2015-style pipeline under the same windowed protocol) to **92.22%**, and FCD seeds within a factor of two rose from 63.62% to **82.43%**. On fresh windowed benchmarks the rebuilt system scored ~79–83% where the old pipeline scored ~18.6%.

These are strong synthetic results. Section 5 reports what they were worth in the field.

## 4. Field evaluation protocol

Field grading used published interpretations of real well tests as the reference standard: the original authors' published regime identifications and FCD values for each record (Cinco-Ley & Samaniego's published cases; a published West Texas waterflood study; and other public records meeting a three-part evidence standard). The protocol was deliberately strict:

- Networks and gate thresholds were **frozen** before the prospective test; the gate layer could be calibrated only on a development corpus split by well, never on test wells.
- The prospective test was **one-shot**: seven untouched fractured water-injection wells, six eligible, no re-runs.
- The pre-registered target was that **issued** results be ≥ 90% correct on held-out wells; abstention was the accepted price of accuracy.
- After the frozen runs, the frozen runner was also executed on eleven further corpus records, and the network's full root-score ranking ("pointing") was extracted for all eighteen field records, so that ranking quality — not only issued calls — could be graded.

The development corpus proved too small to calibrate the gates (five retained cases, two eligible; sixteen candidate gate policies issued on neither), so the gates were frozen uncalibrated, exactly as delivered. That decision is part of the record: the corpus, not the method, set the limit.

## 5. Real-data results

This section is the paper's center. All grades are against the original authors' published interpretations of the same tests.

### 5.1 Preliminary real-data runs

Before the formal evaluation, the frozen networks were run on published buildups. Well A (bilinear): network FCD 11.32 against a published 15.9 — while a conventional quarter-slope fit on the same eight points returns 15.9003, matching the published value essentially exactly. Well C: full-window FCD 8.05 against a published 6.283 (1.28×). Well C restricted to its last six points: FCD 0.0381 against 6.283 — wrong by a factor of ~165. The same Well A pressures, under the two time-mapping conventions the 2015 paper left undefined, yield FCD 11.32 or 0.000615. A method whose answer moves by four orders of magnitude with an undocumented preprocessing choice has not estimated anything on that record.

### 5.2 The prospective test

Of six eligible untouched wells, the frozen system issued **one** call: Southwest Garza 203, identified as bilinear with root score 0.999951 — a maximally confident answer. The published interpretation is **radial**. The regime call was wrong; the accompanying FCD (2.59 against a published 5) was within a factor of two of a value attached to the wrong regime. The pre-registered 90% accuracy target was **missed**, and with one issued call, field accuracy is **unestablished** — not low, unmeasured, which for a method intended to issue calls is the more damning verdict.

### 5.3 The Phase 2 field examination

On its five field windows, the rebuilt system returned **UNRESOLVED on all five** and issued nothing. Under the protocol this is scored as the gates working as designed (abstention over error), and it is also true that a system which never answers has no field accuracy at all. Both statements belong in the record; the second is the one that matters for application.

### 5.4 Pointing: what the network actually leans toward

Because the strict system abstains, its ranking was graded directly. On the eight cleanly graded single-regime records (of eighteen total: ten carry a single-regime reference, five are mixed-regime, two are ungradable, one is outside the model's physics):

| Ranking method | Top-1 correct | Top-2 correct |
|---|---|---|
| Network root scores (frozen) | 1 / 8 | 6 / 8 |
| Forward-fit residuals | 0 / 8 | 5 / 8 |
| Leave-one-well-out blend (exploratory) | 1 / 8 | 6 / 8 |

On all ten labeled records the pattern is the same (network 1/10 and 6/10; fits 0/10 and 5/10). Two findings follow. First, the network's shortlist is genuinely informative — the published regime is in its top two three times out of four — while its single best answer is unreliable. Second, the plausible remedy "rank by fit quality instead of network score" **fails on field data**: forward-fit ranking is worse, even though on synthetic windows it slightly beats the network (at 0.02 dex noise: fits 5,548 top-one of 6,000 vs the network's 5,502). Southwest Garza 203 shows why: the wrong bilinear model fits that record with a residual of 0.00402 dex against 0.07781 dex for the published radial class — the data fragment genuinely resembles bilinear flow more than the regime its publisher identified. Where the FCD was issued on field records at all, it ran 1.3–1.9× from the published values.

The network's confidence, throughout, measures resemblance to its training patterns — not correctness. Its most confident field answer (0.999951) was its wrong one.

## 6. Synthetic accuracy and its transfer

Placed side by side, the transfer record is:

| Measure | Synthetic | Field |
|---|---|---|
| Regime classification (rebuilt system) | 92.22% | Top-1: 1/8; issued calls: 0/1 |
| FCD within 2× | 82.43% (seed) | ~within 2× when issued, attached to a wrong regime in the one issued case |
| Fit-based ranking vs network ranking | Fits slightly better | Fits worse (0/8 vs 1/8 top-1) |

Nothing in the synthetic program was wasted: it verified the 2015 claims, produced the identifiability ceiling, and built an estimator whose shortlist demonstrably contains the right answer. But as a predictor of field performance, synthetic accuracy failed in both directions — overstating the strict system's readiness, and reversing the ranking of the two ranking methods. The causes are identifiable:

1. **Training distribution.** The networks learned clean, complete, single-regime patterns. Field records are short fragments, frequently mixed-regime within one window, while the classifier must emit one label.
2. **The bilinear attractor.** Truncated radial data, seen through a short window, presents a quarter-slope-like fragment; bilinear is where incomplete radial records land.
3. **Physics outside the model.** Dual-porosity behavior (one corpus record) and injection falloffs are not in the Cinco-Ley single-fracture model the patterns were drawn from.
4. **Undefined conventions.** The 2015 paper never fixed how a short real window maps onto pattern time; Section 5.1 shows the cost.
5. **The identifiability ceiling.** Some records cannot yield FCD or a unique regime from the data they contain, for any method (Section 3.1).

## 7. The advisory mode

The field evidence supports one redesign, which has been implemented and is reported here as the work's constructive result. The frozen strict tier is unchanged — it still abstains rather than guess. Beside it, an **advisory mode** presents, for each record: the ranked candidate regimes under both rankings (network score and forward-fit residual), the pressure and derivative slopes, the per-candidate fit residuals, and the original strict verdict — labeled ADVISORY, for a human analyst to verify. This is a return to the 2015 design's original intent (network proposes, classical fit and analyst dispose), instrumented with what the field evaluation taught: show the shortlist, because the shortlist is what's reliable (6/8), and show the evidence, because the top entry is not (1/8). No recalibration of the strict gates earned promotion on the field records, and none was adopted.

A further redesign — a network trained on segmented patterns, with overlapping segments stitched into a beginning-to-end regime map per record, so that mixed-regime records are described portion by portion instead of forced into one label — was specified from cause (1) above and has since been built and graded by the same protocol. Section 8 reports its results.

## 8. Segmented mapping (Phase 5), and why the segments resist determination

### 8.1 The segmented mapper and its grading

The segmented system was built as designed: a small network learns local regimes from labeled segments of synthetic regime sequences; overlapping windows at several lengths and offsets vote on each native time interval; a boundary classifier estimates changes; learned transition frequencies constrain the stitched proposal; each proposed segment is then fit-verified against all five candidate families in pressure and derivative, with bilinear flow required to show a sustained quarter slope in both channels. The output is a continuous first-to-last regime map per record, with ambiguity sets, unresolved gaps, and outside-model verdicts. Grading withheld each physical well, all its crops, and all its synthetic descendants from training and calibration. Advancement was predeclared to require a positive lower confidence bound against the frozen system on **both** the field records and a fresh synthetic bench.

Results, on ten labeled windows over nine held-out field wells (span-weighted within well, wells equally weighted) and 100 fresh synthetic parents:

| Method | Field span correctly labeled | Synthetic span correctly labeled |
|---|---|---|
| Frozen release, strictly issued label | 0.0% (0.0–0.0) | 7.3% (3.1–11.9) |
| Frozen network pointing | 11.1% (0.0–33.3) | 29.3% (22.6–35.8) |
| Segmented network, overlap + stitch (pre-verification) | 35.8% (17.0–56.7) | 67.6% (61.3–73.4) |
| Assembled, fit-verified map | 28.4% (0.0–56.8) | 17.4% (11.6–23.6) |
| Whole-record forward fit (window pre-selected) | **70.2% (40.4–92.4)** | 37.4% (29.9–44.8) |

The paired field improvement of the assembled map over frozen pointing was +17.3 points, with interval −22.2 to +51.9 — a lead, not an established improvement. The paired synthetic difference was −11.9 points (−20.0 to −3.5), an established regression. The predeclared criterion therefore **failed**, and the published matcher remains the release. On 60 mixed synthetic parents, the segmented network localized 54 of 91 regime boundaries at a median error of 0.077 log-time decades; after fit verification, 2 boundaries survived, and no complete mixed sequence was recovered (0/60).

**Worked examples.** (i) *Well A, complete record (43 readings):* the published sequence is seven storage readings, eight bilinear readings, then 28 transition readings. The assembled map was unresolved throughout and missed both published transition brackets (at log₁₀ tD −4.307 to −4.190 and −3.521 to −3.433); on the isolated storage crop it called pseudoradial firmly, and wrongly. (ii) *Well C:* the published pseudoradial segment (the last six readings) stayed unresolved both in the full record and in the isolated crop. (iii) *Southwest Garza 203:* the assembled map led with pseudoradial on all 13 native intervals, retaining bilinear in every ambiguity set — the record on which the frozen strict system had issued its confident, wrong bilinear call is now pointed correctly, with its ambiguity visible. (iv) *North Robertson 905:* the map ended with an ambiguous pseudoradial lead and never recovered the early storage regime. Figure 1 shows these maps; Figure 2 shows the underlying field records normalized to a common box.

![Figure 1. Assembled dense regime maps for four field records. Bottom band: the mapper's lead (hatching marks ambiguity); thin upper band: the published interval.](field_examples.png)

![Figure 2. All field records in the evaluation corpus, normalized per record (time and pressure each rescaled to 0–1). The curves are near-identical smooth traces; regime information is carried by small slope differences along each curve.](normalized_data.png)

### 8.2 Why the time segments cannot be determined from field data

The Phase 5 results localize the difficulty precisely: proposing segments is feasible (54 of 91 boundaries found on synthetic records), but *verifying* them against field data almost never succeeds (2 of 91 survived). This is not primarily an algorithmic shortcoming. Five properties of the field data make segmentation underdetermined:

1. **Regimes blend; they do not break.** Flow transitions are gradual — in Well A's record, 28 of 43 readings are transition readings. The published boundaries are an interpreter's convention drawn on a smooth curve; there is no edge in the data to detect.
2. **Slope differences are small against noise and span.** A regime is a slope (quarter, half, unit, stabilized derivative). Over the short span a real segment occupies — sometimes a third of a decade and a handful of points — these slopes are statistically indistinguishable from curvature due to other causes. Figure 2 makes the point visually: normalized, every record is the same smooth rising trace.
3. **The derivative is largely absent.** Regime identification lives in the pressure derivative, but most published field records provide no raw gauge derivative; it must be estimated from sparse pressure points, and the estimation error exceeds the slope differences being sought.
4. **The early record is masked, and the time axis is circular.** Wellbore storage distorts exactly the segment where the first regime sits (both North Robertson records lost their storage lead this way). Converting to dimensionless time requires the parameters the identification is meant to deliver — the same circularity behind the ~165× error on Well C's last six points in Section 5.1.
5. **Distinct physics produces the same curve.** The identifiability results of Section 3.1 are the formal version: over a short window, different regime–parameter combinations generate nearly identical responses. Where two explanations fit the same points equally well, the choice between them is not in the data, for any method.

### 8.3 Why a human pick works

The best field number in this entire program belongs to the whole-record forward fit — **70.2%** of graded span — obtained when the window had already been selected by the published interpreter. This is not an accident of that benchmark. A human interpreter does not select a window from the pressure curve alone: they bring the completion, the geology, the rate history, the test procedure, and which regimes are plausible in that formation — information that never enters the data file. The machine receives some dozens of numbers; the analyst receives the numbers plus the physical situation, and on an underdetermined problem the outside information is most of the answer. There is also a structural reason: autonomous mapping is a search over all segmentations, which is the underdetermined step; once a human fixes the window, the remaining problem — fit this interval, corroborate the slope, estimate the parameters — is determined, and computation excels at it.

The advisory mode of Section 7 is therefore not a fallback position. It is the allocation of each half of the problem to the side that holds the information to solve it: the system searches broadly and computes exactly; the human supplies the context that makes the identification decidable. Phase 5's numbers are the quantitative evidence for that division.

## 9. Phase 6: a characterization-matched test of the theory itself

Sections 5–8 grade the machine against the field. Phase 6 asks the prior question: **is the theory correct — and for which reservoirs?** The Cinco-Ley model assumes a single vertical planar finite-conductivity fracture, fully penetrating a homogeneous, isotropic, single-porosity formation; single-phase, slightly compressible flow; Darcy flow throughout; constant fracture conductivity; and an infinite-acting reservoir over the test. A field test of the theory is therefore only meaningful on wells whose characterization satisfies those assumptions. The specification was fixed in writing before any run:

1. Single vertical planar fracture (one treatment; no network or stimulated volume; no horizontal well).
2. Single-porosity, homogeneous formation, supported by logs or core (no natural fractures or vugs).
3. Single-phase flow (gas only with a stated pseudopressure basis).
4. Constant-rate test, or constant-pressure test on a published reciprocal-rate basis.
5. Wellbore storage absent, corrected, or confined to a documented early interval.
6. The original authors' published interpretation as the grading standard.
7. A tabulated numerical series (or plots digitizable at stated precision).

Twenty-six published candidates were screened blind, before any model output was opened. **One was admitted (3.85%).** Four were excluded on positive contrary evidence — including a canonical application of the theory's own type curves, whose published raw data show both sandface rate and pressure varying through the test, failing the boundary-condition criterion — and twenty-one lacked enough published characterization evidence for admission. The published literature, it turns out, almost never documents the properties the theory requires: the theory's domain is not only narrow, it is largely *unverifiable* from the record that exists.

The single admitted record is the Agarwal, Carter & Pollock (1979) massive-hydraulic-fracture gas well, republished with full tables by Escobar et al. (2021): seven reciprocal-rate readings from 480 to 7,200 hours, interpreted in 2021 as bilinear flow throughout, with a historical type-curve match of FCD ≈ 50 and xf = 727 ft (the 1979 paper issued no explicit regime call). Graded against the 2021 interpretation, the frozen systems missed as they did on the unscreened corpus: strict issued nothing; network and fit rankings placed bilinear third (FL > PR > BL and PR > FL > BL); the segmented mapper kept bilinear in its ambiguity set across the full span but never led with it.

The decisive observation, however, concerns the data rather than the matchers. The measured reciprocal-rate slope of the seven published points is **0.433**, not the 0.25 that bilinear flow predicts; an ideal constant-pressure calculation at FCD 50 places the 5% departure from classic bilinear behavior at about **12.4 hours**, while the first published measurement is at **480 hours**. The well's bilinear window had closed long before sampling began; the published series is transitional throughout, and its famous label is an interpretation laid over data that never exhibits the named regime in clean form.

**Verdict.** On the one certifiable home-field case, leading recovery did not approach synthetic accuracy — and one late-sampled reciprocal-rate record can neither validate nor falsify the Cinco-Ley theory. What Phase 6 establishes is the reason no verdict has ever been available: the regimes the theory predicts live in an early-time window that published field tests essentially never sample, in reservoirs whose characterization is essentially never documented. The theory's domain is real but unobserved. A test that would settle the question is now fully specified — a characterization-matched well, sampled from the first hours, with its derivative recorded — and until such a test exists, claims for or against the theory's field validity exceed the evidence. The machine, throughout, was a faithful interpreter of the physics it was given; the recurring field mismatch is the distance between that physics and the wells, compounded by measurements that begin after the physics has finished speaking.

## 10. Conclusions

1. The 2015 system is reproducible and its published synthetic results are exact; its one reported weakness was an artifact of its own verification script.
2. The rebuilt estimator is far stronger on synthetic examinations (92.22% classification; 82.43% of FCD seeds within 2×), and an identifiability analysis bounds what any estimator can recover from each regime.
3. **On real data, accuracy is the weak point and is stated plainly:** one issued prospective call, regime wrong; pointing top-1 of 1/8 and top-2 of 6/8 on graded records; FCD 1.3–1.9× from published values when issued. The 90% field target was missed and field accuracy remains unestablished.
4. Synthetic accuracy did not predict field accuracy, in either direction. Synthetic data is only as good as its application, and its application must be measured on real wells against independent published interpretations — as done here — before any synthetic percentage is quoted as capability.
5. The defensible product of this work is the advisory mode: ranked candidates with their evidence, a frozen strict tier that abstains, and a human making the identification.
6. Segment-based learning was built and graded (Section 8). Its stitched map improved the field point estimate over frozen pointing (28.4% vs 11.1% of graded span) without establishing the improvement, regressed on synthetic records, and failed the predeclared advancement criterion; the published matcher remains the release. The binding constraint is the field data itself: gradual transitions, missing derivatives, storage masking, and proven identifiability limits leave the segmentation underdetermined. The strongest field result in the program — a 70.2% span score — belongs to forward fitting on human-selected windows, which is the quantitative case for the advisory division of labor: the system points, the human verifies.
7. A characterization-matched test of the theory itself (Section 9) screened twenty-six published candidates against the model's own assumptions and admitted one (3.85%). On that record the frozen systems again missed the leading call — and the published data itself never exhibits the regime it is labeled with (measured slope 0.433 against the bilinear 0.25; the bilinear window theoretically closed by ~12 hours, the first sample at 480 hours). The theory is therefore neither validated nor falsified by the field record: its domain is real but unobserved, because published tests do not sample the early window where its regimes live and do not document the characterization it requires. The correct summary of the entire program is conditional: the machine is an accurate interpreter of Cinco-Ley physics, and that accuracy is real exactly where — and only where — a reservoir satisfies the characterization in Section 9.

## Data and code availability

The 2015 paper, the verification record, the frozen Phase 3 system, and the Phase 4 advisory package are published at **github.com/volong99-stack/fractured-well-ann** (code under MIT; paper and data under CC-BY-4.0). The Phase 4 research package manifest SHA-256 is 964b721bfb816786a312cbaf7b889047376d9a0278927848770bae8255a4b548. The Phase 5 segmented-mapping package (mapper, 19 dense field maps, 100 synthetic maps, per-candidate residuals, calibration tables, and both verification drivers) is archived with SHA-256 05f60f7c446dc405d9e8129b7168eb5009f0d2d5e920505503c7ea6821ee831b; a fresh rebuild reproduced all 69 result files byte for byte, and the frozen benchmark verdicts were independently verified in native MATLAB. The Phase 6 package (seven-criterion screening ledger for 26 candidates, the admitted record's locked conversion and grades, and the supplementary timing calculation) is archived with SHA-256 481e265708deba02e028c4ace81659135780a2954890ba3755a2dc747df84187. Field records are graded against their original authors' published interpretations, with provenance recorded in the repository's corpus documentation.

---

*Author's note (Dec 3, 2026): This consolidated paper supersedes the Phase 2 manuscript. It reports the field results as measured, including where they contradict the synthetic results and this project's own targets. The misses are the findings.*
