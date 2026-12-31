function study_dcir_model(p)
%STUDY_DCIR_MODEL Plot the DCIR model the heat calculation uses.
blue = [0.145 0.490 0.878];  orange = [0.957 0.447 0.188];  teal = [0.0 0.722 0.580];
fig = figure('Name', 'DCIR model', 'Position', [100 100 1100 450]);
tiledlayout(1, 2, 'TileSpacing', 'compact');
nexttile; hold on;
T = 0:1:55;  Eas = [10e3 20e3 30e3];  cols = {blue, orange, teal};
for k = 1:3
    R = p.cell.DCIR_25C_ohm * exp(Eas(k)/p.dcir.R_gas_J_molK .* (1 ./ (T + 273.15) - 1/p.dcir.Tref_K));
    plot(T, 1e3*R, 'Color', cols{k}, 'LineWidth', 1.5);
end
xline(25, ':');
xlabel('Temperature (C)'); ylabel('DCIR (m\Omega)'); legend({'Ea 10 kJ/mol', 'Ea 20 kJ/mol', 'Ea 30 kJ/mol'}, 'Location', 'northeast');
title('Assumed activation energy sets the temperature slope');
nexttile; hold on;
S = 0:0.01:1;  Ts = [10 25 40];
for k = 1:3
    plot(S, 1e3*dcir_at_temperature(p, Ts(k), S), 'Color', cols{k}, 'LineWidth', 1.5);
end
xlabel('State of charge'); ylabel('DCIR (m\Omega)'); legend({'10 C', '25 C', '40 C'}, 'Location', 'northeast');
title('DCIR rises at low SOC (assumed factors)');
save_fig(fig, 'dcir_model', p);
end
