%RUN_ALL Regenerate every result and figure from raw inputs.
%   Usage:  run_all            (public values)
%           run_all('team')    (private values, requires params_team.m)
function run_all(mode)
if nargin < 1, mode = 'public'; end
root = fileparts(mfilename('fullpath'));
addpath(root, fullfile(root,'src'), fullfile(root,'tests'), fullfile(root,'studies'));
p = load_params(mode);
fprintf('Running with "%s" parameters.\n', p.mode);

% 1. Verification (must pass before any study)
run_tests(p);

% 2. Figures and fits (saved to figures/, or figures/team/ in team mode)
oldvis = get(0, 'DefaultFigureVisible');  set(0, 'DefaultFigureVisible', 'off');
cleanup = onCleanup(@() set(0, 'DefaultFigureVisible', oldvis));
study_plot_cycle(p);
study_model_checks(p);
study_dcir_model(p);
study_heat_summary(p);
if strcmp(p.mode, 'team') && exist(fullfile(root, 'data', 'team', 'Master_DCIR_Summary.csv'), 'file')
    fit_dcir(p);
end

% 3. Studies: uncomment as each phase is completed
% study_sensitivity(p);   % Phase 7, step 1
% study_pareto(p);        % Phase 7, step 2
% study_montecarlo(p);    % Phase 7, step 3
% study_sensors(p);       % Phase 7, steps 4-5
end
