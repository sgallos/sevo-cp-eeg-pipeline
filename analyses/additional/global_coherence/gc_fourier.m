function [X, freq] = gc_fourier(data, Fs, s)
%GC_FOURIER Tapered Fourier coefficients of every window, the input of the cross-spectra.
%   [X, freq] = GC_FOURIER(data, Fs, s) with data samples x channels and s from gc_settings.
%   Windows are s.windowSec long and start every s.stepSec; each is linearly detrended, as in
%   the published code. X is frequencies x channels x tapers x windows, for 0 to s.maxHz.
%   The frequency step is 1 / s.windowSec (0.5 Hz for 2 s windows).
    nWin = round(s.windowSec * Fs);  nStep = round(s.stepSec * Fs);
    tapers = dpss(nWin, s.TW, s.K);
    freq = (0:nWin - 1)' * Fs / nWin;
    keep = freq <= s.maxHz;
    freq = freq(keep);
    nWindows = floor((size(data, 1) - nWin) / nStep) + 1;
    X = complex(zeros(numel(freq), size(data, 2), s.K, nWindows));
    for w = 1:nWindows
        seg = detrend(data((w - 1) * nStep + (1:nWin), :));
        for k = 1:s.K
            F = fft(seg .* tapers(:, k));
            X(:, :, k, w) = F(keep, :);
        end
    end
end
