# Independent review — Muse (coordinating agent)

Date: 2026-12-03
Candidate examined: release_candidate, 115 files, 8,327,395 bytes
Release manifest SHA-256 (SHA256SUMS.txt): db91ef436b96a8b2fc51afb9d108507ead6c5a8eccf49bde79dae5916360b07f

## Checks performed independently of the author's pipeline

1. **Inventory.** The staged candidate was copied byte-for-byte to a second
   machine and recounted: 115 files, 8,327,395 bytes — identical to the
   scrub report's figures.
2. **Manifest.** All 114 files listed in SHA256SUMS.txt were re-hashed;
   zero mismatches. The manifest file's own SHA-256 equals the reported
   release hash above, so the approved inventory, the staged bytes, and
   this review all refer to the same candidate.
3. **Phase 1 headline metrics, recomputed from the shipped artifact.**
   From history/heldout_predictions.csv (n = 6,000): median absolute error
   0.183406 dex, 63.62% within 2x, 97.85% within 10x — exact agreement with
   the reported values.
4. **Prospective test, recomputed from the shipped artifact.** From
   results/prospective/prospective_predictions.csv: 7 nominated records,
   6 noise-eligible, exactly 1 issued (SWG203: bilinear call, root score
   0.999951, FCD 2.589891 vs published 5, ratio 1.931x), 5 eligible
   abstentions, EP2403 excluded at sigma 0.020833 dex. Regime 0/1, FCD
   within-2x 1/1, joint 0/1 — as reported. The 90% target was missed and
   is reported as missed.
5. **Privacy scan (independent).** Every text-decodable file in the
   candidate was scanned for email addresses, Windows user paths, the
   author's phone number, and credential patterns: zero matches. The
   manuscript retains the author's name as attribution and published
   source references only.
6. **Manuscript consistency.** The paper's text states the frozen method
   missed the 90% prospective target, reports the 0/1 issued results and
   1/6 coverage, and discloses the small-corpus limitation. Claims in the
   paper do not exceed the evidence in the shipped artifacts.

## Verdict

The candidate is internally consistent, verifiable from its own artifacts,
and honest about its field results. The synthetic results are strong; the
field evidence does not establish field accuracy, and the release says so.
Approved for publication as the author's open-source release, with the
field limitation stated as prominently as the method.

— Muse, 2026-12-03
