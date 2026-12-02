function outFile = plot_gc_coherograms()
%PLOT_GC_COHEROGRAMS Global coherence over time and frequency for every child: global coherograms.
%   Each panel is one child's global coherence at each frequency (0.5-30 Hz, rows) and each
%   20 s block of the 120 s epoch (6 columns), the values the child's spectrum averages. Rows
%   of panels: Control then CP, each youngest to oldest, and the group median coherogram at the
%   end of each row. One colour scale for all panels. A steady picture across blocks means the
%   epoch's global coherence did not drift. Writes gc_coherograms.png.
    outDir = fullfile(project_paths().outputsDir, 'additional', 'global_coherence');
    cohort = get_cohort();
    [~, ~, S] = load_child_gc(cohort);
    keep = S.freq >= 0.5;  freq = S.freq(keep);
    nBlocks = size(S.gcBlocks, 3);
    t = ((1:nBlocks) - 0.5) * S.blockSeconds;
    groups = ["Control" "CP"];
    nCol = max(arrayfun(@(g) sum(S.groupLabel == g), groups)) + 1;
    fig = figure('Color', 'w', 'Position', [40 40 175 * nCol, 640], 'Visible', 'off');
    tl = tiledlayout(fig, 2, nCol, 'TileSpacing', 'tight', 'Padding', 'compact');
    for g = 1:2
        idx = find(S.groupLabel == groups(g));
        [~, order] = sort(S.ageYears(idx));  idx = idx(order);
        for k = 1:nCol
            ax = nexttile(tl, (g - 1) * nCol + k);
            if k <= numel(idx)
                img = squeeze(S.gcBlocks(idx(k), keep, :));
                name = sprintf('%s, %.1f y', groups(g), S.ageYears(idx(k)));
            elseif k == nCol
                img = squeeze(median(S.gcBlocks(idx, keep, :), 1));
                name = sprintf('%s median (n = %d)', groups(g), numel(idx));
            else
                axis(ax, 'off');  continue;
            end
            imagesc(ax, t, freq, img);  axis(ax, 'xy');  clim(ax, [0 0.7]);  colormap(ax, parula(256));
            title(ax, name, 'FontWeight', 'normal', 'FontSize', 9);
            if k == 1, ylabel(ax, 'Frequency (Hz)'); else, yticklabels(ax, []); end
            if g == 2, xlabel(ax, 'Time (s)'); else, xticklabels(ax, []); end
        end
    end
    cb = colorbar(ax);  cb.Layout.Tile = 'east';  cb.Label.String = 'Global coherence';
    title(tl, 'Global coherograms: global coherence in each 20 s block of the 120 s epoch, per child and group median', 'FontWeight', 'bold');
    outFile = fullfile(outDir, 'gc_coherograms.png');
    exportgraphics(fig, outFile, 'Resolution', 200);
    close(fig);
end
