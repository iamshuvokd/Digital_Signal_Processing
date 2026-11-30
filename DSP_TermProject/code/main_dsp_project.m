%% Digital Signal Processing - Term Project
%  Speech noise removal: hum and whistle suppression, filtering,
%  downsampling (aliasing) and reconstruction.
%
%  Run this file from anywhere.  It reads ../data/clean_speech.wav and
%  writes audio to ../audio, figures to ../figures and numbers to ../results.
%  Works in MATLAB (Signal Processing Toolbox) and GNU Octave (signal package).

clear; close all; clc;

if exist('OCTAVE_VERSION', 'builtin')
    pkg load signal;
    graphics_toolkit('qt');    % needed to export hidden figures
end

root = fullfile(fileparts(mfilename('fullpath')), '..');
addpath(fullfile(root, 'code'));
audioDir  = fullfile(root, 'audio');
figDir    = fullfile(root, 'figures');
resultDir = fullfile(root, 'results');
for d = {audioDir, figDir, resultDir}
    if ~exist(d{1}, 'dir'), mkdir(d{1}); end
end

%% Parameters (change these to experiment)
humFreq     = 60;            % mains hum in Korea (Hz)
humAmp      = 0.08;          % hum amplitude
harmAmp     = 0.04;          % 2nd harmonic (120 Hz) amplitude
whistleFreq = 5500;          % high-pitched interference (Hz)
whistleAmp  = 0.06;          % whistle amplitude
whiteStd    = 0.003;         % background white noise (standard deviation)

notchBW     = 10;            % notch bandwidth (Hz)   - chosen from experiment (D)
fc          = 7000;          % low-pass cutoff (Hz)   - chosen from experiment (A)
order       = 6;             % Butterworth order

M           = 2;             % downsampling factor

showFigures = true;          % true: show graphs on screen, false: only save
figVis = 'off';
if showFigures, figVis = 'on'; end

%% 1. Load the clean signal
[clean, fs] = audioread(fullfile(root, 'data', 'clean_speech.wav'));
clean = clean(:,1);                          % use one channel
clean = clean - mean(clean);                 % remove DC offset
clean = 0.6 * clean / max(abs(clean));       % leave headroom for the noise
N = length(clean);
t = (0:N-1)'/fs;
fprintf('Loaded %.2f s of speech at %d Hz\n', N/fs, fs);

%% 2. Add controlled noise
if exist('rng', 'file') || exist('rng', 'builtin')
    rng(7);                                  % repeatable random noise
else
    randn('state', 7);
end
unitHum     = sin(2*pi*humFreq*t);
unitHarm    = sin(2*pi*2*humFreq*t);
unitWhistle = sin(2*pi*whistleFreq*t);
unitWhite   = randn(N,1);

interference = humAmp*unitHum + harmAmp*unitHarm + ...
               whistleAmp*unitWhistle + whiteStd*unitWhite;
noisy = clean + interference;

%% 3. Digital filtering: three notches followed by a low-pass filter
tones    = [humFreq, 2*humFreq, whistleFreq];
filtered = denoise(noisy, fs, tones, notchBW, fc, order);

% FIR alternative for comparison (linear phase, windowed-sinc design)
firOrder = 100;
bFIR = fir1(firOrder, fc/(fs/2));
yFIR = noisy;
for f0 = tones
    [b, a] = notch_design(f0, notchBW, fs);
    yFIR = filtfilt(b, a, yFIR);
end
yFIR = filter(bFIR, 1, [yFIR; zeros(firOrder/2,1)]);
yFIR = yFIR(firOrder/2+1:end);               % compensate the group delay

snrNoisy    = snr_db(clean, noisy);
snrFiltered = snr_db(clean, filtered);
snrFIR      = snr_db(clean, yFIR);

