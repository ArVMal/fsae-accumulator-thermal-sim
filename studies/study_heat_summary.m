function study_heat_summary(p)
%STUDY_HEAT_SUMMARY Phase 2: time-resolved heat vs the RMS shortcut.
%   The peak core temperature difference needs the Phase 3 thermal model; this
%   study compares the heat input that will drive it.
modes = {'endurance', 'autocross'};
T_C = [p.req.Tamb_endurance_C, p.req.Tamb_autocross_C];
blue = [0.145 0.490 0.878];  orange = [0.957 0.447 0.188];  grey = [0.4 0.4 0.4];
fig = figure('Name', 'Heat per cell', 'Position', [100 100 1150 700]);
tiledlayout(2, 2, 'TileSpacing', 'compact');
fprintf('%-10s %9s %9s %9s %9s %9s %8s\n', 'cycle', 'RMS-heat', 'mean-heat', 'worst60s', 'peak', 'E_cell_kJ', 'SOC_end');
for k = 1:2
    [t, I] = load_drive_cycle(p, modes{k});
    [Qc, Qb, soc] = cycle_heat(p, t, I, T_C(k));
    Q = Qc + Qb;
    Irms = sqrt(mean(I.^2));
    Q_rms = heat_cell(p, Irms, T_C(k), 0.5) + heat_busbar(p, Irms)/p.bus.cells_per_busbar;
    w = round(60/p.cycle.dt_s);
    c = cumsum([0; Q]);  worst60 = max((c(w+1:end) - c(1:end-w))/w);
    fprintf('%-10s %8.2fW %8.2fW %8.2fW %8.2fW %9.1f %8.2f\n', modes{k}, Q_rms, mean(Q), worst60, max(Q), trapz(t,Q)/1e3, soc(end));
    nexttile(k); hold on; plot(t, Q, 'Color', blue, 'LineWidth', 0.5);
    yline(Q_rms, '--', sprintf('RMS shortcut %.2f W', Q_rms), 'Color', grey);
    ylabel('Heat per cell (W)'); title(sprintf('%s: heat per cell at %d C ambient', modes{k}, T_C(k)));
    nexttile(k + 2); plot(t, soc, 'Color', orange, 'LineWidth', 1.5);
    ylim([0 1.05]); ylabel('State of charge'); xlabel('Time (s)'); title(sprintf('%s: state of charge', modes{k}));
end
save_fig(fig, 'heat_summary', p);
end
