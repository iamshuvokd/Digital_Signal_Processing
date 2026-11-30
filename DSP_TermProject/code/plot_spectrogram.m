function plot_spectrogram(x, fs, ttl)
% PLOT_SPECTROGRAM  Short-time Fourier transform shown as an image.
% Window 32 ms (Hann), 75 % overlap.
L    = round(0.032*fs);
hop  = round(L/4);
nfft = 2^nextpow2(L);
w    = 0.5 - 0.5*cos(2*pi*(0:L-1)'/L);

nFrames = 1 + floor((length(x) - L)/hop);
S = zeros(nfft/2+1, nFrames);
for k = 1:nFrames
    seg    = x((k-1)*hop + (1:L));          % cut one frame
    X      = fft(seg(:).*w, nfft);          % window it and transform
    S(:,k) = 2*abs(X(1:nfft/2+1))/sum(w);
end

t = ((0:nFrames-1)*hop + L/2)/fs;
f = (0:nfft/2)*fs/nfft;
imagesc(t, f/1000, 20*log10(S + 1e-6));
axis xy;
caxis([-90 -10]);                           % same colour scale in every plot
colormap(jet);
colorbar;
xlabel('Time (s)');
ylabel('Frequency (kHz)');
title(ttl);
end