%% 4. Downsampling and aliasing
fsLow = fs/M;
% (a) Naive: keep every M-th sample of the NOISY signal -> aliasing
downNaive = noisy(1:M:end);
% (b) Proper: low-pass below the new Nyquist frequency first, then keep
aaOrder = 128;
bAA = fir1(aaOrder, 0.9/M);
tmp = filter(bAA, 1, [noisy; zeros(aaOrder/2,1)]);
tmp = tmp(aaOrder/2+1:end);
downAA = tmp(1:M:end);
% (c) Proper downsampling of the DENOISED signal
tmp = filter(bAA, 1, [filtered; zeros(aaOrder/2,1)]);
tmp = tmp(aaOrder/2+1:end);
downClean = tmp(1:M:end);

% Predicted alias of the whistle at the new sampling rate
aliasFreq = abs(whistleFreq - fsLow*round(whistleFreq/fsLow));

%% 5. Reconstruction: insert zeros, then interpolate with a low-pass filter
up = zeros(length(downClean)*M, 1);
up(1:M:end) = downClean;
bInt  = M * fir1(aaOrder, 1/M);              % gain M restores amplitude
recon = filter(bInt, 1, [up; zeros(aaOrder/2,1)]);
recon = recon(aaOrder/2+1:end);
recon = recon(1:N);
snrRecon = snr_db(clean, recon);

%% 6. Save the audio at every key stage
% One common scale keeps the loudness comparable between files.
signals = {clean, noisy, filtered, downNaive, downAA, downClean, recon};
scale = 0.99 / max(cellfun(@(s) max(abs(s)), signals));
scale = min(scale, 1);
names = {'1_original', '2_noisy', '3_filtered', ...
         '4a_downsampled_aliased', '4b_downsampled_antialias', ...
         '4c_downsampled_filtered', '5_reconstructed'};
rates = [fs, fs, fs, fsLow, fsLow, fsLow, fs];
for k = 1:numel(signals)
    audiowrite(fullfile(audioDir, [names{k} '.wav']), scale*signals{k}, rates(k));
end

%% 7. Time-domain figures
sig    = {clean, noisy, filtered, recon};
labels = {'Original', 'Noisy', 'Filtered', 'Reconstructed'};

fig = figure('visible', figVis);
for k = 1:4
    subplot(4,1,k);
    plot(t, sig{k});
    ylim([-1 1]); xlim([0 t(end)]); grid on;
    ylabel('Amplitude'); title(labels{k});
end
xlabel('Time (s)');
save_figure(fig, figDir, '01_time_full');

% 40 ms zoom around the loudest part of the speech
[~, iMax] = max(abs(clean));
i1 = max(1, iMax - round(0.02*fs));
idx = i1:(i1 + round(0.04*fs));
fig = figure('visible', figVis);
for k = 1:4
    subplot(4,1,k);
    plot(1000*t(idx), sig{k}(idx));
    ylim([-1 1]); xlim(1000*[t(idx(1)) t(idx(end))]); grid on;
    ylabel('Amplitude'); title(labels{k});
end
xlabel('Time (ms)');
save_figure(fig, figDir, '02_time_zoom');

%% 8. Frequency-domain figures
fig = figure('visible', figVis);
for k = 1:4
    subplot(2,2,k);
    [f, mag] = spectrum_db(sig{k}, fs);
    plot(f/1000, mag);
    xlim([0 fs/2000]); ylim([-110 0]); grid on;
    xlabel('Frequency (kHz)'); ylabel('Magnitude (dB)'); title(labels{k});
end
save_figure(fig, figDir, '03_fft');

% Filter frequency responses (single pass; filtfilt doubles the dB values)
[bLP, aLP] = butter(order, fc/(fs/2), 'low');
[hLP, f] = freqz(bLP, aLP, 4096, fs);
hFIR = freqz(bFIR, 1, 4096, fs);
hN = ones(size(hLP));
for f0 = tones
    [b, a] = notch_design(f0, notchBW, fs);
    hN = hN .* freqz(b, a, 4096, fs);
