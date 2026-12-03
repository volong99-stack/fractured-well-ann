# Independent verification

PASS. MATLAB 9.0.0.341360 (R2016a). Checked all 90 split-by-class-by-band counts. The saved dataset has 36,000 training, 4,800 validation and 6,000 exam parents.

Reaggregated every displayed synthetic metric for both gate versions from 60,000 prediction rows (3456 metric cells, including missing cells). Largest finite difference 4.9489e-12. Percent units are percentage points. Missing-value patterns matched exactly.

Reconstructed both network passes, raw Bourdet features and threshold routing independently on 130 saved cases spanning all five synthetic conditions. Maximum seed difference 2.2959e-13 log10 FCD. Root and routed labels matched on every sampled case.

Reconstructed all five field routing decisions and vetoes from native observations. Independent scalar Stehfest/closed-form fitting (fminbnd, no GA or lookup table) agreed in minimum mean absolute residual to 1.8563e-07 dex. Field reason codes: [1 5 5 3 5]. The C last-six span failed the 0.25-decade support rule. No field FCD was issued. Storage remained above the 0.02 noise ceiling.

Confirmed output suppression for every predicted FL, EL, storage or unresolved synthetic row. Ground-truth FL misclassification is separately counted in both metric tables. The additional noise challenge has 1200 fixed parents per realization. Independent verification concerns replay, not external predictive validity.
