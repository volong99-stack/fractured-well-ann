# Field calibration and prospective verification

**There were too few independent, gradable wells to calibrate the release gates. The frozen system missed the 90% prospective target.** It issued one interpretation across six noise-eligible wells. Its single issued regime was wrong. Its conductivity estimate was within a factor of two. This was also its highest-confidence result.

## Prospective result

After the freeze, seven previously unused vertical water-injection wells were nominated. A published pressure semilog period provided the reference regime for each. The model received one measurement file and one property set per well. The returns from the public MATLAB entry point were recorded before verification replays. Nothing was tuned after those calls.

| Measure | Numerator / denominator | Observed result |
|---|---:|---:|
| Passed the noise and application screens | 6 / 7 wells | 85.7% |
| Issued regime, among eligible wells | 1 / 6 | 16.7% |
| Issued regime, among all nominations | 1 / 7 | 14.3% |
| Correct regime among issued wells | 0 / 1 | 0% |
| Within twofold among issued, numerically gradable FCD estimates | 1 / 1 | 100% |
| Correct regime and within-twofold FCD jointly, among issued and gradable | 0 / 1 | 0% |
| Joint successes among six eligible wells | 0 / 6 | 0% |
| Top tier, root score at least 0.95, correct regime and FCD | 0 / 1 | 0% |
| Numerical FCD coverage among two eligible wells with published comparison values | 1 / 2 | 50% |

| Well | Effective noise (log10 dex) | Published reference | Operational outcome |
|---|---:|---|---|
| Emmons 207 | 0.01663 | Radial above 20 h; fitted FCD 999.9 | Abstained, inconsistent slope |
| North Robertson 3294 | 0.01089 | Radial above 250 h | Abstained, observed span 0.128 decades |
| Southwest Garza 203 | 0.00530 | Radial above 10 h; FCD 5 | **Issued bilinear; FCD 2.589891** |
| East Penwell 2104 | 0.00921 | Radial above 20 h | Abstained, residual or derivative mismatch |
| Southwest Garza 5408 | 0.00824 | Radial over 2–12 h | Abstained, indecisive cascade |
| East Penwell 1206 | 0.00563 | Semilog radial over 0.4–2.5 h | Abstained, inconsistent slope |
| East Penwell 2403 | 0.02083 | August bottomhole test, late radial | Excluded by noise before network inference |

Southwest Garza 203 had root score 0.999951 and log-pressure slope 0.24572. The printed pressure interval resembled the bilinear model closely enough to pass the residual and derivative checks. The authors' semilog pressure analysis places it in radial flow. Its issued FCD differed from the published 5 by a factor of 1.931. A close FCD alone did not make the interpretation correct. With one issued well, the one-sided exact 95% lower bounds are 0% for regime and joint correctness, and 5% for FCD-only agreement. No 90% field-accuracy claim is supported.

## Development and readiness

Five newly retained development wells were distinct from the three design wells. The following table also gives the final operational policy comparison. The calibration branch stopped at the readiness decision. “Retained original” therefore means applying the frozen Phase 2 gate, with the source, fluid-time and native-noise checks at the user interface.

| Development record | Native sigma | Original field decision | Calibration disposition |
|---|---:|---|---|
| North Robertson 905 | 0.00877 | Candidate storage, fit fails | Retained original; unresolved |
| North Robertson 2703 | 0.02330 | Excluded by noise | Retained exclusion |
| Gas case 1 | 0.01894 | Unverified mapping from gas pseudotime to elapsed shut-in hours | Scope refusal |
| Gas case 2 | 0.01534 | Formation-linear candidate, fit fails | Retained original; unresolved |
| Wei / Escobar dual-porosity case | 0.04430 | Excluded by noise; model also has dual porosity | Retained exclusion |

Both in-scope wells abstained, including both with root scores above 0.95. Regime, FCD and joint precision among issued development wells are undefined. The gas buildup supplied FCD 11.9 and describes both bilinear and linear flow; the paper does not assign a single regime to the whole trace. Both North Robertson analyses fix the high-conductivity stem at 1000. They provide no independent finite FCD measurement.

### Accuracy versus coverage

Sixteen development policies crossed residual floors 0.025/0.035 dex, slope/derivative tolerance multipliers 1/1.25, minimum spans 0.25/0.50 decades, and noise ceilings 0.01/0.02 dex; a common original operating point is 0.025, 1, 0.25, 0.02. The FL-equivalence veto, parameter bounds, sensitivity and no-partner rules remained active. Every policy had 0/2 eligible wells issued; at the 0.01 ceiling only one of the two passed that proposed noise gate. All resulted in 0% coverage and undefined issued accuracy. The per-well file contains 80 rows, including explicit refusals for the three out-of-range or out-of-scope wells. Each record stayed with its physical well; there was no fitted leave-one-well-out estimate. The prospective study subsequently used the original operating point, without selecting among grid alternatives.

At least 29 independent issued and gradable wells with zero failures would be needed for a one-sided 95% exact binomial lower bound of at least 90%. With all successes, the bound is 0.05 raised to the power 1/n. One or more failures require more wells, and different windows of a well do not increase n. A comparable bound for a high-confidence tier would require sufficient independently issued wells in that tier. A corpus that can calibrate the gates needs explicit time-resolved reference regimes, independently constrained fracture and formation properties, several well settings, and observations for the four other regimes. The finite-development data here cannot select an improved operating point.

## Design-seen cases and user verification

All five earlier windows from Cinco-Ley A, Cinco-Ley C and the Lee/Gringarten example reproduced their archived routed classes, abstention reasons, root scores and noise estimates. Well A's published bilinear segment abstained at routing; its transition failed the fit. In Well C, the whole test failed the fit and the six-point late interval failed the span check. The Lee example failed the fit. Well A's separate early storage interval had sigma 0.05108 and was screened before inference. Its full curve's aggregate estimate of 0.01878 cannot override that local exclusion. The worked examples additionally verify that missing physical properties are named before inference.

## Limitations

- Noise exceeded 0.02 dex for development NRU2703 (0.02330), the Wei/Escobar case (0.04430), the design control Well A storage (0.05108), and prospective EP2403 (0.02083). They have no scored model call. The estimate measures variability and reading precision in the available publication trace. Merged marks, publication smoothing, digitization and original gauge bandwidth limit its interpretation.
- All seven prospective windows were author-identified late radial intervals on single-phase water injection falloffs. A modern producer's full record, oil/gas buildup, manual interval selection, four other regimes and blinded transition finding are separate validation questions. Seven wells came from one publication, in four named units. The NRU test also shares a field with development, while two pairs share fields within the prospective set. Individual windows are not independent replicates.
- Five prospective cases use a high-conductivity limiting type curve. They do not give discriminating numeric targets. Emmons supplies a high-conductivity fitted value that is also weakly identified; the one finite, clearly differentiated issued comparison is SWG203. The fitted time scale uses published k and xf. This is conditional inference using an interpretation-dependent scale.
- The registry covers public sources located and inspected through December 3, 2026. Undigitized exhibits, unindexed wells, unreported properties and blocked materials leave open the possibility of additional eligible records. State regulator portals and public government injection/DFIT series rarely supply a matching conversion and interpretation together.
- References are interpretation benchmarks. They have model and measurement uncertainty. A neural root score of 0.999951 accompanies a known regime error here.

The public source-by-source ledger, numeric inputs, filed predictions and separate prospective nomination are indexed in the verification guide.
