function [W, G, S] = compute_child_gc(cohort, channels)
%COMPUTE_CHILD_GC Global coherence, spatial coherence and their checks for every child.
%   [W, G, S] = COMPUTE_CHILD_GC(cohort, channels). Each child's global coherence uses the
%   electrodes in channels that are clean in that child (the electrodes the topoplots draw), on
%   the stage 01 epoch (120 s, Laplacian reference, 256 Hz). Settings: gc_settings.m. Bands:
%   state_space_bands.m. A child's value at a frequency is the mean over the 6 blocks.
%
%   Besides the primary result (Cornelissen 2018: block median), each child gets the checks the
%   documentation reports (docs/global_coherence.md, "How each step was checked"):
%     mean       blocks combined by their mean instead of the median (Cimenser et al. 2011)
%     published  the settings of the published 2015 code (2 s every 3 s, running median of 5)
%     positive   negative eigenvalues set to 0 before the ratio
%     equalN     every child at the same electrode count: the mean over nSubsets random subsets
%                of minElectrodes electrodes (the smallest count in the cohort). The median is
%                taken entry by entry, so a subset's matrix is a submatrix of the full one.
%     null       what global coherence is when the channels share nothing: each channel's 2 s
%                windows are put in a random order of their own (nSurrogates times), which keeps
%                every channel's spectrum and breaks the timing between channels. Mean and 95th
%                percentile over surrogates.
%     halves     blocks 1-3 (first minute) and blocks 4-6 (second minute) separately
%     normalized every channel scaled to unit power first (gc_normalize, the coherency
%                matrix), so that the leading mode reflects coordination and not power; with
%                its own no-shared-activity level (nullNormalized) and spatial coherence
%
%   W  one row per child and electrode: |u_1|^2 per band (delta, theta, alpha), the mean over
%      the band's frequencies and the blocks, and the same for the normalized matrix
%      (deltaNormalized, thetaNormalized, alphaNormalized)
%   G  one row per child: age, electrodes, and each band's global coherence for the primary
%      result (gc_<band>) and every check (gcMean_<band>, gcPublished_<band>, ...)
%   S  spectra (children x frequencies) for the primary result and every check, the block-by-
%      block spectra for coherograms (gcBlocks, children x frequencies x blocks), and the
%      published-settings spectra window by window (gcPublishedWindows)
    s = gc_settings();
    nSurrogates = 20;  nSubsets = 50;
    edges = state_space_bands();
    B = load_channel_band_power(cohort);              % which channels are clean in each child
    isClean = @(id) B.channel(B.subjectID == id & B.isUsable);
    counts = arrayfun(@(i) sum(ismember(channels, isClean(string(cohort.subjectID(i))))), 1:height(cohort));
    minElectrodes = min(counts);
    nChildren = height(cohort);
    rowsW = cell(nChildren, 1);  rowsG = cell(nChildren, 1);
    for i = 1:nChildren
        id = string(cohort.subjectID(i));
        rng(mfdb_config().randomSeed + i);            % reproducible surrogates and subsets
        D = load(cohort.dataFile(i));
        data = double(D.data);
        if size(data, 1) < size(data, 2), data = data'; end
        labels = string(D.HDR.label(:));
        use = find(ismember(labels, channels) & ismember(labels, isClean(id)));
        Fs = D.HDR.frequency(1);

        [X, freq] = gc_fourier(data(:, use), Fs, s);
        C = gc_cross_spectra(X, s);
        P = gc_decompose(C);                           % primary
        Pn = gc_decompose(gc_normalize(C));            % check: channels scaled to unit power
        sMean = s;  sMean.combine = "blockMean";
        M = gc_decompose(gc_cross_spectra(X, sMean));
        sPub = s;  sPub.stepSec = 3;  sPub.combine = "runningMedian";
        Pub = gc_decompose(gc_cross_spectra(gc_fourier(data(:, use), Fs, sPub), sPub));
        equalN = zeros(numel(freq), nSubsets);
        for k = 1:nSubsets
            pick = sort(randperm(numel(use), minElectrodes));
            Q = gc_decompose(C(pick, pick, :, :));
            equalN(:, k) = mean(Q.gc, 2);
            if numel(use) == minElectrodes, equalN(:, 2:end) = repmat(equalN(:, 1), 1, nSubsets - 1); break; end
        end
        [null, nullNormalized] = deal(zeros(numel(freq), nSurrogates));
        for k = 1:nSurrogates
            Xs = X;
            for c = 1:numel(use), Xs(:, c, :, :) = X(:, c, :, randperm(size(X, 4))); end
            Cs = gc_cross_spectra(Xs, s);
            Z = gc_decompose(Cs);  null(:, k) = mean(Z.gc, 2);
            Z = gc_decompose(gc_normalize(Cs));  nullNormalized(:, k) = mean(Z.gc, 2);
        end

        half = size(P.gc, 2) / 2;
        spec = struct('gc', mean(P.gc, 2), 'mean', mean(M.gc, 2), 'published', mean(Pub.gc, 2), ...
            'positive', mean(P.gcPositive, 2), 'equalN', mean(equalN, 2), 'null', mean(null, 2), ...
            'null95', prctile(null, 95, 2), 'firstHalf', mean(P.gc(:, 1:floor(half)), 2), ...
            'secondHalf', mean(P.gc(:, floor(half) + 1:end), 2), 'negativeShare', mean(P.negativeShare, 2), ...
            'normalized', mean(Pn.gc, 2), 'nullNormalized', mean(nullNormalized, 2));
        weight = mean(abs(P.u).^2, 3);                 % channels x frequencies
        weightN = mean(abs(Pn.u).^2, 3);

        row = table(repmat(id, numel(use), 1), repmat(string(cohort.groupLabel(i)), numel(use), 1), ...
            labels(use), true(numel(use), 1), 'VariableNames', {'subjectID', 'groupLabel', 'channel', 'isUsable'});
        g = table(id, string(cohort.groupLabel(i)), cohort.ageYears(i), numel(use), size(X, 4), size(P.gc, 2), ...
            'VariableNames', {'subjectID', 'groupLabel', 'ageYears', 'nElectrodes', 'nWindows', 'nBlocks'});
        names = fieldnames(spec);
        for b = 1:numel(edges)
            in = freq >= edges(b).lowHz & freq <= edges(b).highHz;
            row.(edges(b).name) = mean(weight(:, in), 2);
            row.(edges(b).name + "Normalized") = mean(weightN(:, in), 2);
            for n = 1:numel(names)
                column = "gc" + upper(names{n}(1)) + names{n}(2:end) + "_" + edges(b).name;
                if names{n} == "gc", column = "gc_" + edges(b).name; end
                g.(column) = mean(spec.(names{n})(in));
            end
        end
        g.maxNegativeShare = max(P.negativeShare(freq >= 0.5, :), [], 'all');
        rowsW{i} = row;  rowsG{i} = g;
        for n = 1:numel(names), S.(names{n})(i, :) = spec.(names{n})'; end
        S.gcBlocks(i, :, :) = P.gc;
        S.gcPublishedWindows{i} = Pub.gc;
        fprintf('%2d/%d: %d electrodes, %d windows, alpha GC %.3f (no shared activity: %.3f)\n', ...
            i, nChildren, numel(use), size(X, 4), g.gc_alpha, g.gcNull_alpha);
    end
    W = vertcat(rowsW{:});  G = vertcat(rowsG{:});
    S.freq = freq;  S.subjectID = G.subjectID;  S.groupLabel = G.groupLabel;  S.ageYears = G.ageYears;
    S.minElectrodes = minElectrodes;  S.nSurrogates = nSurrogates;  S.nSubsets = nSubsets;
    S.blockSeconds = s.blockWindows * s.windowSec;
end
