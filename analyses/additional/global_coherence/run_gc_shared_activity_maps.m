function S = run_gc_shared_activity_maps()
%RUN_GC_SHARED_ACTIVITY_MAPS Scalp maps of how much of each electrode's activity is in the shared pattern.
%   The spatial coherence maps (|u_1|^2, run_gc_group_topoplots) show where the shared pattern
%   sits, but not how strong it is: |u_1|^2 sums to 1 in every child, so a weak shared pattern
%   and a strong one with the same shape give the same map. These maps show strength.
%
%   On the scaled matrix (every channel at unit power, gc_normalize), the leading mode explains
%       share_c = lambda_1 |u_1,c|^2
%   of electrode c's activity, a number between 0 and 1: 0.4 means 40% of that electrode's
%   activity at that frequency belongs to the one pattern shared across the scalp. The mean of
%   share_c over electrodes is lambda_1 / N, the global coherence of the scaled matrix (exactly,
%   when no eigenvalue is negative). Here the median matrix has small negative eigenvalues, so
%   the mean sits a little above the scaled global coherence (by up to 0.10) but tracks it
%   closely (Spearman 0.99 across children, printed when run). So a group with lower global
%   coherence has lower values on the map, and the map shows where on the scalp it sits.
%
%   lambda_1 comes from the same block median and eigendecomposition as the primary result
%   (gc_fourier, gc_cross_spectra, gc_normalize). Values are averaged over the 6 blocks and the
%   band. "alphaPeak" uses each child's own alpha peak (the highest global coherence between 7
%   and 14 Hz, +/- 0.5 Hz), because the peaks sit at different frequencies in different
%   children. Group medians, then CP - Control as Hedges' g with the spatial cluster test
%   (draw_group_effect_rows, as in every scalp map of this repository).
%
%   Writes gc_shared_activity_maps.png, gc_shared_activity_maps.csv and the per-electrode
%   values gc_shared_activity.csv in outputs/additional/global_coherence.
    outDir = fullfile(project_paths().outputsDir, 'additional', 'global_coherence');
    cohort = get_cohort();
    [~, ~, Sgc] = load_child_gc(cohort);
    s = gc_settings();
    edges = state_space_bands();
    Bp = load_channel_band_power(cohort);
    channels = group_channel_map(Bp, 'alpha', topoplot_channel_rules()).channel;
    freq = Sgc.freq(:)';
    inPeak = freq >= 7 & freq <= 14;  fp = freq(inPeak);
    [~, k] = max(Sgc.gc(:, inPeak), [], 2);  peakHz = fp(k);

    rows = cell(height(cohort), 1);
    check = nan(height(cohort), 2);
    for i = 1:height(cohort)
        id = string(cohort.subjectID(i));
        D = load(cohort.dataFile(i));
        data = double(D.data);
        if size(data, 1) < size(data, 2), data = data'; end
        labels = string(D.HDR.label(:));
        clean = Bp.channel(Bp.subjectID == id & Bp.isUsable);
        use = find(ismember(labels, channels) & ismember(labels, clean));
        X = gc_fourier(data(:, use), D.HDR.frequency(1), s);
        Cn = gc_normalize(gc_cross_spectra(X, s));
        [nC, ~, nF, nB] = size(Cn);
        share = zeros(nC, nF, nB);  gcN = zeros(nF, nB);
        for b = 1:nB
            for f = 1:nF
                A = Cn(:, :, f, b);  A = (A + A') / 2;
                [V, E] = eig(A, 'vector');
                [~, o] = max(abs(E));
                share(:, f, b) = abs(E(o)) * abs(V(:, o)).^2;
                gcN(f, b) = abs(E(o)) / sum(abs(E));
            end
        end
        share = mean(share, 3);                       % electrodes x frequencies
        T = table(repmat(id, nC, 1), repmat(string(cohort.groupLabel(i)), nC, 1), labels(use), true(nC, 1), ...
            'VariableNames', {'subjectID', 'groupLabel', 'channel', 'isUsable'});
        for e = 1:numel(edges)
            in = freq >= edges(e).lowHz & freq <= edges(e).highHz;
            T.(edges(e).name) = mean(share(:, in), 2);
        end
        T.alphaPeak = mean(share(:, abs(freq - peakHz(i)) <= 0.5), 2);
        alphaIn = freq >= 8 & freq <= 13;
        check(i, :) = [mean(T.alpha), mean(gcN(alphaIn, :), 'all')];   % mean share vs scaled global coherence
        rows{i} = T;
        fprintf('%2d/%d %s: alpha share, mean over electrodes %.3f (scaled global coherence %.3f)\n', i, height(cohort), id, check(i, :));
    end
    W = vertcat(rows{:});
    fprintf('Mean share vs scaled global coherence across children: Spearman %.3f, largest difference %.3f\n', ...
        corr(check(:, 1), check(:, 2), 'type', 'Spearman'), max(abs(check(:, 1) - check(:, 2))));
    writetable(W, fullfile(outDir, 'gc_shared_activity.csv'));
    bands = ["alpha" "alphaPeak" "theta" "delta"];
    labels = ["ALPHA, 8-13 Hz", "ALPHA at each child's own peak", "THETA, 4-8 Hz", "DELTA, 1-4 Hz"];
    figTitle = {'Share of each electrode''s activity carried by the shared pattern, \lambda_1 |u_1|^2 on the scaled matrix', ...
        'Group medians (12 Control, 12 CP); its mean over electrodes tracks the global coherence of the scaled matrix; CP - Control as Hedges'' g'};
    S = draw_group_effect_rows(W, bands, labels, repmat("share of the electrode's activity", 1, numel(bands)), ...
        figTitle, fullfile(outDir, 'gc_shared_activity_maps.png'));
    writetable(S, fullfile(outDir, 'gc_shared_activity_maps.csv'));
end
