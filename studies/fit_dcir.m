function out = fit_dcir(p, file)
%FIT_DCIR Turn a pulse-test summary into model parameters, a spread, and a DCIR map.
%   out = fit_dcir(p)           uses data/team/Master_DCIR_Summary.csv
%   out = fit_dcir(p, file)
%
%   What the data can and cannot give you:
%     * Cell-to-cell spread: yes, from the cells measured (robust and lognormal).
%     * Pulse-to-pulse repeatability: yes, from dcir_1..3.
%     * Activation energy Ea: only if the file spans at least 3 temperatures 15 C
%       apart. Otherwise the assumed p.dcir.Ea_J_mol is kept and said so.
%     * SOC factors: not from one OCV. The assumed table is kept.
%   The DCIR map written to data/team/dcir_map_generated.csv is GENERATED: the measured
%   median at 25 C scaled by the Ea and SOC factors above. It is not measured data.
root = fileparts(fileparts(mfilename('fullpath')));
if nargin < 2, file = fullfile(root, 'data', 'team', 'Master_DCIR_Summary.csv'); end
M = load_dcir_measurements(file);

soc_meas = 0.5;                                   % conservative default: no SOC correction
if isfield(p.dcir, 'soc_at_measurement'), soc_meas = p.dcir.soc_at_measurement; end
Rg = p.dcir.R_gas_J_molK;  Tref = p.dcir.Tref_K;

% ---- Ea: fit only if the temperature range allows it ------------------------
Ea = p.dcir.Ea_J_mol;  Ea_source = 'assumed (temperature range too narrow to fit)';
temps = unique(round(M.temp_C));
if max(M.temp_C) - min(M.temp_C) >= 15 && numel(temps) >= 3
    med_T = arrayfun(@(t) median(M.R_mOhm(round(M.temp_C) == t)), temps);
    c = polyfit(1 ./ (temps + 273.15), log(med_T), 1);
    Ea = c(1) * Rg;  Ea_source = 'fitted from ln R vs 1/T';
end

% ---- Normalise every cell to 25 C and SOC 0.5 ------------------------------------
arr  = exp(Ea/Rg .* (1 ./ (M.temp_C + 273.15) - 1/Tref));
socf = interp1(p.dcir.soc_grid, p.dcir.soc_factor, soc_meas);
R25  = M.R_mOhm ./ arr ./ socf;

med = median(R25);   avgR = mean(R25);
sigma_robust = 1.4826 * median(abs(R25 - med)) / med;     % ignores the tail
sigma_logn   = std(log(R25));                              % includes the tail
repeat_frac  = mean(M.repeat_mOhm ./ M.R_mOhm);

% ---- Temperature trend inside the measured window (identifiability check) -------
x = M.temp_C;  y = M.R_mOhm;
b = polyfit(x, y, 1);   res = y - polyval(b, x);
se = sqrt(sum(res.^2) / (numel(x) - 2) / sum((x - mean(x)).^2));
slope = b(1);   slope_ci = slope + 2*[-1 1]*se;
slope_arrhenius = -Ea/(Rg*(mean(x)+273.15)^2) * median(y);   % expected mOhm per C

% ---- Generated map (wide CSV: first row = T, first column = SOC) --------------
Tg = [0 10 15 25 35 45 55];
Sg = p.dcir.soc_grid(:);
Fs = interp1(p.dcir.soc_grid, p.dcir.soc_factor, Sg);
Rmap = med * (Fs * exp(Ea/Rg .* (1 ./ (Tg + 273.15) - 1/Tref)));   % mOhm, SOC x T
writematrix([NaN Tg; Sg Rmap], fullfile(root, 'data', 'team', 'dcir_map_generated.csv'));

