function run_tests(p)
%RUN_TESTS Verification checks from Phase 5. Fails loudly. Placeholders are
%   marked TODO and report "not implemented" so a pass is never faked.
if nargin < 1, p = load_params('public'); end
results = {};

% --- Implemented now ---------------------------------------------------
% Heat per cell: 6.57 mohm, pack current 40 A and 60 A on a 3P group
Q40 = heat_cell(p, 40, 25);  Q60 = heat_cell(p, 60, 25);
results = record(results, 'Heat at 40 A pack RMS, about 1.17 W/cell', abs(Q40-1.168) < 0.02, sprintf('%.3f W',Q40));
results = record(results, 'Heat at 60 A pack RMS, about 2.63 W/cell', abs(Q60-2.628) < 0.02, sprintf('%.3f W',Q60));

% Heat scales with I^2
results = record(results, 'Heat scales with current squared', abs(Q60/Q40 - (60/40)^2) < 1e-9);

% DCIR rises when cold
results = record(results, 'DCIR higher at 10 C than at 40 C', dcir_at_temperature(p,10) > dcir_at_temperature(p,40));

% Biot number above 0.1 at the team's h range (single node invalid)
results = record(results, 'Biot number > 0.1 at h = 56 W/m2K', biot_number(p,56) > 0.1, sprintf('Bi = %.2f', biot_number(p,56)));

% Steady radial gradient formula against hand calculation (team slides: ~1.6 C at 1.17 W)
results = record(results, 'Radial dT at 1.17 W within 5 % of 1.64 C', abs(radial_dT_steady(p,1.17)-1.64)/1.64 < 0.05, ...
    sprintf('%.2f C', radial_dT_steady(p,1.17)));

% Pack heat capacity: 420 cells
C_pack = cell_heat_capacity(p)*p.pack.n_series*p.pack.n_parallel;
results = record(results, 'Pack heat capacity about 26.1 kJ/K', abs(C_pack-26.08e3) < 100, sprintf('%.1f kJ/K', C_pack/1e3));

% Synthetic drive cycle: RMS targets, durations, hardest-window RMS
[te, Ie] = synth_drive_cycle(p, 'endurance');
[ta, Ia] = synth_drive_cycle(p, 'autocross');
results = record(results, 'Endurance cycle RMS = 40 A', abs(sqrt(mean(Ie.^2))-p.req.I_rms_endurance_A) < 0.2, sprintf('%.2f A', sqrt(mean(Ie.^2))));
results = record(results, 'Autocross cycle RMS = 60 A', abs(sqrt(mean(Ia.^2))-p.req.I_rms_autocross_A) < 0.3, sprintf('%.2f A', sqrt(mean(Ia.^2))));
results = record(results, 'Autocross cycle has no regen', min(Ia) >= 0);
results = record(results, 'Endurance cycle has regen', min(Ie) < 0);
results = record(results, 'Peak current below limit', max([Ie; Ia]) <= p.cycle.peak_limit_A, sprintf('%.0f A', max([Ie; Ia])));
Tl = readtable(fullfile(fileparts(which('run_tests')), '..', 'data', 'public', p.cycle.lap_file));
expected_s = sum(repmat(Tl.time_s, 2, 1));
results = record(results, 'Endurance duration matches lap times', abs(te(end)+p.cycle.dt_s - expected_s) < 1, sprintf('%.0f s', te(end)));
[Iw, ~] = rms_window(te, Ie, 60);
results = record(results, '60 s window RMS >= whole-run RMS', Iw >= sqrt(mean(Ie.^2)), sprintf('%.1f A', Iw));

% --- TODO: implement as phases are completed ---------------------------
todo = {'Energy balance below 0.5 % (Phase 3)', ...
        'Adiabatic limit within 1 % (Phase 3)', ...
        'Radial node convergence (Phase 3)', ...
        'ode15s tolerance convergence (Phase 3)', ...
        'Zero current gives ambient (Phase 3)', ...
        'Infinite flow gives inlet air temperature (Phase 4)', ...
        'Public-data comparison with stated error (Phase 5)'};
for k = 1:numel(todo), results = record(results, todo{k}, NaN, 'not implemented'); end

% --- Report -----------------------------------------------------------
nfail = 0; npass = 0; nskip = 0;
for k = 1:size(results,1)
    ok = results{k,2};
    if isnan(ok), tag = 'TODO'; nskip = nskip+1;
    elseif ok,    tag = 'PASS'; npass = npass+1;
    else,         tag = 'FAIL'; nfail = nfail+1; end
    fprintf('[%s] %s  %s\n', tag, results{k,1}, results{k,3});
end
fprintf('%d passed, %d failed, %d not implemented.\n', npass, nfail, nskip);
assert(nfail == 0, 'Verification failed: %d check(s).', nfail);
end

function results = record(results, name, ok, msg)
if nargin < 4, msg = ''; end
results(end+1,:) = {name, ok, msg};
end
