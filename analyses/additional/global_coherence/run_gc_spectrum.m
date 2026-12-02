function stats = run_gc_spectrum()
%RUN_GC_SPECTRUM Global coherence from 0.5 to 30 Hz in each group, and one value per child per band.
%   Top: the group median global coherence at each frequency with a 95% CI that resamples
%   children (subject_bootstrap_ci), the level expected with no shared activity between
%   electrodes (grey, from each child's window-shuffle surrogates; see compute_child_gc), and
%   the frequency ranges where the groups differ by the cluster permutation test
%   (cluster_permutation_test: Welch t, 5,000 shuffles of children).
%   Bottom: each child's global coherence in delta, theta and alpha, with the difference of
%   group medians, its 95% CI resampling children, a permutation p (median_permutation_test)
%   and Hedges' g.
%   Writes gc_spectrum.png, gc_band_statistics.csv and gc_spectrum_clusters.csv.
    outDir = fullfile(project_paths().outputsDir, 'additional', 'global_coherence');
    cohort = get_cohort();
    [~, G, S] = load_child_gc(cohort);
    keep = S.freq >= 0.5;  freq = S.freq(keep)';
    isCP = S.groupLabel == "CP";
    cp = S.gc(isCP, keep);  ctrl = S.gc(~isCP, keep);
    boot = subject_bootstrap_ci(cp, ctrl, struct('statFn', @median));
    clusters = cluster_permutation_test(cp, ctrl, freq);
    writetable(clusters.clusters, fullfile(outDir, 'gc_spectrum_clusters.csv'));
    stats = gc_band_statistics(G);
    writetable(stats, fullfile(outDir, 'gc_band_statistics.csv'));

    c = group_colors();
    edges = state_space_bands();
    fig = figure('Color', 'w', 'Position', [60 60 1250 860], 'Visible', 'off');
    tl = tiledlayout(fig, 2, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
    ax = nexttile(tl, [1 3]);  hold(ax, 'on');
    yl = [0 0.65];
    for b = 1:numel(edges)
        patch(ax, [edges(b).lowHz edges(b).highHz edges(b).highHz edges(b).lowHz], [yl(1) yl(1) yl(2) yl(2)], ...
            [0.5 0.5 0.5], 'FaceAlpha', 0.05 * b, 'EdgeColor', 'none', 'HandleVisibility', 'off');
        text(ax, mean([edges(b).lowHz edges(b).highHz]), yl(2) - 0.02, edges(b).name, 'HorizontalAlignment', 'center', ...
            'FontSize', 10, 'Color', [0.35 0.35 0.35]);
    end
    nullMid = median(S.null(:, keep), 1);  null95 = median(S.null95(:, keep), 1);
    fill(ax, [freq fliplr(freq)], [zeros(size(freq)) fliplr(null95)], [0.6 0.6 0.6], 'FaceAlpha', 0.35, ...
        'EdgeColor', 'none', 'DisplayName', 'No shared activity: 95th percentile (median child)');
    plot(ax, freq, nullMid, ':', 'Color', [0.3 0.3 0.3], 'LineWidth', 1.5, 'DisplayName', 'No shared activity: mean (median child)');
    fill(ax, [freq fliplr(freq)], [boot.ciB(1, :) fliplr(boot.ciB(2, :))], c.controlFill, 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'HandleVisibility', 'off');
    fill(ax, [freq fliplr(freq)], [boot.ciA(1, :) fliplr(boot.ciA(2, :))], c.cpFill, 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'HandleVisibility', 'off');
    plot(ax, freq, boot.estimateB, '-', 'Color', c.controlLine, 'LineWidth', 2.2, 'DisplayName', sprintf('Control median (n = %d)', sum(~isCP)));
    plot(ax, freq, boot.estimateA, '-', 'Color', c.cpLine, 'LineWidth', 2.2, 'DisplayName', sprintf('CP median (n = %d)', sum(isCP)));
    sig = clusters.clusters(clusters.clusters.p < 0.05, :);
    mask = false(size(freq));
    for k = 1:height(sig), mask = mask | (freq >= sig.xLow(k) & freq <= sig.xHigh(k)); end
    if any(mask)
        y = nan(size(freq));  y(mask) = yl(2) - 0.05;
        plot(ax, freq, y, '-', 'Color', [0.2 0.65 0.2], 'LineWidth', 6, 'DisplayName', 'Cluster permutation test, p < 0.05');
    end
    xlim(ax, [freq(1) freq(end)]);  ylim(ax, yl);  grid(ax, 'on');  box(ax, 'off');
    xlabel(ax, 'Frequency (Hz)');  ylabel(ax, 'Global coherence  \lambda_{max} / \Sigma\lambda');
    title(ax, {'Global coherence, group medians with 95% CI resampling children', cluster_note(clusters.clusters)}, 'FontWeight', 'normal');
    legend(ax, 'Location', 'northeast', 'Box', 'off');

    for b = ["delta" "theta" "alpha"]
        ax = nexttile(tl);  hold(ax, 'on');
        r = stats(stats.band == b, :);
        v = G.("gc_" + b);  nv = G.("gcNull_" + b);
        swarm(ax, 1, v(G.groupLabel == "Control"), c.controlLine);
        swarm(ax, 2, v(G.groupLabel == "CP"), c.cpLine);
        plot(ax, [0.6 2.4], median(nv) * [1 1], ':', 'Color', [0.3 0.3 0.3], 'LineWidth', 1.5);
        text(ax, 2.42, median(nv), 'no shared activity', 'FontSize', 8, 'Color', [0.3 0.3 0.3], 'VerticalAlignment', 'middle');
        e = edges(string({edges.name}) == b);
        xticks(ax, [1 2]);  xticklabels(ax, {'Control', 'CP'});  xlim(ax, [0.4 3.1]);  ylim(ax, [0 0.6]);
        name = char(b);  name(1) = upper(name(1));
        ylabel(ax, sprintf('%s global coherence, %g-%g Hz', name, e.lowHz, e.highHz));
        title(ax, {sprintf('CP - Control: %+.3f (95%% CI %+.3f to %+.3f)', r.difference, r.ciLow, r.ciHigh), ...
            sprintf('permutation p = %.2f, Hedges'' g = %.2f', r.pPermutation, r.g)}, 'FontWeight', 'normal', 'FontSize', 10);
        grid(ax, 'on');  box(ax, 'off');
    end
    title(tl, sprintf('Global coherence (Cornelissen 2018), %d Control and %d CP children', sum(~isCP), sum(isCP)), 'FontWeight', 'bold');
    exportgraphics(fig, fullfile(outDir, 'gc_spectrum.png'), 'Resolution', 200);
    close(fig);
end

function note = cluster_note(clusters)
    if isempty(clusters)
        note = 'Cluster permutation test: no frequency above the cluster threshold';
    else
        [~, k] = min(clusters.p);
        note = sprintf('Cluster permutation test: largest cluster %.1f-%.1f Hz, p = %.2f', clusters.xLow(k), clusters.xHigh(k), clusters.p(k));
    end
end

function swarm(ax, x, v, colour)
    jitter = linspace(-0.15, 0.15, numel(v));
    rng(1);  jitter = jitter(randperm(numel(v)));
    scatter(ax, x + jitter, v, 46, colour, 'filled', 'MarkerEdgeColor', 'k');
    plot(ax, x + [-0.25 0.25], median(v) * [1 1], 'k-', 'LineWidth', 2);
end