% ---- Report -------------------------------------------------------------------
fprintf('\nDCIR fit from %s\n', file);
fprintf('  cells after cleaning        : %d (temperature %.1f to %.1f C)\n', height(M), min(M.temp_C), max(M.temp_C));
fprintf('  reference R (25 C, SOC 0.5) : median %.3f mOhm, mean %.3f mOhm\n', med, avgR);
fprintf('  spread, robust / lognormal  : %.1f %% / %.1f %%\n', 100*sigma_robust, 100*sigma_logn);
fprintf('  pulse-to-pulse repeatability: %.1f %% of the cell value\n', 100*repeat_frac);
fprintf('  Ea                          : %.0f J/mol, %s\n', Ea, Ea_source);
fprintf('  R vs T in the window        : %+.2f mOhm/C (95%% CI %+.2f to %+.2f); Arrhenius predicts %+.2f\n', slope, slope_ci(1), slope_ci(2), slope_arrhenius);
fprintf('  SOC assumed at measurement  : %.2f (from OCV %.3f V on average)\n', soc_meas, mean(M.ocv_V));
fprintf('Paste into params_team.m:\n');
fprintf('  p.cell.DCIR_25C_ohm = %.4e;\n  p.dcir.spread_sigma = %.4f;\n  p.dcir.Ea_J_mol = %.0f;\n', med*1e-3, sigma_robust, Ea);

out = struct('cells', M, 'R25_mOhm', R25, 'median_mOhm', med, 'mean_mOhm', avgR, ...
    'sigma_robust', sigma_robust, 'sigma_lognormal', sigma_logn, 'repeat_frac', repeat_frac, ...
    'Ea_J_mol', Ea, 'Ea_source', Ea_source, 'slope', slope, 'slope_ci', slope_ci, ...
    'slope_arrhenius', slope_arrhenius, 'map_T_C', Tg, 'map_soc', Sg, 'map_mOhm', Rmap);

% ---- Figures (private: measured data) -----------------------------------------------
blue = [0.145 0.490 0.878];  orange = [0.957 0.447 0.188];  grey = [0.4 0.4 0.4];
f1 = figure('Name', 'DCIR measured', 'Position', [100 100 1100 800]);
tiledlayout(2, 2, 'TileSpacing', 'compact');
[Rs, order] = sort(M.R_mOhm);
tail = R25(order) > 1.5*med;
nexttile; hold on;
errorbar(find(~tail), Rs(~tail), M.repeat_mOhm(order(~tail)), '.', 'Color', blue, 'MarkerSize', 12);
errorbar(find(tail),  Rs(tail),  M.repeat_mOhm(order(tail)),  '.', 'Color', orange, 'MarkerSize', 12);
yline(median(M.R_mOhm), '--', 'Color', grey);
xlabel('Cell rank'); ylabel('DCIR (m\Omega)'); title(sprintf('%d cells: %d sit above 1.5 x median', height(M), nnz(tail)));
nexttile; histogram(R25, 20, 'FaceColor', blue, 'EdgeColor', 'w');
xline(med, '--', 'Color', grey); xlabel('DCIR at 25 C, SOC 0.5 (m\Omega)'); ylabel('Cells'); title('Cell-to-cell spread');
nexttile; scatter(M.R_mOhm, M.repeat_mOhm, 25, blue, 'filled');
xlabel('Cell DCIR (m\Omega)'); ylabel('Pulse-to-pulse std (m\Omega)'); title(sprintf('Repeatability %.1f %% of the value', 100*repeat_frac));
nexttile; hold on; scatter(M.temp_C, M.R_mOhm, 25, blue, 'filled');
xs = [min(x) max(x)]; plot(xs, polyval(b, xs), '-', 'Color', orange, 'LineWidth', 1.5);
xlabel('Measurement temperature (C)'); ylabel('DCIR (m\Omega)');
title(sprintf('%.1f C window: slope %+.2f (%+.2f to %+.2f) m\\Omega/C', max(x)-min(x), slope, slope_ci(1), slope_ci(2)));
save_fig(f1, 'dcir_measured', 'team');

f2 = figure('Name', 'DCIR map generated', 'Position', [100 100 700 450]);
imagesc(Tg, Sg, Rmap); set(gca, 'YDir', 'normal'); colorbar;
xlabel('Temperature (C)'); ylabel('SOC'); title('Generated DCIR map (m\Omega): measured median x assumed Ea and SOC factors');
save_fig(f2, 'dcir_map_generated', 'team');
end
