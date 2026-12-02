function T = run_gc_power_check()
%RUN_GC_POWER_CHECK How much of the spatial coherence maps is simply where power is?
%   Global coherence (Cornelissen 2018, Cimenser 2011) decomposes the unscaled cross-spectral
%   matrix, so a channel with more power carries more of the leading eigenvector. This check
%   compares, electrode by electrode, the group median |u_1|^2 with the group median band power
%   of the topoplots (Spearman correlation over the drawn electrodes), for the primary matrix and
%   for the matrix scaled to unit power on every channel (gc_normalize, thesis GC_eig method 2).
%   Figures:
%     gc_power_check.png                  top: |u_1|^2 against power, per band, both matrices;
%                                         bottom: global coherence spectra of the scaled matrix
%     gc_normalized_group_topoplots.png   the group maps of the scaled matrix, in the layout of
%                                         gc_group_topoplots.png
%   Writes gc_power_check.csv (one row per band) and returns it.
    outDir = fullfile(project_paths().outputsDir, 'additional', 'global_coherence');
    cohort = get_cohort();
    [W, G, S] = load_child_gc(cohort);
    B = load_channel_band_power(cohort);
    opts = topoplot_channel_rules();
    bands = ["alpha" "theta" "delta"];
    c = group_colors();
    fig = figure('Color', 'w', 'Position', [40 40 1500 900], 'Visible', 'off');
    tl = tiledlayout(fig, 2, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
    T = table();
    for b = bands
        Mp = group_channel_map(B, char(b), opts);
        Mu = group_channel_map(W, char(b), opts);
        Mn = group_channel_map(W, char(b + "Normalized"), opts);
        [~, iu] = ismember(Mp.channel, Mu.channel);  [~, in] = ismember(Mp.channel, Mn.channel);
        keep = iu > 0 & in > 0;
        power = (Mp.Control(keep) + Mp.CP(keep)) / 2;
        u = (Mu.Control(iu(keep)) + Mu.CP(iu(keep))) / 2;
        un = (Mn.Control(in(keep)) + Mn.CP(in(keep))) / 2;
        rhoU = corr(power, u, 'Type', 'Spearman');  rhoN = corr(power, un, 'Type', 'Spearman');
        [~, top] = max(u);  [~, topN] = max(un);  ch = Mp.channel(keep);
        T = [T; table(b, sum(keep), rhoU, rhoN, ch(top), ch(topN), 'VariableNames', ...
            {'band', 'nElectrodes', 'rhoPrimary', 'rhoNormalized', 'topPrimary', 'topNormalized'})]; %#ok<AGROW>
        ax = nexttile(tl, find(bands == b));  hold(ax, 'on');
        yyaxis(ax, 'left');
        scatter(ax, power, u, 36, [0.15 0.15 0.15], 'filled');  ylabel(ax, '|u_1|^2, unscaled (primary)');
        yyaxis(ax, 'right');
        scatter(ax, power, un, 36, [0.85 0.4 0.1]);  ylabel(ax, '|u_1|^2, channels scaled to unit power');
        ax.YAxis(1).Color = [0.15 0.15 0.15];  ax.YAxis(2).Color = [0.85 0.4 0.1];
        xlabel(ax, sprintf('%s power, group median (dB)', b));  grid(ax, 'on');
        title(ax, {sprintf('%s: one dot per electrode (%d)', b, sum(keep)), ...
            sprintf('Spearman \\rho with power: unscaled %.2f, scaled %.2f', rhoU, rhoN)}, 'FontWeight', 'normal');
    end
    writetable(T, fullfile(outDir, 'gc_power_check.csv'));

    keepF = S.freq >= 0.5;  f = S.freq(keepF)';  isCP = S.groupLabel == "CP";
    ax = nexttile(tl, [1 3]);  hold(ax, 'on');
    nul = median(S.nullNormalized(:, keepF), 1);
    plot(ax, f, nul, ':', 'Color', [0.3 0.3 0.3], 'LineWidth', 1.5, 'DisplayName', 'No shared activity (median child)');
    boot = subject_bootstrap_ci(S.normalized(isCP, keepF), S.normalized(~isCP, keepF), struct('statFn', @median));
    fill(ax, [f fliplr(f)], [boot.ciB(1, :) fliplr(boot.ciB(2, :))], c.controlFill, 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'HandleVisibility', 'off');
    fill(ax, [f fliplr(f)], [boot.ciA(1, :) fliplr(boot.ciA(2, :))], c.cpFill, 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'HandleVisibility', 'off');
    plot(ax, f, boot.estimateB, '-', 'Color', c.controlLine, 'LineWidth', 2, 'DisplayName', 'Control median');
    plot(ax, f, boot.estimateA, '-', 'Color', c.cpLine, 'LineWidth', 2, 'DisplayName', 'CP median');
    clusters = cluster_permutation_test(S.normalized(isCP, keepF), S.normalized(~isCP, keepF), f);
    best = 'no frequency above the cluster threshold';
    if ~isempty(clusters.clusters)
        [~, k] = min(clusters.clusters.p);
        best = sprintf('largest cluster %.1f-%.1f Hz, p = %.2f', clusters.clusters.xLow(k), clusters.clusters.xHigh(k), clusters.clusters.p(k));
    end
    xlim(ax, [f(1) f(end)]);  grid(ax, 'on');  xlabel(ax, 'Frequency (Hz)');  ylabel(ax, 'Global coherence, scaled matrix');
    legend(ax, 'Location', 'northeast', 'Box', 'off');
    title(ax, {'Global coherence with every channel scaled to unit power, group medians with 95% CI resampling children', ...
        ['Cluster permutation test: ' best]}, 'FontWeight', 'normal');
    title(tl, 'Check: do the spatial coherence maps follow power?', 'FontWeight', 'bold');
    exportgraphics(fig, fullfile(outDir, 'gc_power_check.png'), 'Resolution', 200);
    close(fig);

    edges = state_space_bands();
    rows = ["alpha" "delta" "theta"];
    labels = arrayfun(@(r) sprintf('%s, %g-%g Hz', upper(r), edges(string({edges.name}) == r).lowHz, ...
        edges(string({edges.name}) == r).highHz), rows, 'UniformOutput', false);
    Wn = W;
    for r = rows, Wn.(r) = W.(r + "Normalized"); end
    draw_group_effect_rows(Wn, rows, string(labels), repmat("|u_1|^2, channels scaled to unit power", 1, 3), ...
        {'Check: spatial coherence with every channel scaled to unit power (coherency matrix), group medians', ...
        'CP - Control as Hedges'' g with the spatial cluster test'}, fullfile(outDir, 'gc_normalized_group_topoplots.png'));
end
