P7: clean test of the pulse hypothesis (PI: David Moore, 17 Dec 2026).
P6 reviewed by the PI. Purpose of P7: test the predictions below with criteria fixed
before any result is seen. Fit quality is not the question.

UNATTENDED RUN. Do not ask questions mid-run. Where a choice is not settled below, take
the most conservative option, record it in the SESSION_LOG and the report, and continue.
Scientific judgement calls go to logs/unknown_log.csv, never into code. Follow CLAUDE.md
(Rules 1-17, R1-R2, D1-D3). Results only: no interpretation or recommendations in any
report. Start with git pull. No new packages, no network requests.

HYPOTHESIS
Ecosystem respiration (Reco) behaves differently on rain-pulse days than between pulses.
Between pulses it follows carbon input (GPP), soil moisture and temperature (CMT); during
pulses it exceeds what those controls predict. Land models do not make this distinction.

PREDICTIONS
P1. A single CMT model (P5 Mean), scored on held-out years, is close to unbiased on
    non-pulse days and underpredicts on pulse days.
P2. Separate pulse and non-pulse fits (P5 P-NP) remove the pulse-day bias in held-out
    years, and the pulse parameter sets have a larger GPP-independent fraction n/(1+n).
P3. A soil-moisture threshold switch (P5 threshold) removes less of the pulse-day bias
    than the rain-pulse switch.
P4. Published land-model respiration functions (P6 single mode, published soil anchors)
    show the P1 pattern, whatever their moisture function or dry-end behaviour.
P5. Adding a pulse distinction to those functions (P6 P-NP mode) reduces their pulse-day
    bias, mainly in timing within the year, not annual totals.

INPUTS (read only; nothing is refitted except item 3)
- P5 Part A daily held-out and in-sample predictions (data/processed/p5/), core sites.
- P6 daily held-out predictions (data/processed/p6/).
- P4 pulse labels (P_F, as P4/P5). Day classes: pulse and non-pulse.
- Test years and days: the P5 Part A test years (>= 90 fitted days); for P6 forms, the P6
  days.

1. Metrics, per site, per model, per held-out test year, per day class (pulse,
   non-pulse):
- relative bias B = sum(predicted) / sum(observed) - 1 (primary);
- mean daily residual, predicted - observed, in g C m-2 d-1 (secondary);
- summed residual in g C m-2 per year (the annual pulse-day deficit).
- The contrast D = B_pulse - B_nonpulse (primary test statistic).
- Season control: compute B and D within each vendored season (Winter, Spring, Summer)
  as well as over the year, and report a season-weighted D (weights = each season's
  share of the site's observed pulse-day Reco). Season cells with fewer than 10 pulse
  days in a test year are dropped from that year's seasonal value and counted.
- Uncertainty: median over test years with the P5 year bootstrap (seed 20261217, 2000
  draws, same index matrix per site), 95% percentile interval.

2. Pre-registered criteria (write these into the report before computing any result;
   commit that README stub first):
- P1 met at a site if the season-weighted D for P5 Mean is < 0 with the CI excluding 0,
  and |B_nonpulse| <= 0.05 with its CI overlapping +-0.05.
- P2 met at a site if the season-weighted D for P5 P-NP has a CI including 0 and its
  median |D| is smaller than P5 Mean's; and the pulse n/(1+n) exceeds the non-pulse
  value (item 3).
- P3 met at a site if median |D| for P5 threshold is larger than for P5 P-NP, with the
  bootstrap CI of the paired difference (|D_threshold| - |D_PNP|) excluding 0.
- P4 met at a site for a form if its season-weighted D is < 0 with the CI excluding 0.
  Tested only where published soil anchors exist: US-Wkg and US-Whs with anchor sets A1
  and A2, plus DALEC (no moisture term) at all four sites. US-SRG and US-SRM forms that
  use A3 are reported in a separate table labelled "not as published" and are not
  counted.
- P5 met for a form at a site if P6 P-NP mode reduces median |D| relative to single mode
  (paired bootstrap CI of the reduction excluding 0), and the median change in annual
  Reco residual is smaller in magnitude than the change in the summed pulse-day residual.
- Report each criterion as met, not met, or not testable, per site (and per form for P4
  and P5). Also report how many sites (forms) meet each.

3. Parameters for P2: n/(1+n) for pulse and non-pulse sets of P5 P-NP, full period and
   per leave-one-year-out fold. If fold parameters were not saved in P5, rerun the P5
   Part A P-NP loop through R/p5_engine.R (same functions, seeds and order) to collect
   them only, and confirm the fold RMSEs match P5 to 1e-6 before using them.

4. Sensitivity (reported, not used for the criteria):
- B and D evaluated on the threshold model's own classes (index above vs below cutoff)
  for all three P5 models, so the rain-pulse classes do not favour P-NP by definition.
- In-sample versions of D for P5 models, beside the held-out ones.

5. Outputs: out/P7_hypothesis/, each with a .meta.json
- criteria.csv (prediction, site, form, criterion values, met / not met / not testable);
- bias_by_class.csv (site, model, mode, anchor set, year, season, class, B, mean
  residual, summed residual, n days);
- contrast_D.csv (site, model, season-weighted and per-season D, CIs);
- params_PNP.csv (pulse and non-pulse n/(1+n), full period and per fold);
- figures:
  - fig_bias_by_class.png: per site, B on non-pulse (x) vs pulse (y) days for every
    model with CIs, 1:1 line;
  - fig_D_by_model.png: season-weighted D with CIs, P5 models then P6 forms;
  - fig_D_by_season.png: D per season for P5 Mean, P-NP and threshold;
  - fig_pulse_deficit_annual.png: annual summed pulse-day residual (g C m-2) by year,
    P5 Mean and P-NP, per site.
- README.md: criteria first (as committed before results), then results tables and
  figures, the sensitivity, every unattended choice. Results only.
Scripts: R/21_p7_metrics.R and R/22_p7_reports.R, run from the project root. Update
next_steps.md.

Write SESSION_LOG entries at the start, if anything goes wrong, and at the end,
committing and pushing each. Save this prompt as logs/prompts/2026-12-17_P7-hypothesis.md.
Log, commit and push per CLAUDE.md.
