function y = denoise(x, fs, toneFreqs, notchBW, fc, order)
% DENOISE  Remove tonal interference, then low-pass filter the speech.
%   x         : noisy signal (column vector)
%   toneFreqs : interference frequencies to notch out (Hz)
%   notchBW   : notch bandwidth (Hz)
%   fc        : Butterworth low-pass cutoff (Hz)
%   order     : Butterworth order
%
% filtfilt runs each filter forwards and backwards.  This cancels the phase
% shift and applies the magnitude response twice.

y = x;
for f0 = toneFreqs                       % one notch per interfering tone
    [b, a] = notch_design(f0, notchBW, fs);
    y = filtfilt(b, a, y);
end

[b, a] = butter(order, fc/(fs/2), 'low');
y = filtfilt(b, a, y);
end
