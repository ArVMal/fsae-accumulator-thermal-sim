function [t, I] = synth_drive_cycle(p, mode)
%SYNTH_DRIVE_CYCLE Synthetic pack-current profile, scaled to a target RMS.
%   mode = 'endurance': lap durations from the recorded lap-time file (repeated
%                       to p.cycle.n_laps_endurance laps), regen kept, RMS = 40 A.
%   mode = 'autocross': one lap of p.cycle.autocross_lap_s, regen removed
%                       (hardest case), RMS = 60 A.
%   Positive current = discharge. Only the lap TIMES come from real data; the
%   within-lap shape is an illustrative template (params cycle.tpl_*).
dt = p.cycle.dt_s;
switch mode
    case 'endurance'
        T = readtable(fullfile(fileparts(mfilename('fullpath')), '..', 'data', 'public', p.cycle.lap_file));
        laps = T.time_s(:);
        laps = repmat(laps, ceil(p.cycle.n_laps_endurance/numel(laps)), 1);
        laps = laps(1:p.cycle.n_laps_endurance);
        target = p.req.I_rms_endurance_A;  keepRegen = true;
    case 'autocross'
        laps = p.cycle.autocross_lap_s;
        target = p.req.I_rms_autocross_A;  keepRegen = false;
    otherwise
        error('Unknown mode "%s". Use "endurance" or "autocross".', mode);
end

edges = [0, cumsum(p.cycle.tpl_frac(:))'];       % template breakpoints, 0..1
edges(end) = 1;
I = [];
for k = 1:numel(laps)
    n  = round(laps(k)/dt);
    ph = ((0:n-1)' + 0.5) / n;                   % lap phase of each sample
    seg = discretize(ph, edges);
    v = p.cycle.tpl_lvl(seg);
    I = [I; v(:)]; %#ok<AGROW>
end
if ~keepRegen, I = max(I, 0); end

w = max(1, round(p.cycle.smooth_s/dt));          % smoothing without toolboxes
I = conv(I, ones(w,1)/w, 'same');
if ~keepRegen, I = max(I, 0); end

I = I * (target / sqrt(mean(I.^2)));             % scale to the target RMS
t = (0:numel(I)-1)' * dt;
end
