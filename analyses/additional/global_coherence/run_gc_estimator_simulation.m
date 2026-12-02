function out = run_gc_estimator_simulation()
%RUN_GC_ESTIMATOR_SIMULATION How the estimator behaves when the true global coherence is known.
%   Simulated recordings with the cohort's shape (120 s at 256 Hz) and N electrodes: one shared
%   broadband source of power P added to every electrode, plus independent unit-power noise.
%   The cross-spectral matrix is then P*1*1' + I at every frequency, so the true global
%   coherence is known exactly:
%       GC_true = (P*N + 1) / (P*N + N)
%   It is 1/N with no shared source (P = 0) and approaches 1 as P grows. Each recording is
%   analysed exactly as the children are (gc_settings), with the block median (primary) and the
%   block mean, and also with the window-shuffle surrogate of compute_child_gc. Estimates are
%   the mean over 1-30 Hz. N = 23 and 35 are the smallest and largest electrode counts in the
%   cohort. Saves gc_estimator_simulation.mat and .csv; figures are drawn by run_gc_validation.
    outDir = fullfile(project_paths().outputsDir, 'additional', 'global_coherence');
    if ~exist(outDir, 'dir'), mkdir(outDir); end
    Fs = 256;  T = 120 * Fs;  nRep = 10;
    Ns = [23 35];  powers = [0 0.005 0.01 0.02 0.05 0.1 0.2 0.5 1 3];
    s = gc_settings();  sMean = s;  sMean.combine = "blockMean";
    rng(mfdb_config().randomSeed);
    rows = {};
    for N = Ns
        for P = powers
            [med, mn, sh] = deal(zeros(nRep, 1));
            for r = 1:nRep
                data = sqrt(P) * randn(T, 1) * ones(1, N) + randn(T, N);
                [X, freq] = gc_fourier(data, Fs, s);
                band = freq >= 1 & freq <= 30;
                D = gc_decompose(gc_cross_spectra(X, s));     med(r) = mean(D.gc(band, :), 'all');
                D = gc_decompose(gc_cross_spectra(X, sMean)); mn(r) = mean(D.gc(band, :), 'all');
                Xs = X;
                for c = 1:N, Xs(:, c, :, :) = X(:, c, :, randperm(size(X, 4))); end
                D = gc_decompose(gc_cross_spectra(Xs, s));    sh(r) = mean(D.gc(band, :), 'all');
            end
            rows{end + 1} = table(N, P, (P * N + 1) / (P * N + N), mean(med), std(med), mean(mn), std(mn), mean(sh), ...
                'VariableNames', {'N', 'P', 'gcTrue', 'gcMedian', 'gcMedianSD', 'gcMean', 'gcMeanSD', 'gcShuffled'}); %#ok<AGROW>
            fprintf('N = %d, P = %.3f: true %.3f, block median %.3f, block mean %.3f, shuffled %.3f\n', ...
                N, P, rows{end}.gcTrue, rows{end}.gcMedian, rows{end}.gcMean, rows{end}.gcShuffled);
        end
    end
    out = vertcat(rows{:});
    writetable(out, fullfile(outDir, 'gc_estimator_simulation.csv'));
    save(fullfile(outDir, 'gc_estimator_simulation.mat'), 'out');
end
