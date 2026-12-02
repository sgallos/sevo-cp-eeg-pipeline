%% run_global_coherence
% Every global coherence result and check, in order. Run after run_all.m (stage 01 gives the
% epochs) and the topoplots (they give the electrodes and which are clean in each child):
%   run('analyses/additional/global_coherence/run_global_coherence.m')
% The per-child computation is done once and saved (child_gc.mat); later sections reuse it.
% Outputs: outputs/additional/global_coherence/. Method and results: docs/global_coherence.md.

repoRoot = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
addpath(repoRoot);
setup_project();
addpath(fullfile(repoRoot, 'analyses', 'additional', 'topoplots'));
addpath(fullfile(repoRoot, 'analyses', 'additional', 'global_coherence'));

%% 1. Every child: global coherence, spatial coherence and the checks (about 15 minutes once)
load_child_gc(get_cohort());

%% 2. Results: spectrum and band values, group maps, coherograms, maps by child and by age
run_gc_spectrum();
run_gc_group_topoplots();
plot_gc_coherograms();
plot_gc_by_age('alpha', 'Control');
plot_gc_by_age('alpha', 'CP');
run_gc_state_space_maps(11:15, 'alpha');
close all;

%% 3. Checks: the validation figure and the power check (runs the simulation with known global coherence first
% if gc_estimator_simulation.mat is missing; run_gc_estimator_simulation() redoes it)
run_gc_validation();
run_gc_power_check();
close all;

%% 4. Inference conditional on these children (about 20 minutes on 10 cores) and the choice of electrodes
run_gc_conditional_bootstrap("blocks");               % seconds
run_gc_conditional_bootstrap("withoutReplacement");   % about 20 minutes
run_gc_electrode_choice();
run_gc_corroboration();
run_gc_shared_activity_maps();
close all;
