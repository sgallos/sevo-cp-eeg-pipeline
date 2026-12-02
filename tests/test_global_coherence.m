function tests = test_global_coherence
%TEST_GLOBAL_COHERENCE Checks each step of the Cornelissen 2018 global coherence on simulated data.
%   The cross-checks against the earlier implementations (Cornelissen's published
%   GlobalCoherence.m and the thesis GC_eig.m) need code that is not in this repository; their
%   results are reported in docs/global_coherence.md.
    tests = functiontests(localfunctions);
end

function setupOnce(~)
    repoRoot = fileparts(fileparts(mfilename('fullpath')));
    addpath(repoRoot);
    addpath(fullfile(repoRoot, 'analyses', 'additional', 'global_coherence'));
end

function testSharedSourceGivesHighGCOnItsChannels(testCase)
    % A 10 Hz rhythm shared by channels 1-5 on top of independent noise: GC is high at 10 Hz,
    % near the noise level elsewhere, and the leading eigenvector sits on channels 1-5.
    rng(1);  Fs = 256;  t = (0:120 * Fs - 1)' / Fs;  nChan = 20;
    data = randn(numel(t), nChan);
    data(:, 1:5) = data(:, 1:5) + 3 * sin(2 * pi * 10 * t + 0.3);
    R = global_coherence_cornelissen(data, Fs, gc_settings());
    verifyEqual(testCase, size(R.gc, 2), 6);              % 60 windows of 2 s, blocks of 10
    gc = mean(R.gc, 2);
    verifyGreaterThan(testCase, gc(R.freq == 10), 0.9);
    verifyLessThan(testCase, gc(R.freq == 20), 0.25);
    w = mean(abs(R.u(:, R.freq == 10, :)).^2, 3);
    verifyGreaterThan(testCase, sum(w(1:5)), 0.99);
end

function testKnownGlobalCoherenceIsRecovered(testCase)
    % One broadband source shared by all N channels with power P, plus unit noise: the true
    % cross-spectral matrix is P*1*1' + I, so GC_true = (P*N + 1) / (P*N + N) at every frequency.
    % The block mean recovers it. The block median (primary) reads high values low, by about
    % 10% here, which docs/global_coherence.md explains; it stays between the floor and truth.
    rng(2);  Fs = 256;  N = 20;  P = 1;  truth = (P * N + 1) / (P * N + N);
    data = sqrt(P) * randn(120 * Fs, 1) * ones(1, N) + randn(120 * Fs, N);
    s = gc_settings();  s.combine = "blockMean";
    R = global_coherence_cornelissen(data, Fs, s);
    band = R.freq >= 1 & R.freq <= 30;
    verifyEqual(testCase, mean(R.gc(band, :), 'all'), truth, 'AbsTol', 0.03);
    w = mean(abs(R.u(:, band, :)).^2, [2 3]);              % the mode is spread evenly
    verifyEqual(testCase, w, ones(N, 1) / N, 'AbsTol', 0.01);
    M = global_coherence_cornelissen(data, Fs, gc_settings());
    estimate = mean(M.gc(band, :), 'all');
    verifyLessThan(testCase, estimate, truth);
    verifyGreaterThan(testCase, estimate, 0.8 * truth);
end

function testWeightsSumToOne(testCase)
    rng(3);  R = global_coherence_cornelissen(randn(256 * 40, 8), 256, gc_settings());
    verifyEqual(testCase, squeeze(sum(abs(R.u).^2, 1)), ones(numel(R.freq), size(R.u, 3)), 'AbsTol', 1e-10);
    verifyTrue(testCase, all(R.gc(:) >= 1 / 8 - 1e-12 & R.gc(:) <= 1));
end

