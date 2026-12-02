# Global coherence

**Aim.** To measure how much of the activity at each frequency is shared across the whole montage, where on the
scalp that shared activity sits, and whether CP and Control differ, following Cornelissen et al. 2018.

The full explanation, results and every check are in [docs/global_coherence.md](../../../docs/global_coherence.md).
Which electrodes it uses, which carry it, and whether the choice matters: [docs/gc_electrodes.md](../../../docs/gc_electrodes.md).
This README lists the files and how to run them.

## Run
After `run_all.m` (stage 01 gives the epochs) and the topoplots (they give the electrodes and which are clean in
each child):

```matlab
run('analyses/additional/global_coherence/run_global_coherence.m')
```

The per-child computation runs once (about 20 minutes) and is saved to `child_gc.mat`. Every later step reads it,
and it is recomputed only when the data, the settings or the code that makes it change (`load_child_gc.m`).
Outputs go to `outputs/additional/global_coherence/`. Needs EEGLAB and the `topoplots/` folder on the path.

## The method in four steps

| Step | File | What it does |
|---|---|---|
| Settings | `gc_settings.m` | 2 s non-overlapping windows, multitaper TW 2 / K 3, median over blocks of 10 windows, 0–30 Hz |
| 1. Fourier | `gc_fourier.m` | Each window is detrended and tapered; Fourier coefficients for every channel and taper |
| 2. Cross-spectra | `gc_cross_spectra.m` | Each window's cross-spectral matrix (mean over tapers), then the median of the real and imaginary parts of every entry over each block of 10 windows |
| 3. Decomposition | `gc_decompose.m` | Global coherence λ<sub>max</sub> / Σλ and the leading eigenvector at each frequency and block |
| All three | `global_coherence_cornelissen.m` | Runs steps 1–3 on one recording |
| Check only | `gc_normalize.m` | Scales every channel to unit power first (the coherency matrix), to separate coordination from power |

## Results and checks

| File | Output |
|---|---|
| `compute_child_gc.m`, `load_child_gc.m` | Every child: global coherence, spatial coherence and every check (`child_gc.mat`, `child_gc.csv`) |
| `run_gc_spectrum.m` | Global coherence 0.5–30 Hz per group with CIs and the cluster test; one value per child per band (`gc_spectrum.png`, `gc_band_statistics.csv`) |
| `gc_band_statistics.m` | The band comparison: difference of medians, 95% CI resampling children, permutation p, Hedges' g |
| `run_gc_group_topoplots.m` | Spatial coherence maps, Control, CP, CP − Control (`gc_group_topoplots.png`) |
| `plot_gc_coherograms.m` | Global coherence over time and frequency for every child (`gc_coherograms.png`) |
| `plot_gc_by_age.m` | One alpha map per child, youngest to oldest (`gc_alpha_by_age_<group>.png`) |
| `run_gc_state_space_maps.m` | The stage 06 state-space model at every electrode, maps at ages 11–15 (`gc_state_space_alpha_maps.png`) |
| `run_gc_estimator_simulation.m` | Simulated recordings with known global coherence (`gc_estimator_simulation.csv`) |
| `run_gc_validation.m` | Simulation, no-shared-activity level, the group comparison under 8 variations, split-half reliability, electrode count, negative eigenvalues (`gc_validation.png`, `gc_robustness.csv`) |
| `run_gc_power_check.m` | Do the spatial maps follow power? The same maps with every channel scaled to unit power (`gc_power_check.png`, `gc_normalized_group_topoplots.png`) |
| `run_gc_conditional_bootstrap.m` | The group comparison conditional on these 24 children, the counterpart of the published MFDB bootstrap: each child's recording resampled 2,000 times, by whole blocks or by windows re-split without replacement (`gc_conditional_bootstrap_<scheme>.png`, `.csv`). Seconds for blocks, about 20 minutes on 10 cores for windows |
| `run_gc_shared_activity_maps.m` | Scalp maps of the share of each electrode's activity carried by the shared pattern, λ<sub>1</sub>\|u<sub>1</sub>\|² on the scaled matrix, which unlike \|u<sub>1</sub>\|² shows strength (`gc_shared_activity_maps.png`, `gc_shared_activity.csv`). About 2 minutes |
| `run_gc_corroboration.m` | Peak-aligned spectra, each child's peak value and frequency, and alpha global coherence against F3 alpha power and F3–F4 coherence (`gc_corroboration.png`, `.csv`). Seconds |
| `run_gc_electrode_choice.m` | Which electrodes are clean in every child, which carry the shared alpha pattern (sign test per electrode, Benjamini-Hochberg and Holm corrections), and the group result on six electrode sets (`gc_electrode_choice.png`, `gc_electrode_choice.csv`, `gc_electrode_sets.csv`) |

## Tests
`tests/test_global_coherence.m` checks every step on simulated data: a shared rhythm is found on the right channels,
a known global coherence is recovered, the median and mean are taken entry by entry, the equal-electrode shortcut
equals a direct computation, the surrogate keeps each channel's power and removes shared activity, eigenvalues match
the published code's singular values, the scaled matrix ignores channel gain, and scaled participation finds
channels that share a rhythm rather than a channel that is only louder.

The reproductions of the earlier code (Cornelissen's published `GlobalCoherence.m` and the thesis `GC_eig.m`) need
code that is not in this repository. They are reported in the docs page.

All of this is an additional analysis. The primary analyses do not change.
