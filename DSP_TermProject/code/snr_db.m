function s = snr_db(reference, y)
% SNR_DB  Signal-to-noise ratio of y, measured against the clean reference.
% Everything in y that differs from the reference counts as error.
N = min(length(reference), length(y));
reference = reference(1:N);
y = y(1:N);
s = 10*log10(sum(reference.^2) / sum((y - reference).^2));
end