function testOneWindowPerBlockIsTheTaperAverage(testCase)
    % With one window per block there is no median, so each block's matrix is that window's
    % multitaper cross-spectral matrix: compare with a direct computation.
    rng(4);  Fs = 256;  data = randn(Fs * 2, 4);  s = gc_settings();  s.blockWindows = 1;
    R = global_coherence_cornelissen(data, Fs, s);
    tapers = dpss(2 * Fs, s.TW, s.K);  seg = detrend(data);  f = find(R.freq == 10);
    C = zeros(4);
    for k = 1:s.K, X = fft(seg .* tapers(:, k));  x = X(f, :).';  C = C + x * x' / s.K; end
    e = eig((C + C') / 2);
    verifyEqual(testCase, R.gc(f, 1), max(e) / sum(e), 'AbsTol', 1e-10);
end

function testBlockMedianAndMeanAreEntrywise(testCase)
    % The block median is the median of each entry's real and imaginary parts over the block's
    % windows; the block mean is their average.
    rng(5);  Fs = 256;  s = gc_settings();
    [X, ~] = gc_fourier(randn(20 * Fs, 3), Fs, s);           % 10 windows = 1 block
    S = zeros(3, 3, 10);  f = 7;
    for w = 1:10, x = reshape(X(f, :, :, w), 3, []);  S(:, :, w) = x * x' / s.K; end
    C = gc_cross_spectra(X, s);
    verifyEqual(testCase, C(:, :, f, 1), median(real(S), 3) + 1i * median(imag(S), 3), 'AbsTol', 1e-9);
    s.combine = "blockMean";  C = gc_cross_spectra(X, s);
    verifyEqual(testCase, C(:, :, f, 1), mean(S, 3), 'AbsTol', 1e-9);
end

function testSubsetOfElectrodesIsASubmatrix(testCase)
    % compute_child_gc equalises electrode counts by taking submatrices of the block matrices.
    % Because the median is taken entry by entry, that equals computing on the subset directly.
    rng(6);  Fs = 256;  s = gc_settings();  data = randn(40 * Fs, 9);  pick = [2 3 5 8];
    [X, ~] = gc_fourier(data, Fs, s);
    C = gc_cross_spectra(X, s);
    viaSubmatrix = gc_decompose(C(pick, pick, :, :));
    direct = global_coherence_cornelissen(data(:, pick), Fs, s);
    verifyEqual(testCase, viaSubmatrix.gc, direct.gc, 'AbsTol', 1e-12);
end

function testWindowShuffleKeepsSpectraAndRemovesCoherence(testCase)
    % The no-shared-activity surrogate puts each channel's windows in its own random order. Each
    % channel's average power is unchanged; a rhythm shared by all channels stops being shared.
    rng(7);  Fs = 256;  t = (0:120 * Fs - 1)' / Fs;  N = 12;  s = gc_settings();
    data = randn(numel(t), N) + 3 * sin(2 * pi * 10 * t + cumsum(0.05 * randn(numel(t), 1))) * ones(1, N);
    [X, freq] = gc_fourier(data, Fs, s);
    Xs = X;
    for c = 1:N, Xs(:, c, :, :) = X(:, c, :, randperm(size(X, 4))); end
    s.combine = "blockMean";
    power = @(C) real(arrayfun(@(c) mean(C(c, c, :, :), 'all'), 1:N));
    verifyEqual(testCase, power(gc_cross_spectra(Xs, s)), power(gc_cross_spectra(X, s)), 'RelTol', 1e-10);
    s.combine = "blockMedian";
    before = gc_decompose(gc_cross_spectra(X, s));  after = gc_decompose(gc_cross_spectra(Xs, s));
    f = freq == 10;
    verifyGreaterThan(testCase, mean(before.gc(f, :)), 0.8);
    verifyLessThan(testCase, mean(after.gc(f, :)), 0.45);
end

function testEigenvaluesMatchSingularValues(testCase)
    % gc_decompose uses eig and the absolute eigenvalues, which are the singular values that the
    % published code's svd gives, also when the matrix has negative eigenvalues.
    rng(8);  A = randn(6) + 1i * randn(6);  A = A + A';      % Hermitian, indefinite
    D = gc_decompose(reshape(A, 6, 6, 1, 1));
    sv = svd(A);
    verifyEqual(testCase, D.gc, sv(1) / sum(sv), 'AbsTol', 1e-12);
    verifyGreaterThan(testCase, D.negativeShare, 0);
    verifyLessThanOrEqual(testCase, D.gcPositive, 1);
end

function testScaledMatrixIgnoresChannelGain(testCase)
    % gc_normalize scales every channel to unit power. Making one channel 10 times louder
    % changes the unscaled global coherence and pulls the leading mode toward that channel, but
    % leaves the scaled result unchanged.
    rng(9);  Fs = 256;  N = 8;  s = gc_settings();
    data = 0.5 * randn(60 * Fs, 1) * ones(1, N) + randn(60 * Fs, N);
    loud = data;  loud(:, 3) = 10 * loud(:, 3);
    C = gc_cross_spectra(gc_fourier(data, Fs, s), s);  Cl = gc_cross_spectra(gc_fourier(loud, Fs, s), s);
    Cn = gc_normalize(C);
    verifyEqual(testCase, real(squeeze(Cn(2, 2, :, :))), ones(size(Cn, 3), size(Cn, 4)), 'AbsTol', 1e-12);
    a = gc_decompose(Cn);  b = gc_decompose(gc_normalize(Cl));
    verifyEqual(testCase, b.gc, a.gc, 'AbsTol', 1e-10);
    u = gc_decompose(Cl);
    verifyGreaterThan(testCase, mean(abs(u.u(3, :, :)).^2, 'all'), 0.8);
end

function testScaledParticipationFindsCoordinatedNotLoudChannels(testCase)
    % run_gc_electrode_choice: participation = N |u_1|^2, 1 = an equal share. Channels 1-4 share
    % a 10 Hz rhythm, channel 9 is 10 times louder but shares nothing. On the scaled matrix,
    % channels 1-4 are above an equal share and channel 9 is below. On the raw matrix the loud
    % channel 9 is not below, because power pulls the leading mode toward it.
    rng(10);  Fs = 256;  N = 12;  s = gc_settings();  t = (0:120 * Fs - 1)' / Fs;
    data = randn(numel(t), N);
    data(:, 1:4) = data(:, 1:4) + 0.6 * sin(2 * pi * 10 * t + 0.3) * ones(1, 4);
    data(:, 9) = 10 * data(:, 9);
    [X, freq] = gc_fourier(data, Fs, s);
    C = gc_cross_spectra(X, s);
    at10 = freq == 10;
    scaled = gc_decompose(gc_normalize(C));
    raw = gc_decompose(C);
    pScaled = N * mean(abs(scaled.u(:, at10, :)).^2, 3);
    pRaw = N * mean(abs(raw.u(:, at10, :)).^2, 3);
    verifyGreaterThan(testCase, pScaled(1:4), 1);
    verifyLessThan(testCase, pScaled(9), 1);
    verifyGreaterThan(testCase, pRaw(9), pScaled(9));
end
