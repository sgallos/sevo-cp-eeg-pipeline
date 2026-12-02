function D = gc_decompose(C)
%GC_DECOMPOSE Global coherence and leading eigenvector of each cross-spectral matrix.
%   D = GC_DECOMPOSE(C) with C channels x channels x frequencies x segments (gc_cross_spectra).
%   For each matrix S with eigendecomposition S = U Lambda U^H:
%     gc = lambda_max / sum(lambda)      global coherence (Cimenser et al. 2011)
%     u  = the leading eigenvector       |u|^2 is each channel's share of the leading mode
%   A median taken entry by entry keeps S Hermitian but not necessarily positive semi-definite,
%   so a few eigenvalues can be slightly negative. As in the published code (GlobalCoherence.m),
%   singular values are used, which are the absolute eigenvalues. Two checks come with it:
%     negativeShare  sum of |negative eigenvalues| / sum of |eigenvalues|
%     gcPositive     lambda_max / sum of the positive eigenvalues (negative ones set to 0)
%   D has gc, gcPositive, negativeShare (frequencies x segments) and u (channels x frequencies
%   x segments).
    [nChan, ~, nF, nSeg] = size(C);
    [gc, gcPositive, negativeShare] = deal(nan(nF, nSeg));
    u = complex(nan(nChan, nF, nSeg));
    for t = 1:nSeg
        for f = 1:nF
            A = C(:, :, f, t);
            A = (A + A') / 2;                         % exactly Hermitian (removes rounding)
            [V, E] = eig(A, 'vector');
            [~, order] = sort(abs(E), 'descend');
            E = E(order);  V = V(:, order);
            gc(f, t) = abs(E(1)) / sum(abs(E));      % = largest singular value / sum, as svd
            gcPositive(f, t) = max(E(1), 0) / sum(max(E, 0));
            negativeShare(f, t) = sum(abs(E(E < 0))) / sum(abs(E));
            u(:, f, t) = V(:, 1);
        end
    end
    D = struct('gc', gc, 'gcPositive', gcPositive, 'negativeShare', negativeShare, 'u', u);
end
