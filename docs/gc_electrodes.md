[All pages](README.md) · [Figure gallery](figures.md)

# Global coherence electrodes: which ones to use, and which ones carry it

**Code:** [run_gc_electrode_choice.m](../analyses/additional/global_coherence/run_gc_electrode_choice.m)
· run after [global coherence](global_coherence.md) (it reuses `child_gc.mat`)
· results in `outputs/additional/global_coherence/`: `gc_electrode_choice.csv` (one row per electrode),
`gc_electrode_sets.csv` and `gc_electrode_choice.png`

**Question:** global coherence is a whole-scalp measure, so the answer can depend on which electrodes go in. Which
electrodes should it use, which of them actually carry the shared activity, and does the choice change the CP vs
Control result?

> [!IMPORTANT]
> **No single electrode set fits every child.** Of the 35 electrodes the scalp maps draw, only 5 are clean in all
> 24 children (Cz, Fpz, AF8, F5, C1). Using the same set for everyone means giving up electrodes or children:
> 14 electrodes keep 20 children, 23 electrodes keep 16. So the primary result keeps each child's own clean
> electrodes (23 to 35, median 33), and the other sets are checks.
>
> **A right frontal group carries the shared alpha pattern.** With every channel scaled to the same power, so that
> loudness can't decide it, AF4, F8, F6 and FC2 carry more than an equal share of the alpha mode, after correction
> across electrodes. AF4 is above an equal share in all 20 children who have it. Right central and parietal
> electrodes (C4, C6, P5 and the two centro-parietal electrodes right of CPz) carry less than an equal share.
>
> **The choice doesn't rescue or create a group difference.** Alpha global coherence is lower in CP with each
> child's own electrodes, without the outer ring, and with 23 electrodes in every child (−0.050 to −0.062), and
> never significant (p 0.11 to 0.90). Sets that leave out AF4 shrink the difference.

![Electrode availability, who carries the shared alpha pattern on the scaled and raw matrices, and the group result on each electrode set](figures/pipeline/additional/global_coherence/gc_electrode_choice.png)

## Why the electrodes matter for global coherence

