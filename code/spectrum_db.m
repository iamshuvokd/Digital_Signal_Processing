function [f, mag] = spectrum_db(x, fs)
% SPECTRUM_DB  Single-sided FFT amplitude spectrum in dB.
N    = length(x);
w    = 0.5 - 0.5*cos(2*pi*(0:N-1)'/N);     % Hann window (reduces leakage)
nfft = 2^nextpow2(N);
X    = fft(x(:).*w, nfft);
X    = X(1:nfft/2+1);
amp  = 2*abs(X)/sum(w);                    % a tone of amplitude A reads A
mag  = 20*log10(amp + 1e-6);
f    = (0:nfft/2)'*fs/nfft;
end
