[All pages](README.md) · [Figure gallery](figures.md)

# Global coherence: how much of the scalp moves together?

**Code:** [analyses/additional/global_coherence/](../analyses/additional/global_coherence)
· run with `run_global_coherence.m` after `run_all.m` and the topoplots
· results in `outputs/additional/global_coherence/`

**Question:** the published coherence analysis uses one pair of electrodes, F3–F4. Across all the electrodes at
once, how much of the activity at each frequency is shared, where on the scalp does that shared activity sit, and
do CP and Control differ?

> [!IMPORTANT]
> **Alpha global coherence is lower in CP for these children, but not reliably across children.** Both groups
> have a clear alpha peak in global coherence, at 10.5–11 Hz. It is higher in Control (median 0.53 at the peak)
> than in CP (0.39). Over the alpha band the values are 0.43 in Control and 0.38 in CP, a difference of −0.05.
> The two kinds of inference used throughout this repository answer differently, as they do for F3 power:
>
> - **Conditional on these 24 children** (the counterpart of the published MFDB and Bokil analyses, which resample
>   each child's own recording): the 95% CI of the alpha difference excludes 0 (−0.059 to −0.040), and so does 9.5–11.5 Hz.
> - **Resampling children** (would it hold in new children?): 95% CI −0.11 to +0.02, permutation p = 0.14, and no
>   run of frequencies differs (best cluster 10.5–11 Hz, p = 0.20). Lower in CP under all 8 variations of the
>   method, with no p below 0.07.
>
> **Global coherence is real and reliable in every child.** All 24 children are above the level expected with no
> shared activity, in every band, and the first and second minute agree (Spearman 0.89–0.94).
>
> **The spatial maps mostly show where power is.** In the published method, louder electrodes carry more of the
> coherent pattern. Across electrodes, the maps correlate 0.91–0.96 with the band power maps. When every channel
> is scaled to the same power, a frontal focus remains (AF4 is still the strongest electrode), but the
> correlation with power drops to 0.59–0.69.
>
> **CP has less shared alpha over most of the scalp.** A map of how much of each electrode's activity belongs to the
> shared pattern (result 7) is lower in CP almost everywhere, most at F3, FC1 and C1 (spatial cluster p = 0.038).
> Each child's global coherence also goes with their F3–F4 alpha coherence (Spearman 0.51, result 6).

The method follows Cornelissen et al. 2018 (Br J Anaesth 120:1274), a study of sevoflurane EEG in children aged
0 to 3. The code reproduces Cornelissen's published code and the thesis `GC_eig.m` exactly on our recordings
(differences below 2 × 10⁻¹⁵). Each step below says what it does, why, and how it was checked.

## What global coherence measures

Coherence between two electrodes says how consistently their signals keep the same timing relation at one
frequency. F3–F4 coherence ([stage 05](05_coherence.md)) asks this of one pair. Global coherence asks it of all
the electrodes together.

At each frequency, the **cross-spectral matrix** S(f) holds the power of every electrode on its diagonal and the
cross-spectrum of every pair off the diagonal. Its eigendecomposition splits the activity into independent
spatial patterns, or **modes**. Each mode has a pattern over the electrodes (an eigenvector u) and a size (its
eigenvalue λ):

```math
S(f) = U(f)\,\Lambda(f)\,U(f)^{H}, \qquad \Lambda_{ii} = \lambda_i(f)
```

**Global coherence** is the share of all the activity that the largest mode carries (Cimenser et al. 2011):

```math
C_{\text{global}}(f) = \frac{\lambda_{\max}(f)}{\sum_{i=1}^{N} \lambda_i(f)}
```

- If one pattern carried everything, global coherence would be 1.
- If the N electrodes were unrelated, every mode would be about the same size, and in theory global coherence
  would be 1/N (0.03 with 33 electrodes). With 2 minutes of data it comes out higher than that, at about 0.13 to
  0.23 ("How each step was checked", step 4). That level, not 1/N, is the right baseline.
- So a global coherence of 0.43 means the leading mode carries 43% of the activity at that frequency, against
  about 17% with no shared activity.

**Spatial coherence** says where the leading mode sits. It is the squared size of each electrode's entry in the
leading eigenvector, |u<sub>1</sub>|². The entries sum to 1 over the electrodes, so |u<sub>1</sub>|² is each
electrode's share of the mode. With 33 electrodes an even share is 0.03.

## Results

### 1. Global coherence spectrum, and one value per child
`run_gc_spectrum.m`

![Global coherence spectrum per group, and one value per child per band](figures/pipeline/additional/global_coherence/gc_spectrum.png)

**Top.** The group median global coherence at every frequency from 0.5 to 30 Hz, with a 95% CI that resamples
children. The grey area is the level expected with no shared activity between electrodes (step 4).
- Both groups are well above that level at every frequency.
- Both have a peak in alpha. In Control it reaches 0.53 at 10.5–11 Hz. In CP it is lower and broader, at 0.39.
  Above 15 Hz the groups overlap.
- The cluster permutation test finds no run of frequencies where the groups differ. The largest cluster is
  10.5–11 Hz, p = 0.20.

**Bottom.** Each child's global coherence in each band, the mean over the band's frequencies:

| Band | Control median | CP median | CP − Control (95% CI) | Permutation p | Hedges' g |
|---|---|---|---|---|---|
| Delta, 1–4 Hz | 0.274 | 0.315 | +0.040 (−0.051 to +0.100) | 0.38 | +0.31 |
| Theta, 4–8 Hz | 0.336 | 0.325 | −0.011 (−0.063 to +0.066) | 0.63 | −0.14 |
| Alpha, 8–13 Hz | 0.430 | 0.379 | −0.050 (−0.115 to +0.019) | 0.14 | −0.54 |

The alpha difference points the same way as the lower F3–F4 alpha coherence in CP (stage 05), with a medium
effect size, but 12 children per group cannot tell it from chance.

**Conditional on these children.** `run_gc_conditional_bootstrap.m`

The CIs above resample children, so they ask whether the difference would hold in new children. The published
analyses of this repository ask a narrower question first: given these 24 children, how precisely do their
recordings pin down the difference? For F3 power that is the MFDB group bootstrap ([stage 03](03_power_spectra.md)),
for F3–F4 coherence the Bokil test ([stage 05](05_coherence.md)). This is the global coherence counterpart.

![Global coherence group medians and CP − Control with CIs conditional on these children, and the band values under both kinds of inference](figures/pipeline/additional/global_coherence/gc_conditional_bootstrap_blocks.png)

<details>
<summary><b>How the conditional bootstrap works</b></summary>

**1. Each child, 2,000 replicates.** Each replicate rebuilds the child's global coherence spectrum from their own
recording. Whole 2 s windows are resampled, every electrode together, so the timing between electrodes is kept.
MFDB resamples one channel's spectrum and can't keep that cross-electrode structure, which is what global
coherence measures, so windows are resampled instead. The block median and the eigendecomposition then run exactly
as in the primary result. Three ways of drawing a replicate were run (`scheme` in the code):

| Scheme | A replicate | Distinct windows per block median |
|---|---|---|
| Blocks (shown) | The child's 6 block values, each from its own 10 windows, drawn with replacement and averaged | 10 |
| Windows without replacement | The child's 60 windows split at random into 6 blocks of 10 | 10 |
| Windows with replacement (record only) | Inside each block, 10 windows drawn with replacement from that block's 10 | about 6.5 |

**2. The group, 2,000 iterations.** Each iteration gives every child one of their own replicates, takes the group
medians and CP − Control at each frequency and in each band. The 95% CI is the 2.5th to 97.5th percentile. A
frequency or band counts as different when the CI excludes 0, as in stage 03. The children are never resampled.

**Why not windows with replacement.** It was run first. Repeated windows leave about 6.5 distinct windows per block
median, so each median is noisier, and noise pulls global coherence toward its floor: low values go up (by about
0.02 at 1 Hz and 20 Hz) and the alpha peak comes down (0.535 to 0.519 at 11 Hz). Every replicate is shifted the same
way, so the CIs don't surround the observed values: the observed group median sat outside its own CI at 48%
(Control) and 43% (CP) of frequencies. The two schemes that keep 10 distinct windows per median don't have this
problem (0% for blocks). The with-replacement results are kept in `gc_conditional_bootstrap_withReplacement.csv`
as a record.

**The basic CI.** The table also gives the basic bootstrap CI, 2 × observed − the percentile limits, which corrects
for any shift of the replicates. For the block scheme the shift is about 0.001, so the two CIs agree.

**Speed.** The eigenvalues of all 366 matrices in a replicate (6 blocks × 61 frequencies) go to `pageeig` in one
call, which gives the same values as `eig` in a loop and is much faster. Children run in parallel (`parfor`), each
with their own seed. About 20 minutes on 10 cores for the window schemes, seconds for blocks (it reuses the saved
block values).

</details>

| Band | CP − Control | 95% CI, children fixed (blocks) | Basic CI | Bootstrap p | 95% CI, children resampled |
|---|---|---|---|---|---|
| Delta, 1–4 Hz | +0.040 | +0.012 to +0.055 | +0.026 to +0.069 | < 0.001 | −0.051 to +0.100 |
| Theta, 4–8 Hz | −0.011 | −0.020 to +0.003 | −0.025 to −0.002 | 0.16 | −0.063 to +0.066 |
| Alpha, 8–13 Hz | −0.050 | −0.059 to −0.040 | −0.061 to −0.041 | < 0.001 | −0.115 to +0.019 |

Bootstrap p is twice the share of iterations on the other side of 0 (none of 2,000 for delta and alpha).

- **Alpha is lower in CP, conditional on these children.** Across the spectrum the CI excludes 0 from 9.5 to 11.5 Hz,
  where the difference reaches −0.15 at 11 Hz (CI −0.17 to −0.12).
- **Delta is higher in CP**, and so are 0.5–2.5 Hz and 16–19 Hz across the spectrum. These are smaller differences
  (+0.01 to +0.05). A few isolated bins also exclude 0. The CIs are pointwise, with no correction across
  frequencies, as in stage 03, so single bins should not be read on their own.
- **Theta doesn't differ** (the basic CI just excludes 0, the percentile CI doesn't).
- **The block CIs are narrow.** With 6 blocks per child, resampling blocks slightly understates each child's
  uncertainty (by a factor of about √(5/6) for a mean).

