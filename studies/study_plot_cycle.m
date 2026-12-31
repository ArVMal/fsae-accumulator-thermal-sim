function study_plot_cycle(p)
%STUDY_PLOT_CYCLE Phase 1: plot the drive cycles with their RMS and hardest 60 s window.
blue = [0.145 0.490 0.878];  orange = [0.957 0.447 0.188];  grey = [0.4 0.4 0.4];
[te, Ie] = load_drive_cycle(p, 'endurance');
[ta, Ia] = load_drive_cycle(p, 'autocross');
Lap = readtable(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'data', 'public', p.cycle.lap_file));

fig = figure('Name', 'Drive cycle', 'Position', [100 100 1150 800]);
tiledlayout(2, 2, 'TileSpacing', 'compact');

nexttile; hold on;
[Iw, t0] = rms_window(te, Ie, 60);
patch([t0 t0+60 t0+60 t0], [-40 -40 80 80], orange, 'FaceAlpha', 0.15, 'EdgeColor', 'none');
plot(te, Ie, 'Color', blue, 'LineWidth', 0.5);
yline(sqrt(mean(Ie.^2)), '--', sprintf('RMS %.0f A', sqrt(mean(Ie.^2))), 'Color', grey);
yline(mean(Ie), ':', sprintf('mean %.0f A', mean(Ie)), 'Color', grey);
xlabel('Time (s)'); ylabel('Pack current (A)'); ylim([-40 80]);
title(sprintf('Endurance: hardest 60 s window is %.0f A RMS (shaded)', Iw));

nexttile; hold on;
plot(ta, Ia, 'Color', blue, 'LineWidth', 1);
yline(sqrt(mean(Ia.^2)), '--', sprintf('RMS %.0f A', sqrt(mean(Ia.^2))), 'Color', grey);
xlabel('Time (s)'); ylabel('Pack current (A)'); title('Autocross lap, no regen');

nexttile; bar(Lap.lap, Lap.time_s, 'FaceColor', blue, 'EdgeColor', 'w'); hold on;
yline(mean(Lap.time_s), '--', sprintf('mean %.1f s', mean(Lap.time_s)), 'Color', grey);
ylim([60 90]); xlabel('Lap'); ylabel('Lap time (s)'); title('Recorded lap times (2025 results)');

nexttile;
edges = [0 cumsum(p.cycle.tpl_frac)];
stairs(edges, [p.cycle.tpl_lvl p.cycle.tpl_lvl(end)], 'Color', orange, 'LineWidth', 1.5);
xlabel('Fraction of lap'); ylabel('Relative current (1 = full power)');
title('Lap template: invented shape, scaled to the RMS target'); ylim([-0.6 1.2]);
save_fig(fig, 'cycle_overview', p);
end
