function C = gc_cross_spectra(X, s)
%GC_CROSS_SPECTRA Cross-spectral matrices, one per block (or per window), from gc_fourier output.
%   C = GC_CROSS_SPECTRA(X, s) returns channels x channels x frequencies x segments.
%   For each window w and frequency f, with x_k the vector of every channel's coefficient for
%   taper k, the window's matrix is the mean over tapers,
%       S_w(f) = (1/K) sum_k x_k(f) x_k(f)^H.
%   The windows are then combined as s.combine says (see gc_settings). For "blockMedian" the
%   real and imaginary parts of every entry are replaced by their medians over each block of
%   s.blockWindows consecutive windows. Windows after the last full block are not used.
    [nF, nChan, K, nWindows] = size(X);
    S = complex(zeros(nChan, nChan, nF, nWindows));
    for w = 1:nWindows
        for f = 1:nF
            x = reshape(X(f, :, :, w), nChan, K);
            S(:, :, f, w) = (x * x') / K;
        end
    end
    switch string(s.combine)
        case {"blockMedian", "blockMean"}
            nBlocks = floor(nWindows / s.blockWindows);
            C = complex(zeros(nChan, nChan, nF, nBlocks));
            for b = 1:nBlocks
                in = S(:, :, :, (b - 1) * s.blockWindows + (1:s.blockWindows));
                if s.combine == "blockMedian"
                    C(:, :, :, b) = median(real(in), 4) + 1i * median(imag(in), 4);
                else
                    C(:, :, :, b) = mean(in, 4);
                end
            end
        case "runningMedian"
            % As GlobalCoherence.m (Cornelissen et al. 2015): medfilt1 over windows, order 5,
            % with MATLAB's default zero padding at the two ends.
            C = medfilt1(real(S), 5, [], 4) + 1i * medfilt1(imag(S), 5, [], 4);
        otherwise
            error('gc_cross_spectra:combine', 'Unknown combine setting "%s".', s.combine);
    end
end
