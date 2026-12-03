# Fractured-well flow regimes and dimensionless fracture conductivity

**The prospective field test missed the 90% accuracy target.** One of six noise-eligible wells received a result. It had the wrong regime and an FCD within a factor of two. The paper and field report explain the result and the coverage. This research implementation is for a vertical, single-fracture pressure transient with a supported fluid and time convention.

## Run a well

In base MATLAB R2016a, open this directory as the current folder.

```matlab
addpath('code')
a = fcd_run('examples/well_a.csv','examples/well_a.properties','well_a_result.png');
c = fcd_run('examples/well_c.csv','examples/well_c.properties','well_c_result.png');
```

The return value is a structure per window. It contains the root score vector in BL, EL, WBS, PR, FL order, the ten pair labels and specialist scores, routing text, the effective native noise (sigma), the controlling screenSigma, the gate reason, and any released FCD or identifiable combination. A class can issue while its numerical FCD is withheld. A formation-linear result has no identifiable FCD. The root score is a neural classifier output. The PNG plots observations and identifies issued or unresolved intervals. Read window names and reasons on the console. Omit the third argument for an on-screen figure.

### Input contract

Start with examples/template.csv and examples/template.properties. Data can be comma-separated, tab-separated or whitespace-delimited text with a header and one measurement per row. Required columns are time and pressure. Optional reading_floor_dex is a per-point log10 pressure-reading uncertainty; a missing uncertainty column contributes zero to the reading floor. This does not turn off the observed residual noise estimate. Optional positive integer window_id defines supplied segments for full records. A zero ID belongs only to the aggregate. Times must be distinct and nonnegative. A zero-time baseline is retained in the input and omitted from log calculations. Three positive observations are the minimum for a noise estimate. More observations and wider spans may be needed to issue.

The property file has one key=value per line; # starts a comment line. Headers and keys are case-sensitive. Numeric reservoir and fluid values must be positive. The operator declares mode, layout, scope and time_basis. Partial uses the whole supplied window. Full gives an aggregate and supplied window IDs, or disjoint observed-time decade bands anchored at the first time. This deterministic partition is exploratory. It is not a learned transition detector. A noisy evaluated segment prevents the aggregate from overriding it.

| Mode | Pressure column and required properties |
|---|---|
| oil_delta | Positive liquid pressure change in psi. Supply k_md, h_ft, q (STB/d), B_rb_stb, mu_cp, phi (fraction), ct_psi, rw_ft, xf_ft and time_constant. This liquid formula can also use reported single-phase water properties for an injection pressure drop. |
| oil_buildup or oil_drawdown | Absolute liquid pressure in psi, with all the oil_delta keys plus pressure_origin_psi. Buildup uses current minus origin; drawdown uses origin minus current. No pressure origin is inferred. |
| gas_delta_m | Positive gas pseudopressure rise in psi²/cp. Supply the same physical keys with q in Mscf/d, B_rb_stb=not_applicable_gas and temperature_R. A raw gas pressure cannot be used as pseudopressure. |
| published_scaling | Measured positive change with explicit tD_per_hour, pD_per_signal, signal_unit and scaling_source. Use a fully documented, independently reproducible conversion. This mode supports the Well A publication, whose radius was unreported. |
| dimensionless | Provide positive linear tD and pD directly with time_basis=dimensionless and a documented upstream conversion. Logarithms must not be supplied as input values. |

Use time_basis=elapsed_hours for physical field inputs; source-specific gas_pseudotime_hours produces a scope refusal. Supported scope=single_vertical. Known dual_porosity, multiple_fractures or unsupported scope produces a refusal. Use 0.0002637 for the field-unit time constant in the cited Cinco procedure and the supplied Banthia cases; Lee used 0.000264. Physical mode enforces a supplied radius as complete well metadata; half-length, not radius, is the specified dimensionless time scale. A source-scale file supplies its explicit conversion factors instead. Missing keys halt execution and are listed. Independently measured partners require partner_type=NFD or CDF, partner_value and partner_source. Missing partners leave early-linear or storage FCD unresolved while a supported combination can issue.

## VERIFY

1. Use a clean local copy with the checked-in bytes preserved. Start base MATLAB R2016a in the project root. MATLAB's bundled JVM is used for SHA-256. No external program, toolbox, network connection or account is required by the driver.
2. Run `resultsFolder = verify_release`. The driver checks every listed file before inference, runs the A/C examples and missing-property test, replays every development and prospective case through the public runner, recomputes noise from the native observations, and checks the archived results.
3. The same driver reruns the 16-policy development table, replays the 2015 comparison inputs and the Phase 1 frozen noise ladder, regenerates 36,000/4,800/6,000 Phase 2 curves, retrains the two networks with the saved seeds, evaluates both exam gate versions, and independently checks their metrics. Generated files go to the displayed temporary directory.
4. The final line reports PASS. In field_counts.csv expect 7 nominated, 6 eligible, 1 issued, 0 correct regimes, 1 within-twofold FCD and 0 jointly correct. Well A's early segment is excluded. Its next two segments abstain; Well C's whole interval and late segment both abstain. More detailed expected outputs and evidentiary limitations are in REVIEW.md.
5. The first prospective result is the filed record. Replaying it verifies reproducibility. It does not increase the independent validation sample. Any additional independent review is dated and placed in reviews/ with its examined manifest digest.

The article is in paper/Manuscript.pdf and the complete field report is in results/field_report.md. Published by the author at github.com/volong99-stack/fractured-well-ann; licensing is described in LICENSING.md.
