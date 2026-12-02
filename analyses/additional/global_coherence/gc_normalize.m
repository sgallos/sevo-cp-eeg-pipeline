function Cn = gc_normalize(C)
%GC_NORMALIZE Scale each cross-spectral matrix to unit power on every channel (coherency matrix).
%   Cn = GC_NORMALIZE(C), with C channels x channels x frequencies x segments, divides entry
%   (i, j) by sqrt(S_ii * S_jj). Every channel then has power 1, and each off-diagonal entry is
%   the complex coherency of that pair. This is the scaling of the thesis GC_eig.m, method 2.
%   It is a check, not the primary method: on the unscaled matrix (Cornelissen 2018, Cimenser
%   2011) a channel with more power carries more of the leading eigenvector, so |u_1|^2 partly
%   reflects where power is. On the scaled matrix the leading mode reflects coordination only.
    Cn = C;
    for t = 1:size(C, 4)
        for f = 1:size(C, 3)
            d = sqrt(real(diag(C(:, :, f, t))));
            Cn(:, :, f, t) = C(:, :, f, t) ./ (d * d');
        end
    end
end
