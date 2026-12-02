function T = run_gc_corroboration()
%RUN_GC_CORROBORATION Do other views of the data tell the same story as the alpha global coherence result?
%   Uses only saved results (child_gc.mat, channel_band_power.csv and the stage 05 subject table),
%   so it takes seconds.
%
%   A. Peak-aligned spectra. Several children have their alpha peak away from 10–11 Hz (some CP
%      children at 12–13 Hz), and a group median taken frequency by frequency blurs peaks that
%      sit at different frequencies. Each child's global coherence spectrum is shifted so their
%      own alpha peak (the highest value between 7 and 14 Hz) sits at 0, then the group medians
%      are taken, with 95% CIs that resample children (subject_bootstrap_ci).
%   B. Each child's peak global coherence and C. its frequency, CP vs Control
%      (median_permutation_test: difference of medians, CI resampling children, permutation p).
%   D. Alpha global coherence against F3 alpha power and E. against F3–F4 alpha coherence, one
%      point per child, with Spearman's rho over all 24 children. If whole-scalp alpha
%      coordination goes with frontal alpha power and frontal coupling, the three measures tell
%      one story about frontal alpha.
%
%   Writes gc_corroboration.png and gc_corroboration.csv in outputs/additional/global_coherence.
    outDir = fullfile(project_paths().outputsDir, 'additional', 'global_coherence');
    cohort = get_cohort();
    [~, G, S] = load_child_gc(cohort);
    isCP = S.groupLabel == "CP";
    freq = S.freq(:)';
    step = median(diff(freq));

    % Each child's alpha peak
    inPeak = freq >= 7 & freq <= 14;
    fp = freq(inPeak);
    [peakGC, k] = max(S.gc(:, inPeak), [], 2);
    peakHz = fp(k)';
    rel = -6:step:6;
    aligned = nan(numel(isCP), numel(rel));
    for i = 1:numel(isCP)
        aligned(i, :) = interp1(freq - peakHz(i), S.gc(i, :), rel, 'linear', NaN);
    end
    boot = subject_bootstrap_ci(aligned(isCP, :), aligned(~isCP, :), struct('statFn', @median));
    tPeak = median_permutation_test(peakGC(isCP), peakGC(~isCP));
    tHz = median_permutation_test(peakHz(isCP), peakHz(~isCP));

    % Frontal measures per child
    Bp = load_channel_band_power(cohort);
    f3 = nan(numel(isCP), 1);
    for i = 1:numel(isCP)
        r = Bp(Bp.subjectID == S.subjectID(i) & Bp.channel == "F3" & Bp.isUsable, :);
        if ~isempty(r), f3(i) = r.alpha(1); end
    end
    C = readtable(fullfile(project_paths().outputsDir, 'coherence_group_level', 'group_f3f4_coherence_subject_table.csv'), 'TextType', 'string');
    [has, where] = ismember(S.subjectID, C.subjectID);
    f3f4 = nan(numel(isCP), 1);  f3f4(has) = C.alphaCoherenceMean(where(has));
    ok = ~isnan(f3);  [rhoPower, pPower] = corr(G.gc_alpha(ok), f3(ok), 'type', 'Spearman');
    ok2 = ~isnan(f3f4);  [rhoCoh, pCoh] = corr(G.gc_alpha(ok2), f3f4(ok2), 'type', 'Spearman');

    T = table(S.subjectID, S.groupLabel, S.ageYears, peakGC, peakHz, G.gc_alpha, f3, f3f4, ...
        'VariableNames', {'subjectID', 'groupLabel', 'ageYears', 'peakGC', 'peakHz', 'gcAlpha', 'f3AlphaDb', 'f3f4AlphaCoherence'});
    writetable(T, fullfile(outDir, 'gc_corroboration.csv'));
    fprintf('Peak GC: Control %.3f, CP %.3f, difference %.3f (CI %.3f to %.3f), p = %.3f\n', ...
        tPeak.medianB, tPeak.medianA, tPeak.difference, tPeak.ci, tPeak.p);
    fprintf('Peak frequency: Control %.1f Hz, CP %.1f Hz, difference %.2f (CI %.2f to %.2f), p = %.3f\n', ...
        tHz.medianB, tHz.medianA, tHz.difference, tHz.ci, tHz.p);
    fprintf('Alpha GC vs F3 alpha power: rho %.2f, p = %.3f (n = %d)\n', rhoPower, pPower, sum(ok));
    fprintf('Alpha GC vs F3-F4 alpha coherence: rho %.2f, p = %.3f (n = %d)\n', rhoCoh, pCoh, sum(ok2));

    c = group_colors();
    rng(mfdb_config().randomSeed);                    % reproducible jitter in the swarms
    fig = figure('Color', 'w', 'Position', [60 60 1350 860], 'Visible', 'off');
    tl = tiledlayout(fig, 2, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
    ax = nexttile(tl, [1 2]);  hold(ax, 'on');
    for i = find(~isCP)', plot(ax, rel, aligned(i, :), '-', 'Color', [c.controlLine 0.25], 'HandleVisibility', 'off'); end
    for i = find(isCP)', plot(ax, rel, aligned(i, :), '-', 'Color', [c.cpLine 0.25], 'HandleVisibility', 'off'); end
    fill(ax, [rel fliplr(rel)], [boot.ciB(1, :) fliplr(boot.ciB(2, :))], c.controlFill, 'FaceAlpha', 0.3, 'EdgeColor', 'none', 'HandleVisibility', 'off');
    fill(ax, [rel fliplr(rel)], [boot.ciA(1, :) fliplr(boot.ciA(2, :))], c.cpFill, 'FaceAlpha', 0.3, 'EdgeColor', 'none', 'HandleVisibility', 'off');
    plot(ax, rel, boot.estimateB, '-', 'Color', c.controlLine, 'LineWidth', 2.5, 'DisplayName', sprintf('Control median (n = %d)', sum(~isCP)));
    plot(ax, rel, boot.estimateA, '-', 'Color', c.cpLine, 'LineWidth', 2.5, 'DisplayName', sprintf('CP median (n = %d)', sum(isCP)));
    xline(ax, 0, ':', 'HandleVisibility', 'off');  grid(ax, 'on');  box(ax, 'off');
    xlabel(ax, 'Frequency relative to each child''s own alpha peak (Hz)');  ylabel(ax, 'Global coherence');
    title(ax, {'A. Spectra aligned on each child''s alpha peak', 'thin lines = children; bands = 95% CI resampling children'}, 'FontWeight', 'normal');
    legend(ax, 'Location', 'northeast', 'Box', 'off');

    ax = nexttile(tl);  swarm_pair(ax, peakGC, isCP, c);
    ylabel(ax, 'Peak global coherence (7–14 Hz)');
    title(ax, {'B. Each child''s peak', sprintf('CP − Control %.3f (%.3f to %.3f), p = %.3f', tPeak.difference, tPeak.ci, tPeak.p)}, 'FontWeight', 'normal');

    ax = nexttile(tl);  swarm_pair(ax, peakHz, isCP, c);
    ylabel(ax, 'Peak frequency (Hz)');
    title(ax, {'C. Where the peak sits', sprintf('CP − Control %.2f Hz (%.2f to %.2f), p = %.2f', tHz.difference, tHz.ci, tHz.p)}, 'FontWeight', 'normal');

    ax = nexttile(tl);  scatter_groups(ax, f3, G.gc_alpha, isCP, c);
    xlabel(ax, 'F3 alpha power (dB)');  ylabel(ax, 'Alpha global coherence (8–13 Hz)');
    title(ax, {'D. Whole-scalp coordination vs frontal power', sprintf('Spearman \\rho = %.2f, p = %.3f, n = %d', rhoPower, pPower, sum(ok))}, 'FontWeight', 'normal');

    ax = nexttile(tl);  scatter_groups(ax, f3f4, G.gc_alpha, isCP, c);
    xlabel(ax, 'F3–F4 alpha coherence');  ylabel(ax, 'Alpha global coherence (8–13 Hz)');
    title(ax, {'E. Whole-scalp vs frontal pair coordination', sprintf('Spearman \\rho = %.2f, p = %.3f, n = %d', rhoCoh, pCoh, sum(ok2))}, 'FontWeight', 'normal');
    exportgraphics(fig, fullfile(outDir, 'gc_corroboration.png'), 'Resolution', 150);
    close(fig);
end

function swarm_pair(ax, v, isCP, c)
    hold(ax, 'on');
    groups = {~isCP, isCP};  colors = {c.controlLine, c.cpLine};
    for g = 1:2
        x = g + 0.12 * (rand(sum(groups{g}), 1) - 0.5) * 2;
        scatter(ax, x, v(groups{g}), 55, colors{g}, 'filled', 'MarkerFaceAlpha', 0.75);
        plot(ax, g + [-0.25 0.25], median(v(groups{g})) * [1 1], 'k-', 'LineWidth', 2.5);
    end
    set(ax, 'XTick', [1 2], 'XTickLabel', {'Control', 'CP'});  xlim(ax, [0.4 2.6]);  grid(ax, 'on');  box(ax, 'off');
end

function scatter_groups(ax, x, y, isCP, c)
    hold(ax, 'on');
    scatter(ax, x(~isCP), y(~isCP), 60, c.controlLine, 'filled', 'MarkerFaceAlpha', 0.8, 'DisplayName', 'Control');
    scatter(ax, x(isCP), y(isCP), 60, c.cpLine, 'filled', 'MarkerFaceAlpha', 0.8, 'DisplayName', 'CP');
    ok = ~isnan(x) & ~isnan(y);
    p = polyfit(x(ok), y(ok), 1);  xx = linspace(min(x(ok)), max(x(ok)), 2);
    plot(ax, xx, polyval(p, xx), 'k--', 'HandleVisibility', 'off');
    grid(ax, 'on');  box(ax, 'off');  legend(ax, 'Location', 'southeast', 'Box', 'off');
end