Global coherence is the share of all the activity carried by the strongest pattern, λ<sub>max</sub> / Σλ
([global coherence](global_coherence.md#what-global-coherence-measures)). The sum runs over one eigenvalue per
electrode, so it depends on the electrodes in two ways.

- **How many.** More electrodes means more eigenvalues in the sum. Electrodes that share nothing still add to it,
  so the same brain activity gives a lower value on more electrodes. The validation measured this directly
  (panel E of the validation figure on the global coherence page).
- **Where.** An electrode over an area that takes part in the shared rhythm raises global coherence. An electrode
  over an area that doesn't lowers it. A child missing frontal electrodes would look less coherent for that
  reason alone.

So there are two things to settle. One is which set to compute on. The other is which electrodes drive the value,
which tells us what "whole scalp" means here.

## 1. Which electrodes are clean in every child (panel A)

The colour of each electrode is how many of the 24 children have it clean (stage 01 cleaning, `isUsable` in
`channel_band_power.csv`). Crosses are the 5 electrodes left out of every map for montage reasons (see
[topoplots](topoplots.md)). The 35 electrodes drawn on the maps are those clean in at least 9 of the 12 children of
each group. Each of them is clean in 19 to 24 children.

Only 5 are clean in all 24 (ringed): Cz, Fpz, AF8, F5 and C1. A common set means dropping children until more
electrodes are clean in all of the rest. Dropping, each time, the child whose removal frees the most electrodes:

| Children kept | CP / Control | Electrodes clean in all of them |
|---|---|---|
| 24 | 12 / 12 | 5 |
| 23 | 12 / 11 | 8 |
| 22 | 12 / 10 | 11 |
| 20 | 10 / 10 | 14 |
| 18 | 9 / 9 | 19 |
| 16 | 8 / 8 | 23 |

Each lost child costs more than each gained electrode. With 12 children per group the comparison is already
underpowered (about 55 per group would be needed for the alpha effect), so the primary result keeps all 24
children, each with their own clean electrodes. Section 3 checks that this choice doesn't drive the result.

## 2. Which electrodes carry the shared pattern (panels B and C)

<details>
<summary><b>How participation is measured and tested</b></summary>

**Participation.** The leading eigenvector u<sub>1</sub> of each child's cross-spectral matrix gives every
electrode a share of the strongest pattern, |u<sub>1</sub>|². The shares sum to 1, so an equal share is 1/N for a
child with N electrodes. An electrode's participation is its share times N:

```math
\text{participation}_c = N \, |u_{1,c}|^2 \qquad (1 = \text{an equal share})
```

averaged over the 6 blocks and the alpha band (8–13 Hz). Multiplying by N puts children with different electrode
counts on the same scale.

**Scaled matrix.** On the raw cross-spectral matrix a louder electrode pulls the leading pattern toward itself, so
participation mostly follows power (the power check on the global coherence page). The test uses the scaled
matrix, where every channel has unit power, S̃<sub>ij</sub> = S<sub>ij</sub> / √(S<sub>ii</sub> S<sub>jj</sub>)
(`gc_normalize.m`, the thesis `GC_eig` method 2). There an electrode only gets a large share by keeping a steady
timing relation with the others. The raw matrix is shown in panel C for comparison.

**Test at each electrode.** An exact sign test asks whether participation is above 1 in more children than chance
would give. Under the null hypothesis each child is equally likely to be above or below an equal share, so the
number above is binomial with p = ½. The test is two-sided and uses every child who has that electrode clean (19
to 24). A sign test needs no assumption about the shape of the distribution, which matters here because shares
are skewed (most electrodes sit a little below an equal share, a few sit far above).

**Correction across electrodes.** 35 electrodes means 35 tests, so about 2 would pass p < 0.05 by chance. Two
corrections are reported:

- **Benjamini-Hochberg** (`benjamini_hochberg.m`): adjusted q < 0.05 keeps the expected share of false findings
  among the electrodes called significant at 5% or less. One ring in panels B and C.
- **Holm** (`holm_bonferroni.m`): adjusted p < 0.05 keeps the chance of even one false finding at 5% or less.
  Stricter. Two rings.

Both are tested on worked examples in `tests/test_stats.m`. A simulation in `tests/test_global_coherence.m`
checks that scaled participation finds channels that share a rhythm and not a channel that is only louder.

</details>

**Scaled matrix (panel B).** Red is above an equal share, blue below.

| Electrode | Median participation | Children above an equal share | BH q | Holm p |
|---|---|---|---|---|
| **AF4** | 1.74 | 20 of 20 | < 0.001 | < 0.001 |
| F6 | 1.30 | 18 of 23 | 0.046 | 0.31 |
| F8 | 1.24 | 18 of 22 | 0.030 | 0.13 |
| FC2 | 1.19 | 18 of 23 | 0.046 | 0.31 |
| Centro-parietal, first right of CPz | 0.77 | 4 of 20 | 0.046 | 0.32 |
| C4 | 0.62 | 2 of 23 | < 0.001 | 0.002 |
| Centro-parietal, second right of CPz | 0.53 | 4 of 21 | 0.042 | 0.22 |
| P5 | 0.49 | 2 of 20 | 0.004 | 0.013 |
| C6 | 0.45 | 0 of 22 | < 0.001 | < 0.001 |

Every other electrode is not distinguishable from an equal share. (Centro-parietal electrodes are named by position
because their standard labels look like subject codes, as on the [topoplots](topoplots.md) page.) The shared alpha pattern sits over the right
frontal scalp, around AF4. AF4 is the only electrode above an equal share that survives the strict correction,
and it is above in every child who has it. Right central and parietal electrodes carry the least. The left
frontal electrodes (F3, F5, AF3, Fp1) carry close to an equal share.

**Raw matrix (panel C).** Without scaling, participation follows power. Fp2, Fpz, AF7, AF4 and AF8, where alpha
power is highest, are above an equal share (up to 3.6 times it at AF4). 20 electrodes are below, 23 of the 35
survive Holm. This is the map the published method draws, and it overstates how concentrated the pattern is.
Comparing B with C separates the two: the frontal pole is mostly loud, while AF4 and its right frontal neighbours
are both loud and coordinated.

## 3. Does the electrode set change the group result? (panel D)

Each child's global coherence was recomputed on six sets. The median is taken entry by entry, so a set's block
matrices are submatrices of the full ones, and every set uses exactly the same windows and medians (tested in
`testSubsetOfElectrodesIsASubmatrix`). With each child's own electrodes the values match the primary result to
10⁻¹⁰ (checked in the code).

| Set | Electrodes | Children | Control | CP | CP − Control (95% CI) | p | Spearman with primary |
|---|---|---|---|---|---|---|---|
| Each child's clean electrodes (primary) | 23–35 | 24 | 0.43 | 0.38 | −0.050 (−0.115 to +0.019) | 0.14 | 1 |
| The same without the outer ring | up to 26 | 24 | 0.44 | 0.38 | −0.062 (−0.130 to +0.014) | 0.11 | 0.79 |
| 23 random electrodes in every child | 23 | 24 | 0.46 | 0.41 | −0.050 (−0.121 to +0.024) | 0.16 | 0.96 |
| Clean in all children kept | 23 | 16 | 0.46 | 0.40 | −0.055 (−0.131 to +0.089) | 0.53 | 0.95 |
| Clean in all children kept | 14 | 20 | 0.50 | 0.51 | +0.014 (−0.110 to +0.081) | 0.90 | 0.78 |
| Clean in all 24 children | 5 | 24 | 0.65 | 0.63 | −0.019 (−0.122 to +0.073) | 0.56 | 0.74 |

Alpha band, `median_permutation_test.m` (10,000 shuffles, CI resampling children). Delta and theta for every set are
in `gc_electrode_sets.csv`. None differs between the groups.

- **The outer ring.** At the edge of the head the Laplacian is one-sided, so edge electrodes keep more of the
  widespread, volume-conducted signal that can raise coherence. The outer ring is the electrodes with template
  radius above 0.45: Fp1, Fp2, Fpz, AF7, AF8, F8, O1, O2 and PO7. Dropping them raises global coherence a little in
  both groups and leaves the difference where it was (−0.062).
- **Equal electrode counts.** 23 random electrodes in every child, averaged over 50 draws, gives the same
  difference as the primary result (−0.050). So the different electrode counts between children don't drive it.
- **Common sets.** A common set means losing children, and the CIs widen to match. The 16-child set with 23
  electrodes gives the same difference as the primary result. The 14- and 5-electrode sets give smaller ones.
  Neither includes AF4 (clean in 20 children), the electrode that carries the shared pattern most. On 5 electrodes
  global coherence is about 0.65 in both groups. That is mostly the floor of a 5 × 5 matrix, not a whole-scalp
  measure.

## Recommendation

- **Keep each child's own clean electrodes** for the primary global coherence. It keeps all 24 children and every
  usable electrode. The equal-count check shows the different counts don't change the result.
- **Report the equal-count and no-outer-ring sets as checks.** They agree with the primary result.
- **Describe the shared alpha pattern as right frontal, centred on AF4,** from the scaled matrix (panel B), not from
  the raw maps. The raw maps mostly show where alpha is loud.
- **Don't use a set clean in all 24 children.** At 5 electrodes it is no longer a whole-scalp measure.

## Limitations

- **Template positions.** Electrode positions and the outer ring come from the standard 10-5 template, not from
  each child's measured cap.
- **Children differ by electrode.** Each sign test uses the children who have that electrode clean (19 to 24), so
  the electrodes are not tested on exactly the same children.
- **Scaling doesn't remove all of power's effect.** A louder electrode has less noise relative to its signal and
  so shows its coordination more clearly. Part of AF4's share may come from that.
- **Dropping children is not random.** The common sets drop the children with the most unusable electrodes, and
  those children may differ in other ways.
- **Alpha only for participation.** Delta and theta participation can be read from `child_gc.csv` the same way. The
  group comparison on each set covers all three bands.

---
[← global_coherence](global_coherence.md)