**Windows without replacement, the check.** Re-splitting each child's 60 windows into 6 random blocks of 10 gives the
same alpha difference with an even narrower CI:

| Scheme | Alpha, 95% CI | Delta, 95% CI | Theta, 95% CI | Observed outside its CI (Control, CP) |
|---|---|---|---|---|
| Blocks (shown) | −0.059 to −0.040 | +0.012 to +0.055 | −0.020 to +0.003 | 0%, 0% |
| Windows without replacement | −0.053 to −0.045 | +0.020 to +0.036 | −0.015 to −0.006 | 3%, 10% |
| Windows with replacement (record) | −0.049 to −0.016 | +0.003 to +0.051 | −0.030 to +0.004 | 48%, 43% |

Re-splitting only changes which windows share a block, so it measures how much the result depends on that grouping,
not how much it would change with new data from the same child. That is why its CIs are the narrowest and why the
CI excludes 0 over most of the spectrum (0.5–4.5, 5.5–11.5 and 13–19.5 Hz). It also mixes windows from different
times into one block, which shifts some values (CP delta by −0.015, so the observed delta difference sits just
outside its CI). It agrees with the block scheme on alpha, but it is too narrow to report as the primary
conditional CI. Results in `gc_conditional_bootstrap_withoutReplacement.csv` and `.png`.

