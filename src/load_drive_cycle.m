function [t, I] = load_drive_cycle(p, mode, file)
%LOAD_DRIVE_CYCLE Return a pack-current profile.
%   [t, I] = load_drive_cycle(p, 'endurance')   synthetic (default)
%   [t, I] = load_drive_cycle(p, 'endurance', 'data/public/mylog.csv')
%   A log file needs two columns with a header: time_s, current_A.
if nargin < 3 || isempty(file)
    [t, I] = synth_drive_cycle(p, mode);
else
    T = readtable(file);
    t = T.time_s(:);  I = T.current_A(:);
    assert(all(diff(t) > 0), 'Time must be strictly increasing.');
end
end
