function E = run_gc_electrode_choice()
%RUN_GC_ELECTRODE_CHOICE Which electrodes global coherence should use, and which ones carry it.
%   Three questions, each answered from the data. Method and results: docs/gc_electrodes.md.
%
%   1. Which electrodes are clean in every child? Global coherence depends on how many
%      electrodes enter the matrix and where they are (a sum over more eigenvalues, a
%      different spatial sampling). With each child's own clean electrodes (the primary
%      result, 23 to 35 per child), children are compared on slightly different sets. The
%      common set, the drawn electrodes clean in all 24 children, gives every child the
%      same matrix.
%
%   2. Which electrodes carry the shared pattern? For each child, an electrode's
%      participation is its share of the leading mode, |u_1|^2, times the child's number
%      of electrodes N. Participation 1 is an equal share. On the scaled matrix (every
%      channel at unit power, gc_normalize) participation reflects coordination, not
%      loudness. At each electrode an exact sign test asks whether participation is above
%      1 in more children than chance (two-sided binomial). The p values are corrected
%      across electrodes twice: Benjamini-Hochberg (false discovery rate 5%, the repo's
%      benjamini_hochberg.m) and Holm (family-wise error 5%, stricter, holm_bonferroni.m). The raw matrix,
%      whose participation mostly follows power, is shown for comparison.
%
%   3. Does the choice change the group result? Only 5 drawn electrodes are clean in all 24
%      children, so one set for everyone means losing either electrodes or children. Global
%      coherence of each band is recomputed on these sets, then CP - Control with
%      median_permutation_test:
%        perChild       each child's clean drawn electrodes, 23 to 35 (the primary result)
%        perChildInner  the same without the outer ring (template radius above 0.45).
%                       At the edge the Laplacian is one-sided, so those electrodes keep more
%                       of the widespread, volume-conducted signal that can raise coherence.
%        complete<n>    the same electrodes for every child kept: children are dropped one at
%                       a time, each time the one whose removal frees the most electrodes,
%                       and the set is all drawn electrodes clean in every child left
%                       (n = 24, 20 and 16 children)
%      The equal-count check of the validation (random subsets of 23 electrodes in every
%      child, gcEqualN in child_gc.csv) is listed with them.
%      Because the median is taken entry by entry, a set's block matrices are submatrices
%      of the full ones, so every set uses exactly the same windows and medians.
%
%   Writes gc_electrode_choice.csv (one row per electrode), gc_electrode_sets.csv and
%   gc_electrode_choice.png in outputs/additional/global_coherence.
    outDir = fullfile(project_paths().outputsDir, 'additional', 'global_coherence');
    cohort = get_cohort();
    [W, G, S] = load_child_gc(cohort);
    s = gc_settings();
    edges = state_space_bands();
    Bp = load_channel_band_power(cohort);
    drawn = group_channel_map(Bp, 'alpha', topoplot_channel_rules()).channel;
    nChildren = height(cohort);
    isCP = string(cohort.groupLabel) == "CP";

    % 1. Availability of every recorded electrode (excluded ones listed but never used)
    allChannels = unique(Bp.channel, 'stable');
    nClean = arrayfun(@(c) sum(Bp.channel == c & Bp.isUsable), allChannels);
    nCleanCP = arrayfun(@(c) sum(Bp.channel == c & Bp.isUsable & Bp.groupLabel == "CP"), allChannels);
    isDrawn = ismember(allChannels, drawn);
    isExcluded = ismember(allChannels, excluded_channels());
    isCommon = isDrawn & nClean == nChildren;
    locs = channel_locations(allChannels);
    radius = [locs.radius]';
    isOuter = radius > 0.45;                          % outer ring of the template
    sets = struct('name', {"perChild", "perChildInner"}, 'channels', {drawn, drawn(~ismember(drawn, allChannels(isOuter)))}, ...
        'children', {true(nChildren, 1), true(nChildren, 1)});
    cleanMat = false(nChildren, numel(drawn));        % children x drawn electrodes
    for i = 1:nChildren
        cleanMat(i, :) = ismember(drawn, Bp.channel(Bp.subjectID == string(cohort.subjectID(i)) & Bp.isUsable));
    end
    keep = true(nChildren, 1);
    for target = [24 20 16]
        while sum(keep) > target
            best = 0;  bestCount = -1;
            for i = find(keep)'
                k2 = keep;  k2(i) = false;
                n = sum(all(cleanMat(k2, :), 1));
                if n > bestCount, best = i;  bestCount = n; end
            end
            keep(best) = false;
        end
        sets(end + 1) = struct('name', "complete" + target, 'channels', drawn(all(cleanMat(keep, :), 1)), 'children', keep); %#ok<AGROW>
    end

    % 2. Participation on the scaled and raw matrices (alpha, from child_gc.mat)
    E = table(allChannels, nClean, nCleanCP, nClean - nCleanCP, isDrawn, isExcluded, isCommon, isOuter, radius, ...
        'VariableNames', {'channel', 'nClean', 'nCleanCP', 'nCleanControl', 'isDrawn', 'isExcluded', 'isCommon', 'isOuter', 'radius'});
    [~, ~, child] = unique(W.subjectID);
    count = accumarray(child, 1);
    W.N = count(child);              % each child's number of electrodes
    for kind = ["Normalized" ""]
        col = "alpha" + kind;  tag = "scaled";  if kind == "", tag = "raw"; end
        [med, nAbove, nUsed, p] = deal(nan(height(E), 1));
        for c = 1:height(E)
            r = W(W.channel == E.channel(c), :);
            if isempty(r), continue; end
            part = r.(col) .* r.N;
            med(c) = median(part);  nAbove(c) = sum(part > 1);  nUsed(c) = numel(part);
            p(c) = min(1, 2 * min(binocdf(nAbove(c), nUsed(c), 0.5), 1 - binocdf(nAbove(c) - 1, nUsed(c), 0.5)));
        end
        q = benjamini_hochberg(p);  holm = holm_bonferroni(p);   % NaN (untested electrodes) stay NaN
        E.("participation_" + tag) = med;  E.("nAbove_" + tag) = nAbove;  E.("nChildren_" + tag) = nUsed;
        E.("p_" + tag) = p;  E.("qBH_" + tag) = q;  E.("pHolm_" + tag) = holm;
    end

    % 3. Global coherence on each candidate set
    gcSet = nan(nChildren, numel(edges), numel(sets));
    for i = 1:nChildren
        id = string(cohort.subjectID(i));
        D = load(cohort.dataFile(i));
        data = double(D.data);
        if size(data, 1) < size(data, 2), data = data'; end
        labels = string(D.HDR.label(:));
        clean = Bp.channel(Bp.subjectID == id & Bp.isUsable);
        use = find(ismember(labels, drawn) & ismember(labels, clean));
        [X, freq] = gc_fourier(data(:, use), D.HDR.frequency(1), s);
        C = gc_cross_spectra(X, s);
        for k = 1:numel(sets)
            if ~sets(k).children(i), continue; end
            pick = ismember(labels(use), sets(k).channels);
            P = gc_decompose(C(pick, pick, :, :));
            g = mean(P.gc, 2)';
            if k == 1, assert(max(abs(g - S.gc(i, :))) < 1e-10, 'Does not reproduce the primary result.'); end
            for b = 1:numel(edges)
                in = freq >= edges(b).lowHz & freq <= edges(b).highHz;
                gcSet(i, b, k) = mean(g(in));
            end
        end
        fprintf('%2d/%d %s done\n', i, nChildren, id);
    end
    rows = {};
    for k = 1:numel(sets) + 1
        for b = 1:numel(edges)
            if k <= numel(sets)
                v = gcSet(:, b, k);  name = sets(k).name;  nE = numel(sets(k).channels);
            else
                v = G.("gcEqualN_" + edges(b).name);  name = "equalN";  nE = S.minElectrodes;
            end
            t = median_permutation_test(v(isCP), v(~isCP));
            rows{end + 1, 1} = table(name, string(edges(b).name), nE, sum(~isnan(v) & isCP), sum(~isnan(v) & ~isCP), ...
                median(v(~isCP), 'omitnan'), median(v(isCP), 'omitnan'), t.difference, t.ci(1), t.ci(2), t.p, ...
                corr(v, gcSet(:, b, 1), 'type', 'Spearman', 'rows', 'complete'), ...
                'VariableNames', {'set', 'band', 'nElectrodes', 'nCP', 'nControl', 'control', 'cp', 'difference', 'ciLow', 'ciHigh', 'p', 'spearmanWithPrimary'}); %#ok<AGROW>
        end
    end
    for k = 1:numel(sets), fprintf('%s: %s\n', sets(k).name, strjoin(sets(k).channels, ' ')); end
    setTable = vertcat(rows{:});
    disp(setTable);
    disp(E(E.isDrawn, {'channel', 'nClean', 'isCommon', 'isOuter', 'radius', 'participation_scaled', 'nAbove_scaled', 'qBH_scaled', 'pHolm_scaled', 'participation_raw', 'qBH_raw'}));
    writetable(E, fullfile(outDir, 'gc_electrode_choice.csv'));
    writetable(setTable, fullfile(outDir, 'gc_electrode_sets.csv'));
    save(fullfile(outDir, 'gc_electrode_choice.mat'), 'E', 'setTable', 'gcSet', 'sets');
    plot_choice(E, setTable, locs, nChildren, outDir);
