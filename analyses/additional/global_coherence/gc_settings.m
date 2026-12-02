function s = gc_settings()
%GC_SETTINGS Global coherence settings, following Cornelissen et al. 2018 (Br J Anaesth 120:1274).
%   Their Methods: non-overlapping 2 s windows, the cross-spectral matrix in each window, then
%   the median over 10 windows of the real and of the imaginary part of every entry, "to remove
%   the noise artefact", then an eigendecomposition at each frequency. Global coherence is the
%   largest eigenvalue over the sum of eigenvalues (Cimenser et al. 2011). The tapers (time-
%   bandwidth 2, 3 tapers) are those of their published code (Cornelissen et al. 2015, eLife,
%   Source code 1), because the 2018 paper does not state them.
%
%   Fields
%     windowSec    window length (s)
%     stepSec      start-to-start spacing of windows (s); equal to windowSec = non-overlapping
%     TW, K        multitaper time-bandwidth and number of tapers
%     combine      how windows are combined into one cross-spectral matrix:
%                    "blockMedian"   median of real and imaginary parts over blocks of
%                                    blockWindows windows (Cornelissen 2018, the primary setting)
%                    "blockMean"     mean over the same blocks (Cimenser et al. 2011; the thesis
%                                    GC_eig method 0)
%                    "runningMedian" a running median over 5 windows with zero padding at the
%                                    ends, one matrix per window (the published 2015 code)
%     blockWindows windows per block
%     maxHz        highest frequency kept
    s = struct('windowSec', 2, 'stepSec', 2, 'TW', 2, 'K', 3, ...
        'combine', "blockMedian", 'blockWindows', 10, 'maxHz', 30);
end