<details>
<summary><b>The without-replacement figure</b></summary>

![Global coherence conditional on these children, windows re-split into blocks without replacement](figures/pipeline/additional/global_coherence/gc_conditional_bootstrap_withoutReplacement.png)

</details>
- **Read with the children-resampled result.** The recordings pin the alpha difference down well for these
  children. Whether it would hold in new children is what the resampled CI asks, and there the answer is not
  established with 12 per group. This is the same pattern as F3 power: the published group bootstrap finds the
  difference at most frequencies, the children-resampled tests in alpha only.

Which electrodes enter global coherence, which carry it, and whether the choice matters:
[Global coherence electrodes](gc_electrodes.md).

<details>
<summary><b>How global coherence is computed, step by step</b></summary>

Cornelissen et al. 2018 describe the method in their Methods section. Each step below is theirs. Where they give
no number, the published code of the same group is used (Cornelissen et al. 2015, eLife, Source code 1).

**1. Data.** Each child's stage 01 epoch: the same 120 s as every other analysis, Laplacian-referenced, at
256 Hz. The electrodes are the 35 the topoplots draw, minus any that are not clean in that child
(23 to 35 per child, median 33 in both groups).

**2. Windows and Fourier coefficients** (`gc_fourier.m`). The epoch is cut into non-overlapping 2 s windows, so
60 windows. Each window is linearly detrended, as their code does, and multiplied by each of K = 3 Slepian tapers
with time-bandwidth 2, the tapers of their code (the 2018 paper does not state them). For taper k, the Fourier
coefficients of all electrodes form a vector x<sub>k</sub>(f). The frequency step is 1 / 2 s = 0.5 Hz and the
smoothing bandwidth is 2 × 2 / 2 s = 2 Hz.

**3. One cross-spectral matrix per window** (`gc_cross_spectra.m`), the mean over tapers:

```math
S_w(f) = \frac{1}{K}\sum_{k=1}^{K} x_k(f)\,x_k(f)^{H}
```

**4. Median over 10 windows.** The windows are taken in 6 consecutive blocks of 10 (20 s each). In each block,
the real part and the imaginary part of every entry are replaced by their medians over the block's 10 windows,
"to remove the noise artefact" (their words):

