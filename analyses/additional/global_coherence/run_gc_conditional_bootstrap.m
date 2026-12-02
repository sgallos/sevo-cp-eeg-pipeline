function R = run_gc_conditional_bootstrap(scheme, nBoot)
%RUN_GC_CONDITIONAL_BOOTSTRAP Global coherence group comparison conditional on these 24 children.
%   R = RUN_GC_CONDITIONAL_BOOTSTRAP(scheme) is the global coherence counterpart of the
%   published group MFDB bootstrap (stage 03, run_group_mfdb_bootstrap.m). The children are
%   kept fixed. Only each child's own recording is resampled, so the CI says how precisely
%   these recordings pin down the group difference for these children. It does not say
%   whether the difference would hold in new children: that is run_gc_spectrum (children
%   resampled).
%
%   Step 1, each child (nBoot replicates). The cross-spectral matrix of every 2 s window is
%   computed once. Whole windows are resampled, all electrodes together, so the timing between
%   electrodes is kept (MFDB resamples one channel's spectrum and cannot keep that structure).
%   Then the block median and the eigendecomposition run exactly as in the primary result.
%   How a replicate is drawn (scheme):
%     "withoutReplacement" (default) the child's 60 windows are split at random into 6 blocks of
%                          10. Every window is used once, so every block median rests on 10
%                          distinct windows, as in the primary result.
%     "blocks"             the 6 block values of the primary result are drawn with replacement
%                          and averaged. Each block keeps its own 10 distinct windows. Uses the
%                          saved block values (S.gcBlocks), so it takes seconds.
%     "withReplacement"    inside each block, 10 windows drawn with replacement from that
%                          block's own 10. Kept as a record: repeated windows leave about 6.5
%                          distinct windows per median, which is noisier and pulls every
%                          replicate toward the floor of global coherence (low values up, the
%                          alpha peak down), so its CIs do not surround the observed values.
%
%   Step 2, the group (nBoot iterations). Each iteration gives every child one of their own
%   replicates, takes the group medians and CP - Control, at each frequency and for each band.
%   The 95% CI is the 2.5 and 97.5 percentiles. A frequency or band counts as different when
%   the CI excludes 0, as in stage 03. A basic bootstrap CI (2 x observed - the percentile
%   limits), which corrects for a shift of the replicates, is given next to it.
%
%   Writes gc_conditional_bootstrap_<scheme>.mat, .csv and .png in
%   outputs/additional/global_coherence. RUN_GC_CONDITIONAL_BOOTSTRAP(scheme, "plot") redraws
%   the figure from the saved results. Run time for 2,000 replicates on 10 cores (parfor over
%   children): about 20 minutes for the two window schemes, seconds for "blocks".
    if nargin < 1, scheme = "withoutReplacement"; end
    if nargin < 2, nBoot = 2000; end
    scheme = string(scheme);
    assert(ismember(scheme, ["withoutReplacement" "blocks" "withReplacement"]), 'Unknown scheme %s.', scheme);
    outDir = fullfile(project_paths().outputsDir, 'additional', 'global_coherence');
    base = fullfile(outDir, "gc_conditional_bootstrap_" + scheme);
    cohort = get_cohort();
    [~, G, S] = load_child_gc(cohort);               % observed values (primary result)
    if isstring(nBoot) || ischar(nBoot)
        R = load(base + ".mat", 'R').R;
        if ~isfield(R, 'scheme'), R.scheme = scheme; end
        plot_conditional(R, S, G, base + ".png");
        return;
    end
    s = gc_settings();
    edges = state_space_bands();
    Bp = load_channel_band_power(cohort);
    channels = group_channel_map(Bp, 'alpha', topoplot_channel_rules()).channel;
    nChildren = height(cohort);
    freq = S.freq(:)';
    childBoot = cell(nChildren, 1);
    ids = string(cohort.subjectID);  files = cohort.dataFile;  seed = mfdb_config().randomSeed;
    assert(all(ids == S.subjectID), 'Child order differs from child_gc.mat.');
    if scheme == "blocks"
        for i = 1:nChildren
            rng(seed + 1000 + i);
            blocks = squeeze(S.gcBlocks(i, :, :));    % frequencies x blocks
            nB = size(blocks, 2);
            pick = randi(nB, nB, nBoot);
            out = nan(nBoot, numel(freq));
            for b = 1:nBoot, out(b, :) = mean(blocks(:, pick(:, b)), 2)'; end
            childBoot{i} = out;
        end
    else
        parfor i = 1:nChildren                        % children are independent; each has its own seed
            id = ids(i);
            rng(seed + 1000 + i);
            D = load(files(i));
            data = double(D.data);
            if size(data, 1) < size(data, 2), data = data'; end
            labels = string(D.HDR.label(:));
            clean = Bp.channel(Bp.subjectID == id & Bp.isUsable);
            use = find(ismember(labels, channels) & ismember(labels, clean));
            X = gc_fourier(data(:, use), D.HDR.frequency(1), s);
            Sw = window_matrices(X);                  % chan x chan x freq x window
            nB = floor(size(Sw, 4) / s.blockWindows);
            observed = mean(gc_only(block_median(Sw, s.blockWindows, nB, [])), 2);
            assert(max(abs(observed' - S.gc(i, :))) < 1e-10, 'Does not reproduce the primary result.');
            t0 = tic;
            out = nan(nBoot, numel(freq));
            for b = 1:nBoot
                if scheme == "withoutReplacement"
                    pick = reshape(randperm(nB * s.blockWindows), s.blockWindows, nB);
                else
                    pick = (0:nB - 1) * s.blockWindows + randi(s.blockWindows, s.blockWindows, nB);
                end
                out(b, :) = mean(gc_only(block_median(Sw, s.blockWindows, nB, pick)), 2);
            end
            childBoot{i} = out;
            fprintf('%s: %d electrodes, %d replicates in %.0f s\n', id, numel(use), nBoot, toc(t0));
        end
    end
    boot = permute(cat(3, childBoot{:}), [3 1 2]);   % children x replicates x frequencies

    % Step 2: the group bootstrap, one replicate per child per iteration
    rng(mfdb_config().randomSeed);
    isCP = S.groupLabel == "CP";
    draws = randi(nBoot, nChildren, nBoot);
    [medCP, medCtrl] = deal(nan(nBoot, numel(freq)));
    bandNames = string({edges.name});
    [bandCP, bandCtrl] = deal(nan(nBoot, numel(edges)));
    for b = 1:nBoot
        g = zeros(nChildren, numel(freq));
        for i = 1:nChildren, g(i, :) = boot(i, draws(i, b), :); end
        medCP(b, :) = median(g(isCP, :), 1);  medCtrl(b, :) = median(g(~isCP, :), 1);
        for k = 1:numel(edges)
            in = freq >= edges(k).lowHz & freq <= edges(k).highHz;
            v = mean(g(:, in), 2);
            bandCP(b, k) = median(v(isCP));  bandCtrl(b, k) = median(v(~isCP));
        end
    end
    diffBoot = medCP - medCtrl;
    obsDiff = median(S.gc(isCP, :), 1) - median(S.gc(~isCP, :), 1);
    ci = prctile(diffBoot, [2.5 97.5], 1);
    sig = ci(1, :) > 0 | ci(2, :) < 0;

    rows = cell(numel(edges), 1);
    for k = 1:numel(edges)
        obsCP = median(G.("gc_" + bandNames(k))(isCP));  obsCtrl = median(G.("gc_" + bandNames(k))(~isCP));
        d = bandCP(:, k) - bandCtrl(:, k);  obs = obsCP - obsCtrl;
        pc = prctile(d, [2.5 97.5]);
        basic = 2 * obs - fliplr(pc);
        pTwo = min(1, 2 * min(mean(d >= 0), mean(d <= 0)));
        rows{k} = table(bandNames(k), obsCtrl, obsCP, obs, median(d), pc(1), pc(2), basic(1), basic(2), pTwo, ...
            median(bandCtrl(:, k)) - obsCtrl, median(bandCP(:, k)) - obsCP, ...
            'VariableNames', {'band', 'control', 'cp', 'difference', 'bootMedianDifference', 'ciLow', 'ciHigh', ...
            'basicCiLow', 'basicCiHigh', 'pBootstrap', 'biasControl', 'biasCP'});
    end
    bands = vertcat(rows{:});
    disp(bands);
    obsCtrlF = median(S.gc(~isCP, :), 1);  obsCPF = median(S.gc(isCP, :), 1);
    ciCtrl = prctile(medCtrl, [2.5 97.5], 1);  ciCPF = prctile(medCP, [2.5 97.5], 1);
    outside = [mean(obsCtrlF < ciCtrl(1, :) | obsCtrlF > ciCtrl(2, :)), mean(obsCPF < ciCPF(1, :) | obsCPF > ciCPF(2, :))];
    fprintf('Observed group median outside its 95%% CI at %.0f%% (Control) and %.0f%% (CP) of frequencies\n', 100 * outside);
    R = struct('scheme', scheme, 'freq', freq, 'obsDiff', obsDiff, 'ci', ci, 'sig', sig, 'medCP', medCP, 'medCtrl', medCtrl, ...
        'outside', outside, 'bands', bands, 'nBoot', nBoot, 'subjectID', S.subjectID, 'groupLabel', S.groupLabel, ...
        'obsCP', median(S.gc(isCP, :), 1), 'obsCtrl', median(S.gc(~isCP, :), 1));
    save(base + ".mat", 'R', 'boot', '-v7.3');
    writetable(bands, base + ".csv");
    plot_conditional(R, S, G, base + ".png");
end

function Sw = window_matrices(X)
    [nF, nChan, K, nW] = size(X);
    Sw = complex(zeros(nChan, nChan, nF, nW));
    for w = 1:nW
        for f = 1:nF
            x = reshape(X(f, :, :, w), nChan, K);
            Sw(:, :, f, w) = (x * x') / K;
        end
    end
end

function C = block_median(Sw, nWin, nB, pick)
%   pick: nWin x nB window indices (empty = the original windows in order)
    [nChan, ~, nF, ~] = size(Sw);
    C = complex(zeros(nChan, nChan, nF, nB));
    for b = 1:nB
        if isempty(pick), idx = (b - 1) * nWin + (1:nWin); else, idx = pick(:, b); end
        in = Sw(:, :, :, idx);
        C(:, :, :, b) = median(real(in), 4) + 1i * median(imag(in), 4);
    end
end

function gc = gc_only(C)
%   Global coherence only (no eigenvectors), as gc_decompose: |lambda_max| / sum |lambda|
    [~, ~, nF, nSeg] = size(C);
%   All matrices go to pageeig in one call, which gives the same eigenvalues as eig in a loop
%   (checked: identical) and is far faster for many small matrices.
    A = reshape(C, size(C, 1), size(C, 2), []);
    A = (A + pagectranspose(A)) / 2;                 % exactly Hermitian (removes rounding)
    E = abs(pageeig(A));
    gc = reshape(max(E, [], 1) ./ sum(E, 1), nF, nSeg);
end

function plot_conditional(R, S, G, pngFile)
    c = group_colors();
    keep = R.freq >= 0.5;  f = R.freq(keep);
    ciCP = prctile(R.medCP(:, keep), [2.5 97.5], 1);  ciCtrl = prctile(R.medCtrl(:, keep), [2.5 97.5], 1);
    fig = figure('Color', 'w', 'Position', [60 60 1250 860], 'Visible', 'off');
    tl = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
    ax = nexttile(tl, [1 2]);  hold(ax, 'on');
    fill(ax, [f fliplr(f)], [ciCtrl(1, :) fliplr(ciCtrl(2, :))], c.controlFill, 'FaceAlpha', 0.25, 'EdgeColor', 'none', 'HandleVisibility', 'off');
    fill(ax, [f fliplr(f)], [ciCP(1, :) fliplr(ciCP(2, :))], c.cpFill, 'FaceAlpha', 0.25, 'EdgeColor', 'none', 'HandleVisibility', 'off');
    plot(ax, f, R.obsCtrl(keep), '-', 'Color', c.controlLine, 'LineWidth', 2.2, 'DisplayName', sprintf('Control median (n = %d)', sum(S.groupLabel ~= "CP")));
    plot(ax, f, R.obsCP(keep), '-', 'Color', c.cpLine, 'LineWidth', 2.2, 'DisplayName', sprintf('CP median (n = %d)', sum(S.groupLabel == "CP")));
    y = nan(size(f));  y(R.sig(keep)) = 0.62;
    plot(ax, f, y, '-', 'Color', [0.2 0.65 0.2], 'LineWidth', 6, 'DisplayName', 'CI of CP - Control excludes 0');
    xlim(ax, [f(1) f(end)]);  ylim(ax, [0 0.65]);  grid(ax, 'on');  box(ax, 'off');
    xlabel(ax, 'Frequency (Hz)');  ylabel(ax, 'Global coherence  \lambda_{max} / \Sigma\lambda');
    how = struct('withoutReplacement', 'windows re-split into blocks without replacement', ...
        'blocks', 'each child''s 6 blocks resampled', 'withReplacement', 'windows drawn with replacement within blocks');
    title(ax, sprintf('Group medians with 95%% CI conditional on these children (%s, %d iterations)', how.(char(R.scheme)), R.nBoot), 'FontWeight', 'normal');
    legend(ax, 'Location', 'northeast', 'Box', 'off');

    ax = nexttile(tl);  hold(ax, 'on');
    ciD = R.ci(:, keep);
    fill(ax, [f fliplr(f)], [ciD(1, :) fliplr(ciD(2, :))], [0.5 0.5 0.5], 'FaceAlpha', 0.3, 'EdgeColor', 'none', 'DisplayName', '95% CI, children fixed');
    plot(ax, f, R.obsDiff(keep), 'k-', 'LineWidth', 2, 'DisplayName', 'CP - Control');
    yline(ax, 0, ':', 'HandleVisibility', 'off');  grid(ax, 'on');  box(ax, 'off');  xlim(ax, [f(1) f(end)]);
    xlabel(ax, 'Frequency (Hz)');  ylabel(ax, 'CP - Control global coherence');
    title(ax, 'Difference of group medians', 'FontWeight', 'normal');
    legend(ax, 'Location', 'southeast', 'Box', 'off');

    ax = nexttile(tl);  hold(ax, 'on');
    st = gc_band_statistics(G);
    b = R.bands;
    for k = 1:height(b)
        r = st(st.band == b.band(k), :);
        plot(ax, [b.ciLow(k) b.ciHigh(k)], [k k] + 0.12, '-', 'Color', [0.2 0.2 0.2], 'LineWidth', 3, 'HandleVisibility', 'off');
        plot(ax, b.difference(k), k + 0.12, 'ko', 'MarkerFaceColor', 'k', 'HandleVisibility', 'off');
        plot(ax, [r.ciLow r.ciHigh], [k k] - 0.12, '-', 'Color', [0.65 0.65 0.65], 'LineWidth', 3, 'HandleVisibility', 'off');
        plot(ax, r.difference, k - 0.12, 'o', 'Color', [0.65 0.65 0.65], 'MarkerFaceColor', [0.65 0.65 0.65], 'HandleVisibility', 'off');
    end
    plot(ax, nan, nan, 'k-', 'LineWidth', 3, 'DisplayName', 'Children fixed (this analysis)');
    plot(ax, nan, nan, '-', 'Color', [0.65 0.65 0.65], 'LineWidth', 3, 'DisplayName', 'Children resampled (Result 9)');
    xline(ax, 0, ':', 'HandleVisibility', 'off');
    set(ax, 'YTick', 1:height(b), 'YTickLabel', cellstr(b.band), 'YDir', 'reverse');
    ylim(ax, [0.5 height(b) + 0.5]);  grid(ax, 'on');  box(ax, 'off');
    xlabel(ax, 'CP - Control, band global coherence (95% CI)');
    title(ax, 'Band values: the two kinds of inference', 'FontWeight', 'normal');
    legend(ax, 'Location', 'southoutside', 'Box', 'off');
    exportgraphics(fig, pngFile, 'Resolution', 150);
    close(fig);
end
