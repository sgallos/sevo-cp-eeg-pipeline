function outFile = run_gc_group_topoplots()
%RUN_GC_GROUP_TOPOPLOTS Spatial coherence maps, Control, CP and CP - Control, for alpha, delta, theta.
%   The layout of the band power maps (topoplots/run_group_topoplots.m): group medians of
%   |u_1|^2 with one colour scale per band, then CP - Control as Hedges' g with the spatial
%   cluster test (draw_group_effect_rows.m). The title gives each band's global coherence
%   (group medians and permutation p, gc_band_statistics.m). Writes gc_group_topoplots.png and
%   gc_group_map_statistics.csv.
    outDir = fullfile(project_paths().outputsDir, 'additional', 'global_coherence');
    cohort = get_cohort();
    [W, G] = load_child_gc(cohort);
    edges = state_space_bands();
    bands = ["alpha" "delta" "theta"];
    [~, order] = ismember(bands, string({edges.name}));  edges = edges(order);
    labels = arrayfun(@(e) sprintf('%s, %g-%g Hz', upper(e.name), e.lowHz, e.highHz), edges, 'UniformOutput', false);

    stats = gc_band_statistics(G);
    [~, order] = ismember(bands, stats.band);  stats = stats(order, :);
    lines = arrayfun(@(i) sprintf('%s GC: Control %.3f, CP %.3f, p = %.2f', upper(stats.band(i)), ...
        stats.controlMedian(i), stats.cpMedian(i), stats.pPermutation(i)), 1:height(stats), 'UniformOutput', false);
    figTitle = {sprintf(['Spatial coherence |u_1|^2 (Cornelissen 2018), group medians, %d Control and %d CP children; ' ...
        'CP - Control as Hedges'' g'], sum(cohort.groupLabel == "Control"), sum(cohort.groupLabel == "CP")), ...
        ['Global coherence (group medians): ' strjoin(lines, ';   ')]};
    S = draw_group_effect_rows(W, bands, string(labels), repmat("|u_1|^2 (share of the mode)", 1, numel(bands)), ...
        figTitle, fullfile(outDir, 'gc_group_topoplots.png'));
    outFile = fullfile(outDir, 'gc_group_map_statistics.csv');
    writetable(S, outFile);
end
