function R = global_coherence_cornelissen(data, Fs, s)
%GLOBAL_COHERENCE_CORNELISSEN Global coherence and spatial coherence for one recording.
%   R = GLOBAL_COHERENCE_CORNELISSEN(data, Fs, s) with data samples x channels and s from
%   gc_settings (default gc_settings()). The three steps are
%     gc_fourier        tapered Fourier coefficients of every 2 s window
%     gc_cross_spectra  cross-spectral matrices, median over blocks of 10 windows
%     gc_decompose      global coherence and leading eigenvector at each frequency and block
%   R has freq (Hz), and, with one column per block (or window), gc, gcPositive and
%   negativeShare (frequencies x segments) and u (channels x frequencies x segments).
%   Global coherence of a frequency for the whole recording is the mean over segments.
    if nargin < 3, s = gc_settings(); end
    [X, freq] = gc_fourier(data, Fs, s);
    D = gc_decompose(gc_cross_spectra(X, s));
    R = D;  R.freq = freq;  R.nWindows = size(X, 4);
end
