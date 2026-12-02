function R = run_gc_validation()
%RUN_GC_VALIDATION The checks behind the global coherence results, in one figure and one table.
%   A  Simulation with known global coherence (run_gc_estimator_simulation): how far the
%      estimate sits from the truth, and the level with no shared activity.
%   B  Each child's global coherence against its own no-shared-activity level (window-shuffle
%      surrogates, compute_child_gc).
%   C  The CP - Control comparison under every variation of the method: difference of group
%      medians with a 95% CI resampling children and a permutation p (median_permutation_test).
%   D  First minute against second minute (split-half reliability), Spearman correlation.
%   E  Global coherence against the number of electrodes, before and after equalising it.
%   F  Negative eigenvalues left by the entry-wise median, by frequency.
%   Writes gc_validation.png and gc_robustness.csv; returns the robustness table and the
%   split-half and electrode-count correlations.
    outDir = fullfile(project_paths().outputsDir, 'additional', 'global_coherence');
    cohort = get_cohort();
    [~, G, S] = load_child_gc(cohort);
    simFile = fullfile(outDir, 'gc_estimator_simulation.mat');
    if ~isfile(simFile), run_gc_estimator_simulation(); end
    sim = load(simFile).out;
    c = group_colors();  isCP = G.groupLabel == "CP";

    variants = {"", "Primary: block median (Cornelissen 2018)";
        "Mean", "Block mean (Cimenser 2011, thesis GC_eig)";
        "Published", "Published 2015 code settings";
        "Positive", "Negative eigenvalues set to 0";
        "EqualN", sprintf("Equal electrodes (%d per child)", S.minElectrodes);
        "FirstHalf", "First minute only";
        "SecondHalf", "Second minute only";
        "Normalized", "Channels scaled to unit power (thesis GC_eig method 2)"};
    bands = ["alpha" "theta" "delta"];
    rows = {};
    for b = bands
        for v = 1:size(variants, 1)
            col = "gc" + variants{v, 1} + "_" + b;
            x = G.(col);
            t = median_permutation_test(x(isCP), x(~isCP));
            rows{end + 1} = table(b, variants{v, 2}, t.medianB, t.medianA, t.difference, t.ci(1), t.ci(2), t.p, ...
                'VariableNames', {'band', 'variant', 'controlMedian', 'cpMedian', 'difference', 'ciLow', 'ciHigh', 'pPermutation'}); %#ok<AGROW>
        end
    end
    robust = vertcat(rows{:});
    writetable(robust, fullfile(outDir, 'gc_robustness.csv'));

    fig = figure('Color', 'w', 'Position', [40 40 1500 900], 'Visible', 'off');
    tl = tiledlayout(fig, 2, 3, 'TileSpacing', 'compact', 'Padding', 'compact');

    % A: simulation
    ax = nexttile(tl);  hold(ax, 'on');
    plot(ax, [0 1], [0 1], 'k-', 'HandleVisibility', 'off');
    styles = {[0.15 0.15 0.15], [0.55 0.55 0.55]};
    Ns = unique(sim.N)';
    for k = 1:numel(Ns)
        r = sim(sim.N == Ns(k), :);
        plot(ax, r.gcTrue, r.gcMedian, 'o-', 'Color', styles{k}, 'MarkerFaceColor', styles{k}, 'LineWidth', 1.4, ...
            'DisplayName', sprintf('N = %d, block median (primary)', Ns(k)));
        plot(ax, r.gcTrue, r.gcMean, 's--', 'Color', styles{k}, 'LineWidth', 1.2, 'DisplayName', sprintf('N = %d, block mean', Ns(k)));
        z = r(r.P == 0, :);
        plot(ax, z.gcTrue, z.gcShuffled, 'p', 'Color', styles{k}, 'MarkerSize', 13, 'MarkerFaceColor', 'w', 'LineWidth', 1.4, ...
            'DisplayName', sprintf('N = %d, window-shuffled, no source', Ns(k)));
    end
    axis(ax, [0 1 0 1]);  axis(ax, 'square');  grid(ax, 'on');
    xlabel(ax, 'True global coherence');  ylabel(ax, 'Estimated (mean over 1-30 Hz)');
    title(ax, {'A. Simulation with known global coherence', '120 s, 256 Hz, one shared source + independent noise'}, 'FontWeight', 'normal');
    legend(ax, 'Location', 'southeast', 'FontSize', 7, 'Box', 'off');

    % B: observed vs no shared activity
    ax = nexttile(tl);  hold(ax, 'on');
    for j = 1:numel(bands)
        obs = G.("gc_" + bands(j));  nul = G.("gcNull_" + bands(j));
        for i = 1:height(G)
            col = c.controlLine;  if isCP(i), col = c.cpLine; end
            plot(ax, j + [-0.18 0.18], [nul(i) obs(i)], '-', 'Color', [col 0.5], 'HandleVisibility', 'off');
        end
        scatter(ax, j - 0.18 + zeros(height(G), 1), nul, 22, [0.5 0.5 0.5], 'filled', 'HandleVisibility', 'off');
        scatter(ax, j + 0.18 + zeros(sum(~isCP), 1), obs(~isCP), 28, c.controlLine, 'filled', 'HandleVisibility', 'off');
        scatter(ax, j + 0.18 + zeros(sum(isCP), 1), obs(isCP), 28, c.cpLine, 'filled', 'HandleVisibility', 'off');
        text(ax, j, 0.62, sprintf('%d of %d above\ntheir 95th pct.', sum(obs > G.("gcNull95_" + bands(j))), height(G)), ...
            'HorizontalAlignment', 'center', 'FontSize', 8);
    end
    xticks(ax, 1:3);  xticklabels(ax, bands);  xlim(ax, [0.5 3.5]);  ylim(ax, [0 0.68]);  grid(ax, 'on');
    ylabel(ax, 'Global coherence');
    title(ax, {'B. Each child: no shared activity (grey, left)', 'against observed (right), joined by a line'}, 'FontWeight', 'normal');

    % C: robustness forest
    ax = nexttile(tl);  hold(ax, 'on');
    nV = size(variants, 1);  offsets = [-0.25 0 0.25];  bandColours = {[0.85 0.33 0.1], [0.47 0.67 0.19], [0.3 0.3 0.75]};
    for j = 1:numel(bands)
        r = robust(robust.band == bands(j), :);
        yy = (1:nV)' + offsets(j);
        plot(ax, [r.ciLow r.ciHigh]', [yy yy]', '-', 'Color', bandColours{j}, 'LineWidth', 1.5, 'HandleVisibility', 'off');
        plot(ax, r.difference, yy, 'o', 'Color', bandColours{j}, 'MarkerFaceColor', bandColours{j}, 'DisplayName', bands(j));
    end
    xline(ax, 0, 'k-', 'HandleVisibility', 'off');
    yticks(ax, 1:nV);  yticklabels(ax, variants(:, 2));  ax.TickLabelInterpreter = 'none';  set(ax, 'YDir', 'reverse');  ylim(ax, [0.5 nV + 0.5]);
    xlabel(ax, 'CP - Control, difference of medians (95% CI)');  grid(ax, 'on');
    legend(ax, 'Location', 'southeast', 'Box', 'off');
    title(ax, {'C. The group comparison under every variation', sprintf('no permutation p below %.2f in any row', min(robust.pPermutation))}, 'FontWeight', 'normal');

    % D: split-half reliability
    ax = nexttile(tl);  hold(ax, 'on');
    plot(ax, [0 0.7], [0 0.7], 'k-');
    scatter(ax, G.gcFirstHalf_alpha(~isCP), G.gcSecondHalf_alpha(~isCP), 40, c.controlLine, 'filled');
    scatter(ax, G.gcFirstHalf_alpha(isCP), G.gcSecondHalf_alpha(isCP), 40, c.cpLine, 'filled');
    rho = corr(G.gcFirstHalf_alpha, G.gcSecondHalf_alpha, 'Type', 'Spearman');
    rhoAll = arrayfun(@(b) corr(G.("gcFirstHalf_" + b), G.("gcSecondHalf_" + b), 'Type', 'Spearman'), bands);
    axis(ax, [0 0.7 0 0.7]);  axis(ax, 'square');  grid(ax, 'on');
    xlabel(ax, 'Alpha global coherence, first minute');  ylabel(ax, 'Second minute');
    title(ax, {'D. Split-half reliability (alpha)', sprintf('Spearman \\rho: alpha %.2f, theta %.2f, delta %.2f', rhoAll)}, 'FontWeight', 'normal');

    % E: electrode count
    ax = nexttile(tl);  hold(ax, 'on');
    scatter(ax, G.nElectrodes(~isCP), G.gc_alpha(~isCP), 40, c.controlLine, 'filled', 'DisplayName', 'Control, all clean electrodes');
    scatter(ax, G.nElectrodes(isCP), G.gc_alpha(isCP), 40, c.cpLine, 'filled', 'DisplayName', 'CP, all clean electrodes');
    scatter(ax, G.nElectrodes, G.gcEqualN_alpha, 40, [0.3 0.3 0.3], 'DisplayName', sprintf('Same child, %d electrodes', S.minElectrodes));
    rN = corr(G.nElectrodes, G.gc_alpha, 'Type', 'Spearman');  rE = corr(G.nElectrodes, G.gcEqualN_alpha, 'Type', 'Spearman');
    grid(ax, 'on');  xlabel(ax, 'Electrodes used');  ylabel(ax, 'Alpha global coherence');
    legend(ax, 'Location', 'southwest', 'FontSize', 8, 'Box', 'off');
    title(ax, {'E. Electrode count', sprintf('Spearman \\rho with count: %.2f, after equalising %.2f', rN, rE)}, 'FontWeight', 'normal');

    % F: negative eigenvalues
    ax = nexttile(tl);  hold(ax, 'on');
    keep = S.freq >= 0.5;  f = S.freq(keep)';
    q = prctile(S.negativeShare(:, keep), [25 50 75], 1);
    fill(ax, [f fliplr(f)], [q(1, :) fliplr(q(3, :))], [0.5 0.5 0.5], 'FaceAlpha', 0.3, 'EdgeColor', 'none');
    plot(ax, f, q(2, :), 'k-', 'LineWidth', 1.6);
    d = max(abs(G.gc_alpha - G.gcPositive_alpha));
    grid(ax, 'on');  xlim(ax, [f(1) f(end)]);  xlabel(ax, 'Frequency (Hz)');  ylabel(ax, 'Share of |eigenvalues| that are negative');
    title(ax, {'F. Negative eigenvalues after the entry-wise median', 'median and IQR over children', ...
        sprintf('setting them to 0 changes alpha GC by at most %.3f', d)}, 'FontWeight', 'normal');

    title(tl, 'Global coherence: checks of each step', 'FontWeight', 'bold');
    exportgraphics(fig, fullfile(outDir, 'gc_validation.png'), 'Resolution', 200);
    close(fig);
    R = struct('robustness', robust, 'splitHalfRho', rhoAll, 'countRho', rN, 'countRhoEqualN', rE, ...
        'bandsForRho', bands);
end
