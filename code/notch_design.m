function [b, a] = notch_design(f0, bw, fs)
% NOTCH_DESIGN  Second-order IIR notch filter by pole-zero placement.
%   f0 : frequency to remove (Hz)
%   bw : approximate -3 dB width of the notch (Hz)
%   fs : sampling frequency (Hz)
%
% Zeros sit on the unit circle at +/-w0 (complete rejection of f0).
% Poles sit at the same angle with radius r < 1, so the gain returns to
% about 1 away from f0.  A radius closer to 1 gives a narrower notch.

w0 = 2*pi*f0/fs;                 % notch frequency (rad/sample)
r  = 1 - pi*bw/fs;               % pole radius

b = [1, -2*cos(w0), 1];          % numerator   (zeros)
a = [1, -2*r*cos(w0), r^2];      % denominator (poles)

% Normalise to unit gain at the band edge farthest from the notch
if f0 < fs/4
    z = -1;                      % Nyquist frequency
else
    z = 1;                       % DC
end
b = b * polyval(a, z) / polyval(b, z);
end