```math
\tilde S_b(f)_{ij} = \mathop{\mathrm{median}}\limits_{w \in b}\, \mathrm{Re}\, S_w(f)_{ij} \;+\; i\, \mathop{\mathrm{median}}\limits_{w \in b}\, \mathrm{Im}\, S_w(f)_{ij}
```

A median rather than a mean keeps one window with an artifact from setting the result.

**5. Eigendecomposition** (`gc_decompose.m`) of each block's matrix at each frequency gives global coherence and
the leading eigenvector. A median taken entry by entry keeps the matrix Hermitian, but it no longer has to be
positive semi-definite, so some eigenvalues come out slightly negative. Their code uses the singular value
decomposition, whose values are the absolute eigenvalues, and this code does the same.

**6. One value per child.** Global coherence and |u<sub>1</sub>|² are averaged over the 6 blocks and over the
band's frequencies. The bands are those of every other analysis (delta 1–4, theta 4–8, alpha 8–13 Hz,
`state_space_bands.m`). Cornelissen used 8–12 Hz for alpha. 8–13 keeps the results comparable with the power
analyses.

**7. Groups.** Group values are medians across children, as in Cornelissen.

</details>

<details>
<summary><b>The statistics on this figure</b></summary>

All of these are in `shared/stats/` and are tested on simulated data in `tests/test_stats.m`.

- **95% CI resampling children** (`subject_bootstrap_ci.m`). Children are drawn with replacement within each
  group, 2,000 times, and the group medians recomputed. The CI is the 2.5th to 97.5th percentile.
- **Cluster permutation test** (`cluster_permutation_test.m`). A Welch t at every frequency. Neighbouring
  frequencies with |t| above the p < 0.05 threshold form a cluster, whose mass is the sum of their |t|. The group
  labels are shuffled 5,000 times. A cluster's p is the share of shuffles whose largest cluster is at least as
  big, which controls false positives over all frequencies at once (Maris & Oostenveld 2007).
- **Band values** (`gc_band_statistics.m`, using `median_permutation_test.m`). The difference of group medians,
  its 95% CI resampling children (10,000 draws), and a two-sided permutation p from 10,000 shuffles of the group
  labels. Hedges' g is the difference of means over the pooled between-child SD, with the small-sample
  correction (equation in [topoplots.md](topoplots.md)).

</details>

### 2. Global coherence over time: global coherograms
`plot_gc_coherograms.m`

![Global coherence in each 20 s block for every child, and group medians](figures/pipeline/additional/global_coherence/gc_coherograms.png)

Each panel is one child: global coherence at each frequency (rows) in each 20 s block of the 120 s epoch
(columns). These are the values the child's spectrum averages. The last panel in each row is the group median.

- In most children the alpha band stands out as a steady bright line across all 6 blocks. So the alpha global
  coherence is a stable feature of the 2 minutes, not one burst.
- The alpha line sits at different frequencies in different children, from about 9.5 to 13 Hz. That spread is
  part of why the CP group median peak is broader and lower.