end
fig = figure('visible', figVis);
subplot(2,1,1);
plot(f/1000, 20*log10(abs(hN) + 1e-6));
ylim([-60 5]); grid on; title('Cascade of three notch filters');
ylabel('Magnitude (dB)');
subplot(2,1,2);
plot(f/1000, 20*log10(abs(hLP) + 1e-6), ...
     f/1000, 20*log10(abs(hFIR) + 1e-6));
ylim([-90 5]); grid on; title('Low-pass filters');
xlabel('Frequency (kHz)'); ylabel('Magnitude (dB)');
legend(sprintf('Butterworth IIR, order %d', order), ...
       sprintf('FIR (Hamming), order %d', firOrder), 'location', 'southwest');
save_figure(fig, figDir, '04_filter_response');

%% 9. Spectrogram figures
fig = figure('visible', figVis);
for k = 1:4
    subplot(2,2,k);
    plot_spectrogram(sig{k}, fs, labels{k});
end
save_figure(fig, figDir, '05_spectrograms');

%% 10. Aliasing figures
fig = figure('visible', figVis);
subplot(3,1,1);
[f, mag] = spectrum_db(noisy, fs);
plot(f/1000, mag); xlim([0 fs/2000]); ylim([-110 0]); grid on;
title(sprintf('Noisy, fs = %d Hz (whistle at %d Hz)', fs, whistleFreq));
ylabel('dB');
subplot(3,1,2);
[f, mag] = spectrum_db(downNaive, fsLow);
plot(f/1000, mag); xlim([0 fs/2000]); ylim([-110 0]); grid on;
title(sprintf('Downsampled by %d without anti-aliasing (alias at %d Hz)', ...
              M, aliasFreq));
ylabel('dB');
subplot(3,1,3);
[f, mag] = spectrum_db(downAA, fsLow);
plot(f/1000, mag); xlim([0 fs/2000]); ylim([-110 0]); grid on;
title(sprintf('Downsampled by %d with anti-aliasing filter', M));
xlabel('Frequency (kHz)'); ylabel('dB');
save_figure(fig, figDir, '06_aliasing_fft');

fig = figure('visible', figVis);
subplot(1,3,1); plot_spectrogram(noisy, fs, 'Noisy (16 kHz)'); ylim([0 8]);
subplot(1,3,2); plot_spectrogram(downNaive, fsLow, 'No anti-aliasing'); ylim([0 8]);
subplot(1,3,3); plot_spectrogram(downAA, fsLow, 'With anti-aliasing'); ylim([0 8]);
save_figure(fig, figDir, '07_aliasing_spectrogram');

%% 11. Experiments: change one parameter at a time
fid = fopen(fullfile(resultDir, 'results.txt'), 'w');
fprintf(fid, 'MAIN RESULT (fc = %d Hz, order = %d, notch BW = %d Hz)\n', ...
        fc, order, notchBW);
fprintf(fid, 'SNR noisy          : %6.2f dB\n', snrNoisy);
fprintf(fid, 'SNR filtered (IIR) : %6.2f dB\n', snrFiltered);
fprintf(fid, 'SNR filtered (FIR) : %6.2f dB\n', snrFIR);
fprintf(fid, 'SNR reconstructed  : %6.2f dB (M = %d)\n', snrRecon, M);

% (A) cutoff frequency
fcList = [2000 3000 4000 5000 6000 6500 7000 7500];
snrFc = arrayfun(@(v) snr_db(clean, ...
        denoise(noisy, fs, tones, notchBW, v, order)), fcList);
% (B) filter order
orderList = [1 2 4 6 8 10];
snrOrder = arrayfun(@(v) snr_db(clean, ...
        denoise(noisy, fs, tones, notchBW, fc, v)), orderList);
