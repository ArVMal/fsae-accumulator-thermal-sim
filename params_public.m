function p = params_public()
%PARAMS_PUBLIC Generic 21700 accumulator parameters (public, committed).
%   Every value is SI, with the unit in the field name. Each field is tagged:
%   [datasheet]  taken from a public cell datasheet -> VERIFY against your copy
%   [assumed]    engineering assumption -> swept or sampled in studies
%   [rule]       competition rule or design requirement
%   Replace with params_team.m (git-ignored) for team-specific values.

% ---- Cell (generic 21700, 4.5 Ah class) -----------------------------------
p.cell.capacity_Ah      = 4.5;      % [datasheet] verify
p.cell.mass_kg          = 0.069;    % [datasheet] verify
p.cell.diameter_m       = 21.45e-3; % [datasheet] verify
p.cell.height_m         = 70.75e-3; % [datasheet] verify
p.cell.Vnom_V           = 3.6;      % [datasheet] verify
p.cell.Imax_A           = 60;       % [datasheet] max continuous discharge, verify
p.cell.DCIR_25C_ohm     = 6.57e-3;  % [datasheet] 1 s pulse at 25 C, verify

% ---- Cell thermal ---------------------------------------------------------
p.cell.cp_JkgK          = 900;      % [assumed]
p.cell.k_radial_WmK     = 0.8;      % [assumed]
p.cell.k_axial_WmK      = 5;        % [assumed, CONSERVATIVE] unknown; range 5..30, low end spreads heat worst

% ---- DCIR vs temperature (Arrhenius-type scale factor) --------------------
p.dcir.Ea_J_mol         = 10e3;     % [assumed, CONSERVATIVE] range 10..30 kJ/mol; low end keeps R high when hot
p.dcir.Tref_K           = 298.15;   % reference temperature (25 C)
p.dcir.R_gas_J_molK     = 8.314;
p.dcir.soc_at_measurement = 0.5;   % [assumed, CONSERVATIVE] SOC of the pulse tests; 0.5 applies no SOC correction (highest reference R). Replace with your OCV-SOC curve
p.dcir.spread_sigma     = 0.10;     % [assumed, CONSERVATIVE] cell-to-cell sigma, fraction of mean (2x a typical screened lot)
% Pulse-length factor: heat uses R_1s x pulse_factor, because resistance keeps rising during a
% multi-second pulse (polarisation). Not measured: range 1.0 to 1.5, sweep it in Phase 7.
p.dcir.pulse_factor     = 1.5;      % [assumed, CONSERVATIVE] top of the 1.0..1.5 range
% SOC dependence, multiplies the 25 C value (1.0 at SOC 0.5). Replace with pulse-test data.
p.dcir.soc_grid         = [0 0.1 0.2 0.5 0.8 1.0];     % [assumed]
p.dcir.soc_factor       = [1.35 1.12 1.05 1.0 0.98 0.97]; % [assumed]

% ---- Pack layout ----------------------------------------------------------
p.pack.n_series         = 140;      % [assumed] 140s3p
p.pack.n_parallel       = 3;
p.pack.n_modules        = 5;
p.soc0                  = 1.0;      % start of run
p.pack.cells_per_module = p.pack.n_series*p.pack.n_parallel/p.pack.n_modules;

% ---- Busbar ---------------------------------------------------------------
p.bus.thickness_m       = 0.2e-3;   % [assumed]
p.bus.resistivity_ohm_m = 1.7e-8;   % [assumed] copper-class; replace with alloy value
p.bus.R_ohm             = 0.25e-3;  % [team slides] busbar resistance implied by 0.40 W at 40 A and 0.89 W at 60 A
p.bus.cells_per_busbar  = 3;        % [assumed] one busbar joins one 3P group; its heat is split over those cells
p.bus.R_uncertainty     = 0.30;     % [assumed] +-30 % on R_ohm in sensitivity and Monte Carlo
% Geometry cross-check: R = rho*L/(w*t) -> L/w = R*t/rho, about 2.9 for copper at 0.2 mm

% ---- Air side -------------------------------------------------------------
p.air.rho_kgm3          = 1.12;     % air near 40 C
p.air.cp_JkgK           = 1007;
p.air.mu_Pas            = 1.9e-5;
p.air.k_WmK             = 0.027;
p.air.Pr                = 0.71;
p.air.Tamb_C            = 37;       % [rule/assumed] hot-day ambient
p.geom.spacing_m        = 2.0e-3;   % [assumed] design variable, swept 1.5..3 mm
p.geom.h_uncertainty    = 0.18;     % [assumed] +-18 % on h and airflow

% ---- Fan (replace with datasheet PQ points) -------------------------------
p.fan.Q_m3s             = [0 0.005 0.010 0.015 0.019];   % [assumed] placeholder
p.fan.dP_Pa             = [420 380 310 190 0];           % [assumed] placeholder
p.fan.power_max_W       = 7.2;      % [rule/assumed] budget per module
p.fan.current_max_A     = 15;

% ---- Synthetic drive cycle (shape is invented; timing is from a real run) ----
p.cycle.dt_s                 = 0.1;      % sample time
p.cycle.lap_file             = 'waterloo_2025_endurance_laps.csv';
p.cycle.n_laps_endurance     = 22;       % full endurance; 11 recorded laps are repeated
p.cycle.autocross_lap_s      = 75.240;   % best autocross time, 2025 results
p.cycle.smooth_s             = 0.5;      % moving-average smoothing of the template
% Lap template: fraction of lap time and relative pack current (1 = full power,
% negative = regen). Purely illustrative: replace with a measured log when available.
p.cycle.tpl_frac = [0.07 0.09 0.05 0.08 0.10 0.04 0.07 0.12 0.06 0.08 0.12 0.12];
p.cycle.tpl_lvl  = [1.00 0.00 -0.40 1.00 0.00 -0.30 1.00 0.00 -0.30 1.00 0.00 0.00];
p.cycle.peak_limit_A         = 180;      % pack peak current sanity limit (3 x 60 A cell max)

% ---- Requirements ---------------------------------------------------------
p.req.Tcore_max_autocross_C = 55;   % at 60 A RMS pack current
p.req.Tcore_max_endurance_C = 43;   % at 40 A RMS pack current
p.req.Tamb_autocross_C      = 37;
p.req.Tamb_endurance_C      = 33;
p.req.dT_internal_max_C     = 5;
p.req.dT_cell_to_cell_max_C = 5;
p.req.Tcell_rule_max_C      = 60;   % [rule] FSAE limit unless datasheet is lower
p.req.monitor_fraction      = 0.20; % [rule] fraction of cells with sensors
p.req.I_rms_autocross_A     = 60;
p.req.I_rms_endurance_A     = 40;
end
