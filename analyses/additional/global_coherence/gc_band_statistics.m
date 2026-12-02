function stats = gc_band_statistics(G)
%GC_BAND_STATISTICS Global coherence per band, CP vs Control: one row per band.
%   stats = GC_BAND_STATISTICS(G) with G from load_child_gc. Columns: group medians, the
%   difference of medians (CP - Control) with a 95% CI that resamples children and a two-sided
%   permutation p (shared/stats/median_permutation_test.m, 10,000 shuffles each), Hedges' g,
%   and the median over children of the level expected with no shared activity.
    stats = table();
    for b = ["delta" "theta" "alpha"]
        v = G.("gc_" + b);  cp = v(G.groupLabel == "CP");  ctrl = v(G.groupLabel == "Control");
        t = median_permutation_test(cp, ctrl);
        stats = [stats; table(b, t.medianB, t.medianA, t.difference, t.ci(1), t.ci(2), t.p, hedges_g(cp, ctrl), ...
            median(G.("gcNull_" + b)), t.nB, t.nA, 'VariableNames', {'band', 'controlMedian', 'cpMedian', ...
            'difference', 'ciLow', 'ciHigh', 'pPermutation', 'g', 'noSharedActivityMedian', 'nControl', 'nCP'})]; %#ok<AGROW>
    end
end

function g = hedges_g(a, b)
    na = numel(a);  nb = numel(b);
    pooled = sqrt(((na - 1) * var(a) + (nb - 1) * var(b)) / (na + nb - 2));
    g = (mean(a) - mean(b)) / pooled * (1 - 3 / (4 * (na + nb) - 9));
end