- A few children also have a second line near 5 Hz.
- One CP child has bright patches below 2 Hz in some blocks only, which looks like slow artifact. It is the
  kind of event the median step is meant to resist, and it does not reach that child's band values above 1 Hz
  much (that child's delta global coherence is 0.33, near the CP median of 0.31).

### 3. Where the coherent activity sits: group maps
`run_gc_group_topoplots.m`

![Spatial coherence group maps, CP - Control as Hedges' g](figures/pipeline/additional/global_coherence/gc_group_topoplots.png)

The layout of the band power topoplots. The first two columns are the group median spatial coherence
|u<sub>1</sub>|² at each electrode. The third is CP − Control as an effect size, with the spatial cluster test.

- In both groups and all three bands, the leading mode is strongest over the front of the head: AF4 and Fpz
  (|u<sub>1</sub>|² about 0.11 for alpha), then F8 and AF8.
- **Read these maps as mostly power.** Step 7 shows that, across electrodes, |u<sub>1</sub>|² follows band power
  closely (Spearman 0.91–0.96). The front of the head is where power is highest under sevoflurane, so it carries
  the most of the leading mode. With every channel scaled to the same power, a frontal focus remains but is weaker.
- CP carries less of the mode at F3 (alpha g = −1.03, delta −1.38, theta −1.17), the electrode where CP alpha
  power is lowest ([stage 03](03_power_spectra.md)). F4 does not differ (alpha −0.04).
- No cluster of electrodes reaches p < 0.05 (alpha p = 0.30, delta 0.08, theta 0.15, each a single electrode).

<details>
<summary><b>The CP − Control column and the cluster test</b></summary>

These are the same as in the band power maps: Hedges' g at each electrode on a fixed −1.5 to 1.5 scale, and the
spatial cluster permutation test over all electrodes (5,000 shuffles, neighbours from a triangulation of the cap).
The equations and how to read them are in [topoplots.md](topoplots.md), "The CP − Control column" and "Is a
difference real?".

</details>

### 4. Each child by age
`plot_gc_by_age.m`

| Control | CP |
|---|---|
| ![Alpha spatial coherence by age, Control](figures/pipeline/additional/global_coherence/gc_alpha_by_age_control.png) | ![Alpha spatial coherence by age, CP](figures/pipeline/additional/global_coherence/gc_alpha_by_age_cp.png) |

One alpha map per child, youngest to oldest, titled with age, number of electrodes and that child's alpha global
coherence. Both groups share one colour scale.

- Alpha global coherence ranges from 0.29 to 0.51 in Control and 0.28 to 0.47 in CP.
- In most children the coherent alpha is frontal, but its exact place varies.
- Two CP children have their strongest electrodes at the edge of the montage, where the Laplacian is one-sided.
- There is no clear trend with age in either group.
- Every child is shown, including the control child with 23 electrodes that the power maps by age leave out,
  because that child's global coherence counts in the group values.

### 5. Alpha across age, from the state-space model
`run_gc_state_space_maps.m`

![Alpha spatial coherence by age from the state-space model at each electrode](figures/pipeline/additional/global_coherence/gc_state_space_alpha_maps.png)

The stage 06 state-space model, with its published setting, fitted to each child's alpha global coherence, and
separately to |u<sub>1</sub>|² at every electrode. The maps are read off at ages 11 to 15.

| Age | Control GC | CP GC | CP − Control | 95% credible band |
|---|---|---|---|---|
| 11 | 0.401 | 0.385 | −0.016 | −0.106 to +0.074 |
| 12 | 0.401 | 0.367 | −0.034 | −0.102 to +0.034 |
| 13 | 0.409 | 0.366 | −0.043 | −0.105 to +0.019 |
| 14 | 0.423 | 0.380 | −0.043 | −0.112 to +0.025 |
| 15 | 0.437 | 0.398 | −0.039 | −0.134 to +0.057 |

- Alpha global coherence is a little lower in CP at every age, by about 0.04, and the band includes 0 at every age.
- The maps show the same frontal focus in both groups at every age. Like the group maps, they mostly follow power.
- Ringed electrodes have a 95% band for the gap that excludes 0, each judged on its own: FC4 at 11, F3 at 13, F3
  and F2 at 14, and F3, F2 and Fpz at 15. With 35 electrodes about 2 would do this by chance at each age, so these
  are not evidence of a difference. They agree with the group maps in pointing to F3.

<details>
<summary><b>How the state-space maps are made</b></summary>

At each electrode, every child with that electrode gives one value, |u<sub>1</sub>|² in alpha. The stage 06 model
(`state_space_fit.m`: fixed heuristic smoothness, observation noise by EM, then the Kalman smoother) fits a
Control curve and a CP − Control gap curve over age. Posterior means and 95% credible bands are read off at each
whole year by linear interpolation between children's ages, with no extrapolation. The model is described in
[06_state_space_model.md](06_state_space_model.md) and the per-electrode maps in [topoplots.md](topoplots.md).

</details>

### 6. Do other views tell the same story?
`run_gc_corroboration.m`

![Peak-aligned global coherence spectra, each child's peak value and frequency, and alpha global coherence against F3 alpha power and F3–F4 alpha coherence](figures/pipeline/additional/global_coherence/gc_corroboration.png)

**A, B: peak-aligned spectra.** The coherograms (result 2) show several children with their alpha peak away from
10–11 Hz, some CP children at 12–13 Hz. A group median taken frequency by frequency blurs peaks that sit at
different frequencies, which could make the CP peak look lower than it is. Here each child's spectrum is shifted so
their own peak (the highest value between 7 and 14 Hz) sits at 0. The CP peak is still lower: medians 0.585 in
Control and 0.540 in CP, a difference of −0.046 (95% CI −0.198 to +0.017, permutation p = 0.15). That is the same
size as the band difference (−0.050), so blurring doesn't explain it.

**C: peak frequency.** Control peaks sit at 9.5–12.5 Hz (median 10.5), CP peaks at 8–13.5 Hz (median 11). The
medians don't differ (p = 0.56), but CP peaks are more spread out.

**D, E: the frontal measures.** One point per child, 23 children in each panel (those with the frontal electrodes clean).

- Children with higher F3–F4 alpha coherence ([stage 05](05_coherence.md)) also have higher alpha global coherence
  (Spearman ρ = 0.51, p = 0.015). The pair measure and the whole-scalp measure agree child by child.
- With F3 alpha power ([stage 03](03_power_spectra.md)) the relation points the same way but is weaker
  (ρ = 0.31, p = 0.15). The global coherence difference is not just the power difference seen again.

Taken together: frontal alpha is weaker in CP (power), the frontal pair is less coupled (coherence), and the
whole-scalp alpha pattern is less dominant (global coherence). The last two go together within children.

### 7. How much of each electrode's activity is shared: scalp maps
`run_gc_shared_activity_maps.m`

The spatial coherence maps (result 3) show where the shared pattern sits, but they can't show how strong it is.
|u<sub>1</sub>|² sums to 1 in every child, so a weak shared pattern and a strong one with the same shape give the
same map. These maps show strength. On the scaled matrix (every channel at unit power), the leading mode explains

```math
\text{share}_c = \lambda_1 \, |u_{1,c}|^2
```

of electrode c's activity, a number between 0 and 1. A value of 0.4 means 40% of that electrode's activity at that
frequency belongs to the one pattern shared across the scalp. Its mean over the electrodes is λ<sub>1</sub>/N, the
global coherence of the scaled matrix (exactly, when no eigenvalue is negative). Here the median matrix has small
negative eigenvalues, so the mean sits a little higher (by up to 0.10) but tracks it closely (Spearman 0.99 across
children). Same blocks, median and eigendecomposition as the primary result, averaged over the 6 blocks and the
band. Group medians, then CP − Control as Hedges' g with the spatial cluster test, as in every scalp map here.

![Share of each electrode's activity carried by the shared pattern, Control, CP and CP − Control, for alpha, alpha at each child's own peak, theta and delta](figures/pipeline/additional/global_coherence/gc_shared_activity_maps.png)

- **Alpha (top row).** In Control the shared alpha pattern carries about half of the activity over the whole frontal
  scalp, most at the right frontal electrodes (around AF4). In CP it carries less nearly everywhere, and the
  frontal area where it is large is smaller. The CP − Control map is blue over most of the head. A cluster of three
  left fronto-central electrodes, **F3, FC1 and C1**, survives the spatial cluster test (p = 0.038, g −0.87 to
  −1.28). At F3 the shared pattern carries a median 47% of the activity in Control and 30% in CP. F3 is the
  electrode of the published power and coherence analyses.
- **Alpha at each child's own peak (second row).** The same picture, higher values in both groups (up to 0.8 in
  Control), blue over most of the head, but no cluster survives (best p = 0.40).
- **Theta and delta.** No cluster (p 0.33 to 0.37). In both groups the shared pattern is strongest at the right
  frontal electrodes, as in alpha.
- **How to read the cluster.** It is one cluster in four maps, with no correction across the maps, so p = 0.038
  should be read as supporting, not as a separate finding. What it adds is the place: the lower whole-scalp alpha
  coordination in CP is strongest where the published F3 analyses found lower alpha power and coherence.

## How each step was checked

![The checks of each step](figures/pipeline/additional/global_coherence/gc_validation.png)

`run_gc_validation.m` draws this figure. The tests in `tests/test_global_coherence.m` (9, all pass) check each
step on simulated data.

### 1. The code reproduces the earlier implementations exactly

On one real recording (57 channels, 120 s), with each earlier code's own settings:

| Earlier code | Settings | Largest difference in global coherence |
|---|---|---|
| Cornelissen et al. 2015, `GlobalCoherence.m` (published) | 2 s windows every 3 s, running median over 5 windows | 3.9 × 10⁻¹⁶ (40 windows × 61 frequencies) |
| Thesis `GC_eig.m`, method 0 | blocks of 10 windows, mean instead of median | 1.7 × 10⁻¹⁵ (6 blocks × 61 frequencies) |

These are rounding errors, so the core of the computation (tapers, cross-spectra, median, decomposition) is the
same as both earlier codes. The check script is private because the earlier code is not in this repository
(Cornelissen's is under a non-commercial licence).

### 2. Each step does what it says (simulated data)

| Test | What it shows |
|---|---|
| Shared rhythm on 5 of 20 channels | Global coherence above 0.9 at the rhythm's frequency, below 0.25 elsewhere, and more than 99% of \|u<sub>1</sub>\|² on those 5 channels |
| One window per block | The matrix equals the multitaper average computed by hand |
| Block median and mean | Taken entry by entry, real and imaginary parts separately, as Cornelissen describes |
| Weights | \|u<sub>1</sub>\|² sums to 1, and global coherence stays between 1/N and 1 |
| Eigenvalues | The absolute eigenvalues equal the singular values the published code uses, also for a matrix with negative eigenvalues |

### 3. Known global coherence: how far the estimate sits from the truth (panel A)

`run_gc_estimator_simulation.m` builds recordings shaped like ours (120 s, 256 Hz, N = 23 or 35 electrodes):
one source shared by every electrode with power P, plus independent noise of power 1. The true matrix is then
P·11ᵀ + I at every frequency, so the true global coherence is known:

```math
C_{\text{global}}^{\text{true}} = \frac{PN + 1}{PN + N}
```

| True | Block median (primary), N = 23 | Block mean, N = 23 | Block median, N = 35 |
|---|---|---|---|
| 0.04 (no source) | 0.13 | 0.14 | 0.10 |
| 0.20 | 0.21 | 0.23 | 0.18 |
| 0.36 | 0.33 | 0.38 | 0.30 |
| 0.52 | 0.46 | 0.54 | 0.42 |
| 0.76 | 0.66 | 0.76 | 0.62 |

Two things follow.
- **There is a floor.** With no shared activity the estimate is about 0.13 with 23 electrodes and 0.10 with 35,
  not 1/N. This comes from estimating a 23 × 23 or 35 × 35 matrix from 2 minutes of data: the largest eigenvalue of
  a noisy matrix is always above average. So global coherence must be read against that floor (step 4).
- **The median reads high values low.** At a true 0.76 the block median gives 0.62 to 0.66, while the block mean
  gives 0.76. The median makes the result robust to artifacts and pays for it in accuracy at high values. Both
  groups are analysed the same way, so the comparison is fair, but the values are not absolute and should not be
  compared with studies that use a mean.

### 4. What no shared activity looks like (panel B)

For each child, each electrode's 2 s windows are put in a random order of their own, 20 times. This keeps every
electrode's spectrum exactly and destroys the timing between electrodes. Global coherence of these surrogates is
the level expected for that child, with those electrodes and those spectra, if nothing were shared. In the
simulation it reproduces the true no-source level exactly (0.132 for N = 23, 0.099 for N = 35). On the real data:

| Band | No shared activity, range over children | Observed, range | Children above their 95th percentile |
|---|---|---|---|
| Alpha | 0.13 to 0.23 | 0.28 to 0.51 | 24 of 24 |
| Theta | 0.13 to 0.22 | 0.21 to 0.50 | 24 of 24 |
| Delta | 0.12 to 0.27 | 0.21 to 0.40 | 24 of 24 |

The real-data level is higher than in the simulation because real electrodes differ in power, and an unequal
diagonal raises the largest eigenvalue. That is why each child gets their own level.

### 5. The comparison under every variation of the method (panel C)

| Variation | Why it was tried | Alpha CP − Control (95% CI) | p |
|---|---|---|---|
| Primary: block median (Cornelissen 2018) | | −0.050 (−0.115 to +0.019) | 0.14 |
| Block mean | Cimenser 2011 and the thesis `GC_eig`. No median | −0.067 (−0.124 to +0.018) | 0.09 |
| Published 2015 code settings | Windows every 3 s, running median of 5 | −0.027 (−0.093 to +0.017) | 0.20 |
| Negative eigenvalues set to 0 | Instead of taking absolute values | −0.057 (−0.129 to +0.021) | 0.13 |
| Equal electrodes, 23 per child | Removes the effect of electrode count (step 6) | −0.050 (−0.121 to +0.024) | 0.16 |
| First minute only | Stability over time | −0.048 (−0.100 to +0.025) | 0.14 |
| Second minute only | Stability over time | −0.051 (−0.123 to +0.013) | 0.13 |
| Channels scaled to unit power | Removes the effect of power (step 7) | −0.034 (−0.091 to +0.011) | 0.07 |

Alpha is lower in CP in every row and the CI includes 0 in every row. Theta and delta stay near 0 in every row
(`gc_robustness.csv`). So the result does not depend on any one choice in the method.

### 6. Reliability and electrode count (panels D and E)

- **Split-half reliability.** Each child's global coherence from the first minute against the second minute.
  Spearman correlation 0.94 for alpha, 0.92 for theta, 0.89 for delta. A child's global coherence is a stable
  property of that recording.
- **Electrode count.** Fewer electrodes give a slightly higher floor (step 3). Across children alpha global
  coherence correlates −0.24 with the number of electrodes. Computing every child on 23 electrodes (the mean over
  50 random subsets of their own electrodes) brings this to −0.06 and leaves the group comparison unchanged
  (step 5). Both groups have a median of 33 electrodes.

### 7. Do the spatial maps follow power?

`run_gc_power_check.m`

![Spatial coherence against power, and global coherence of the scaled matrix](figures/pipeline/additional/global_coherence/gc_power_check.png)

The published method decomposes the matrix as it is, so an electrode with more power has a bigger diagonal entry
and pulls the leading eigenvector toward itself. To see how much this shapes the maps, each electrode's group
median |u<sub>1</sub>|² is compared with its group median band power from the topoplots (top row, black dots):

| Band | Spearman ρ with power, primary | Spearman ρ, channels scaled to unit power | Strongest electrode, scaled |
|---|---|---|---|
| Alpha | 0.96 | 0.69 | AF4 |
| Theta | 0.94 | 0.65 | AF4 |
| Delta | 0.91 | 0.59 | AF4 |

**Channels scaled to unit power** divides each entry by the power of its two electrodes,
S<sub>ij</sub> / √(S<sub>ii</sub>S<sub>jj</sub>), which is the scaling of the thesis `GC_eig.m` method 2
(`gc_normalize.m`). Every electrode then has power 1 and each off-diagonal entry is the coherency of that pair,
so the leading mode reflects coordination only. This is a check, not a replacement: the primary results stay
Cornelissen's.

- On the scaled matrix, the correlation with power drops from about 0.95 to about 0.65, and the frontal focus
  stays, still strongest at AF4. So the front of the head is where activity is most coordinated, not only where
  it is loudest. Part of the remaining correlation is expected, because louder electrodes have less noise relative
  to signal and so measure their coherence better.
- Scaled global coherence (bottom) shows the same picture as the primary spectrum: an alpha peak, higher in
  Control (0.40 at 10.5 Hz) than in CP (0.29), and no cluster that differs (10–11 Hz, p = 0.11). Every child is
  above their own no-shared-activity level on the scaled matrix too, by at least 0.08.

![Spatial coherence maps with every channel scaled to unit power](figures/pipeline/additional/global_coherence/gc_normalized_group_topoplots.png)

The group maps of the scaled matrix. The focus is frontal and fronto-central, spreads further back than in the
primary maps, and again no cluster differs between the groups (best p = 0.18).

### 8. Negative eigenvalues (panel F)

Because the median is taken entry by entry, some eigenvalues come out negative. They hold a median of 6% to 10%
of the total eigenvalue size, depending on frequency (up to 11% at the worst frequency and block in a typical child).
Setting them to 0 instead of taking absolute values raises alpha global coherence by at most 0.044 in any child,
the same direction in both groups, and leaves the comparison unchanged (step 5). This is part of the published
method, not something added here.

## Where this differs from earlier code

The earlier implementations are reproduced exactly (step 1), so the differences are only in settings and in what
was drawn.

- **Cornelissen's published code (2015)** uses 2 s windows every 3 s, skipping 1 s between windows, and a running
  median over 5 windows with zeros padded at the ends. The 2018 Methods say non-overlapping windows and a median
  over 10. This follows the 2018 Methods. With the 2015 settings the alpha difference is smaller (−0.027, p = 0.20).
- **The earlier peds_cp version** (`GlobalCoherence_corn_sg.m`) has the same core but uses 20 s windows,
  time-bandwidth 5 with 9 tapers, and a fixed list of 21 dropped channels. On a 120 s epoch that leaves 6 windows.
  It also drew a map of the size of the mean eigenvector (`U_topo`). Each eigenvector comes out with an arbitrary
  phase, so averaging them is not meaningful. Its other map, the mean |u<sub>1</sub>|² (`w_topo`), is the one
  Cornelissen describes and the one used here.
- **The thesis `GC_eig.m`, method 0**, is the standard global coherence of Cimenser et al. 2011 on a summed matrix.
  It is correct but has no median step. Its method 2 scales channels to unit power, which is used here as the
  power check.

## Limitations

- **Values are relative.** The 2-minute floor and the median's pull on high values (step 3) mean global coherence
  here is comparable between our groups, not with other studies' numbers.
- **The maps mostly follow power** (step 7). Read them together with the scaled maps.
- **Each child uses their own electrodes.** Equalising the count does not change the result (step 6). Why this set,
  and which electrodes carry the shared pattern: [Global coherence electrodes](gc_electrodes.md).
- **Laplacian reference.** It removes activity shared with neighbouring electrodes, so global coherence here is
  coordination beyond what spreads to neighbours. Values are not comparable with studies that use a common
  reference.
- **Two minutes per child** give 6 blocks. The split halves agree closely, so this is enough for a stable value,
  but not for following changes within the recording.
- **12 children per group.** The alpha effect size (g = −0.54) would need about 55 children per group to detect
  at 80% power with a two-sample test.

---
[← topoplots](topoplots.md) · [gc_electrodes →](gc_electrodes.md)
