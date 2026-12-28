function [Irms, t0] = rms_window(t, I, window_s)
%RMS_WINDOW Highest RMS current over any sliding window of length window_s.
dt = t(2) - t(1);
w  = round(window_s/dt);
c  = cumsum([0; I(:).^2]);
m  = (c(w+1:end) - c(1:end-w)) / w;              % mean of I^2 per window
[mx, k] = max(m);
Irms = sqrt(mx);
t0 = t(k);
end