% (C) noise amplitude (all noise sources scaled together)
gainList = [0.25 0.5 1 2 4];
snrIn = zeros(size(gainList)); snrOut = snrIn;
for k = 1:numel(gainList)
    x = clean + gainList(k)*interference;
    snrIn(k)  = snr_db(clean, x);
    snrOut(k) = snr_db(clean, denoise(x, fs, tones, notchBW, fc, order));
end
% (D) notch bandwidth
bwList = [2 5 10 20 40 80 160];
snrBW = arrayfun(@(v) snr_db(clean, ...
        denoise(noisy, fs, tones, v, fc, order)), bwList);
% (E) downsampling factor, with and without anti-aliasing
mList = [2 3 4 5 8];
snrAA = zeros(size(mList)); snrNo = snrAA;
for k = 1:numel(mList)
    m = mList(k);
    for useAA = [true false]
        x = filtered;
        if useAA
            h = fir1(aaOrder, 0.9/m);
            x = filter(h, 1, [x; zeros(aaOrder/2,1)]);
            x = x(aaOrder/2+1:end);
        end
        d = x(1:m:end);
        u = zeros(length(d)*m, 1);
        u(1:m:end) = d;
        h = m * fir1(aaOrder, 1/m);
        r = filter(h, 1, [u; zeros(aaOrder/2,1)]);
        r = r(aaOrder/2+1:end);
        if useAA
            snrAA(k) = snr_db(clean, r);
        else
            snrNo(k) = snr_db(clean, r);
        end
    end
end

fprintf(fid, '\n(A) Cutoff (Hz) -> SNR (dB)\n');
fprintf(fid, '%6d  %6.2f\n', [fcList; snrFc]);
fprintf(fid, '\n(B) Order -> SNR (dB)\n');
fprintf(fid, '%6d  %6.2f\n', [orderList; snrOrder]);
fprintf(fid, '\n(C) Noise gain -> input SNR, output SNR (dB)\n');
fprintf(fid, '%6.2f  %6.2f  %6.2f\n', [gainList; snrIn; snrOut]);
fprintf(fid, '\n(D) Notch bandwidth (Hz) -> SNR (dB)\n');
fprintf(fid, '%6d  %6.2f\n', [bwList; snrBW]);
fprintf(fid, '\n(E) M -> SNR with anti-aliasing, without (dB)\n');
fprintf(fid, '%6d  %6.2f  %6.2f\n', [mList; snrAA; snrNo]);
fclose(fid);
type(fullfile(resultDir, 'results.txt'));

fig = figure('visible', figVis);
subplot(2,2,1); plot(fcList/1000, snrFc, '-o', 'linewidth', 1.5); grid on;
xlabel('Cutoff frequency (kHz)'); ylabel('SNR (dB)'); title('Cutoff frequency');
subplot(2,2,2); plot(orderList, snrOrder, '-o', 'linewidth', 1.5); grid on;
xlabel('Butterworth order'); ylabel('SNR (dB)'); title('Filter order');
subplot(2,2,3); plot(gainList, snrIn, '-o', gainList, snrOut, '-s', ...
                     'linewidth', 1.5); grid on;
xlabel('Noise amplitude multiplier'); ylabel('SNR (dB)'); title('Noise amplitude');
legend('Before filtering', 'After filtering', 'location', 'east');
subplot(2,2,4); plot(mList, snrAA, '-o', mList, snrNo, '-s', ...
                     'linewidth', 1.5); grid on;
xlabel('Downsampling factor M'); ylabel('SNR (dB)'); title('Downsampling factor');
legend('With anti-aliasing', 'Without', 'location', 'northeast');
save_figure(fig, figDir, '08_experiments');

fig = figure('visible', figVis);
semilogx(bwList, snrBW, '-o', 'linewidth', 1.5); grid on;
xlabel('Notch bandwidth (Hz)'); ylabel('SNR (dB)');
title('Effect of notch bandwidth');
save_figure(fig, figDir, '09_notch_bandwidth');

disp('Done. See the audio, figures and results folders.');
