# Methods

Each page describes one stage of the pipeline: what it computes, its parameters and equations,
and its results. Code links point to the exact files and lines in this repository.

Every figure is in the **[figure gallery](figures.md)**, where the figures intended for publication are tagged.

| Page | Question addressed |
|---|---|
| [Stage 01: single-subject spectrum and its uncertainty](01_subject_spectra.md) | For each child, what is the F3 power spectrum, and how precisely is it estimated from a 2-minute recording? |
| [Stage 02: band power per subject and cohort definition](02_cohort.md) | How is each child's spectrum reduced to delta, theta and alpha band power, and which children meet the inclusion criteria? |
| [Stage 03: group spectra, CP vs Control (Figs 1–2)](03_power_spectra.md) | What does the typical CP spectrum look like next to the typical control spectrum, and at which frequencies do they differ? |
| [Stage 04: alpha power vs age (additional Figs A1–A2)](04_age_trajectories.md) | How does alpha power change with age in each group, and how big is the CP − Control gap at each age? |
| [Stage 05: F3–F4 coherence (interhemispheric frontal coupling)](05_coherence.md) | How strongly do the left (F3) and right (F4) frontal signals move together at each frequency, and is that coupling different in CP? |
| [Stage 06: state-space model of the age trajectory (Figs 3–4)](06_state_space_model.md) | How does band power change smoothly with age in each group, and how big is the CP − Control gap at each age, using all 24 children at once? |
| [Stage 07: age-varying spectrograms (Figs 5–6)](07_age_varying_spectrogram.md) | What does the whole F3 spectrum (1–30 Hz) look like at each age, for controls and for CP? A descriptive picture, no statistical test. |
| [Additional analysis: subject-level inference](additional_subject_level_inference.md) | Do the group differences generalize to new children? Confidence intervals that resample children, cluster permutation tests, and an age-adjusted regression over all children. |
| [Additional analysis: state-space smoothness grid](additional_ssm_smoothness_grid.md) | How sensitive is the state-space result to the smoothness setting? A grid of settings evaluated by profile likelihood. |
| [Additional analysis: coherence counterparts of the power figures](additional_coherence_state_space.md) | Does F3–F4 coherence show the same group differences as power? The coherence counterpart of each non-MFDB power figure (state-space model, coherograms and alpha coherence vs age). |
| [Topoplots: alpha and theta across the scalp](topoplots.md) | How are alpha and theta spread over the scalp, and where do CP and Control differ? Group and by-age scalp maps, frontal vs occipital and electrode-by-electrode tests, and alpha across age. |
| [Global coherence: how much of the scalp moves together?](global_coherence.md) | How much of the activity is shared across all electrodes, where does it sit, and do CP and Control differ? Global coherence following Cornelissen et al. 2018: spectra, inference conditional on these children and resampling children, coherograms, scalp maps of where the shared pattern sits and how much activity it carries, other views that corroborate the result, and a check of every step. |
| [Global coherence electrodes: which ones to use, and which ones carry it](gc_electrodes.md) | Which electrodes should global coherence use, which of them carry the shared activity, and does the choice change the CP vs Control result? Availability in every child, a sign test per electrode with false discovery rate and family-wise corrections, and the group result on six electrode sets. |

<sub>These pages are generated from the authors' working notes. Edit the notes, not these files.</sub>
