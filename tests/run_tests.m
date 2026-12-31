function run_tests(p)
%RUN_TESTS Verification checks from Phase 5. Fails loudly. Placeholders are
%   marked TODO and report "not implemented" so a pass is never faked.
if nargin < 1, p = load_params('public'); end
results = {};

% --- Implemented now ---------------------------------------------------
% Heat per cell: pack current split over the parallel group, I^2 R at the 25 C reference
Q40 = heat_cell(p, 40, 25);  Q60 = heat_cell(p, 60, 25);
pf = p.dcir.pulse_factor;
Q40_exp = (40/p.pack.n_parallel)^2 * p.cell.DCIR_25C_ohm * pf;
Q60_exp = (60/p.pack.n_parallel)^2 * p.cell.DCIR_25C_ohm * pf;
results = record(results, 'Heat at 40 A pack current equals I^2 R x pulse factor', abs(Q40-Q40_exp) < 1e-6*Q40_exp, sprintf('%.3f W', Q40));
results = record(results, 'Heat at 60 A pack current equals I^2 R x pulse factor', abs(Q60-Q60_exp) < 1e-6*Q60_exp, sprintf('%.3f W', Q60));
if strcmp(p.mode, 'public')
    results = record(results, 'Heat at 40 A matches team slides (about 1.17 W)', abs(Q40/pf-1.168) < 0.02, sprintf('%.3f W before the pulse factor', Q40/pf));
    results = record(results, 'Heat at 60 A matches team slides (about 2.63 W)', abs(Q60/pf-2.628) < 0.02, sprintf('%.3f W before the pulse factor', Q60/pf));
end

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

% Phase 2: busbar heat, SOC integration, adiabatic rate
[Qb40, Qb40c] = heat_busbar(p, 40);  [Qb60, ~] = heat_busbar(p, 60);
results = record(results, 'Busbar heat 0.40 W at 40 A', abs(Qb40-0.40) < 0.02, sprintf('%.3f W', Qb40));
results = record(results, 'Busbar heat 0.89 W at 60 A', abs(Qb60-0.89) < 0.02, sprintf('%.3f W', Qb60));
if strcmp(p.mode, 'public')
    results = record(results, 'Busbar share is 10 to 12 % of the 1 s cell heat at 40 A', Qb40c/(Q40/pf) > 0.10 && Qb40c/(Q40/pf) < 0.12, sprintf('%.1f %%', 100*Qb40c/(Q40/pf)));
end
ts = (0:1:1800)';  Is = 3*p.cell.capacity_Ah*ones(size(ts));   % 1C per cell for 1800 s
soc_s = soc_from_current(p, ts, Is, 1);
results = record(results, 'Coulomb counting: 1C for 30 min drops SOC by 0.5', abs(soc_s(end)-0.5) < 1e-6, sprintf('%.4f', soc_s(end)));
p1 = p; p1.dcir.pulse_factor = 1;
results = record(results, 'Pulse factor scales heat linearly', abs(heat_cell(p,40,25)/heat_cell(p1,40,25) - pf) < 1e-9, sprintf('x%.2f', pf));
results = record(results, 'Pulse factor is at least 1', pf >= 1);
results = record(results, 'DCIR higher at low SOC', dcir_at_temperature(p,25,0.1) > dcir_at_temperature(p,25,0.8));
rate_Kmin = Q40*p.pack.n_series*p.pack.n_parallel / (cell_heat_capacity(p)*p.pack.n_series*p.pack.n_parallel) * 60;
rate_exp  = Q40_exp * 60 / cell_heat_capacity(p);
results = record(results, 'Pack adiabatic rise rate equals Q/(m cp)', abs(rate_Kmin-rate_exp) < 1e-9, sprintf('%.3f K/min', rate_Kmin));
if strcmp(p.mode, 'public')
    results = record(results, 'Adiabatic rise about 1.13 K/min at 40 A (team slides)', abs(rate_Kmin/pf-1.13) < 0.03, sprintf('%.3f K/min before the pulse factor', rate_Kmin/pf));
end
[~, ~, soc_e] = cycle_heat(p, te, Ie, p.req.Tamb_endurance_C);
results = record(results, 'Endurance SOC end between 0.15 and 0.90', soc_e(end) > 0.15 && soc_e(end) < 0.90, sprintf('%.2f', soc_e(end)));

% DCIR model shape and (team mode) measured data
results = record(results, 'DCIR at the reference point equals DCIR_25C_ohm', abs(dcir_at_temperature(p,25,0.5)-p.cell.DCIR_25C_ohm) < 1e-9*p.cell.DCIR_25C_ohm);
dfile = fullfile(fileparts(which('run_tests')), '..', 'data', 'team', 'Master_DCIR_Summary.csv');
if strcmp(p.mode, 'team') && exist(dfile, 'file')
    Md = load_dcir_measurements(dfile);
    results = record(results, 'DCIR file: 64 unique cells after cleaning', height(Md) == 64, sprintf('%d', height(Md)));
    results = record(results, 'DCIR file: no value below 1 mOhm after unit fix', all(Md.R_mOhm > 1));
end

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