end

function plot_choice(E, setTable, locs, nChildren, outDir)
    th = deg2rad([locs.theta]');  x = E.radius .* sin(th);  y = E.radius .* cos(th);
    fig = figure('Color', 'w', 'Position', [60 60 1300 980], 'Visible', 'off');
    tl = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

    ax = head(nexttile(tl));
    scatter(ax, x(~E.isExcluded), y(~E.isExcluded), 170, E.nClean(~E.isExcluded), 'filled', 'MarkerEdgeColor', [0.3 0.3 0.3]);
    scatter(ax, x(E.isExcluded), y(E.isExcluded), 120, 'x', 'MarkerEdgeColor', [0.6 0.6 0.6], 'LineWidth', 2);
    scatter(ax, x(E.isCommon), y(E.isCommon), 330, 'k', 'LineWidth', 1.6);
    label_points(ax, x, y, E.channel);
    colormap(ax, parula);  clim(ax, [0 nChildren]);  cb = colorbar(ax);  cb.Label.String = 'Children with the electrode clean';
    title(ax, {sprintf('A. Clean in how many of the %d children', nChildren), ...
        sprintf('ringed = clean in all (common set, %d electrodes); x = left out of every map', sum(E.isCommon))}, 'FontWeight', 'normal');

    for k = 1:2
        tag = ["scaled" "raw"];  tag = tag(k);
        ax = head(nexttile(tl));
        d = E.isDrawn;
        v = log2(E.("participation_" + tag));
        scatter(ax, x(d), y(d), 170, v(d), 'filled', 'MarkerEdgeColor', [0.3 0.3 0.3]);
        sig = d & E.("qBH_" + tag) < 0.05;  strict = d & E.("pHolm_" + tag) < 0.05;
        scatter(ax, x(sig), y(sig), 330, 'k', 'LineWidth', 1.4);
        scatter(ax, x(strict), y(strict), 460, 'k', 'LineWidth', 1.4);
        label_points(ax, x(d), y(d), E.channel(d));
        lim = max(abs(v(d)));  clim(ax, [-lim lim]);  colormap(ax, diverging());
        cb = colorbar(ax);  cb.Label.String = 'Median participation, log_2 (0 = equal share)';
        names = ["B. Who carries the shared alpha pattern: scaled matrix (coordination)", ...
                 "C. The same on the raw matrix (mostly follows power)"];
        title(ax, {names(k), 'one ring = sign test FDR q < 0.05; two rings = Holm p < 0.05'}, 'FontWeight', 'normal');
    end

    ax = nexttile(tl);  hold(ax, 'on');
    t = setTable(setTable.band == "alpha", :);
    for k = 1:height(t)
        plot(ax, [t.ciLow(k) t.ciHigh(k)], [k k], 'k-', 'LineWidth', 3);
        plot(ax, t.difference(k), k, 'ko', 'MarkerFaceColor', 'k', 'MarkerSize', 8);
        text(ax, t.ciHigh(k) + 0.005, k, sprintf('p = %.2f', t.p(k)), 'FontSize', 10);
    end
    xline(ax, 0, ':');
    labelsY = arrayfun(@(k) sprintf('%s: %d electrodes, %d children', t.set(k), t.nElectrodes(k), t.nCP(k) + t.nControl(k)), ...
        1:height(t), 'UniformOutput', false);
    labelsY{1} = sprintf('perChild (primary): 23-35 electrodes, %d children', t.nCP(1) + t.nControl(1));
    labelsY{2} = strrep(labelsY{2}, sprintf(': %d electrodes', t.nElectrodes(2)), ': no outer ring');
    labelsY{end} = sprintf('equalN: %d random electrodes, %d children', t.nElectrodes(end), t.nCP(end) + t.nControl(end));
    set(ax, 'YTick', 1:height(t), 'YTickLabel', labelsY, 'YDir', 'reverse', 'TickLabelInterpreter', 'none');
    ylim(ax, [0.5 height(t) + 0.5]);  grid(ax, 'on');  box(ax, 'off');
    xlabel(ax, 'CP - Control, alpha global coherence (95% CI, children resampled)');
    title(ax, 'D. Does the electrode set change the group result?', 'FontWeight', 'normal');
    exportgraphics(fig, fullfile(outDir, 'gc_electrode_choice.png'), 'Resolution', 150);
    close(fig);
end

function ax = head(ax)
    hold(ax, 'on');  axis(ax, 'equal', 'off');
    a = linspace(0, 2 * pi, 200);
    plot(ax, 0.52 * cos(a), 0.52 * sin(a), 'k-', 'LineWidth', 1.2);
    plot(ax, [-0.05 0 0.05], [0.515 0.58 0.515], 'k-', 'LineWidth', 1.2);
    xlim(ax, [-0.62 0.62]);  ylim(ax, [-0.6 0.62]);
end

function label_points(ax, x, y, names)
    text(ax, x, y - 0.045, cellstr(names), 'HorizontalAlignment', 'center', 'FontSize', 7, 'Color', [0.25 0.25 0.25]);
end

function m = diverging()
    n = 128;  t = linspace(0, 1, n)';
    m = [[t t ones(n, 1)]; [ones(n, 1) flipud(t) flipud(t)]];
end
