function study_model_checks(p)
%STUDY_MODEL_CHECKS Phase 2/3 sanity plots: Biot number, internal gradient, heat vs current,
%   and the time to reach the limit if no heat is removed.
blue = [0.145 0.490 0.878];  orange = [0.957 0.447 0.188];  grey = [0.4 0.4 0.4];
fig = figure('Name', 'Model checks', 'Position', [100 100 1150 800]);
tiledlayout(2, 2, 'TileSpacing', 'compact');

nexttile; hold on;
h = 10:2:150;
patch([56 74 74 56], [0 0 1 1], blue, 'FaceAlpha', 0.12, 'EdgeColor', 'none');
plot(h, arrayfun(@(x) biot_number(p, x), h), 'Color', blue, 'LineWidth', 1.5);
yline(0.1, '--', 'single node valid below 0.1', 'Color', grey);
xlabel('Heat transfer coefficient h (W/m^2K)'); ylabel('Biot number'); ylim([0 1]);
title('Biot number: radial nodes are needed (shaded = team h range)');

nexttile; hold on;
Q = 0:0.05:8;
plot(Q, arrayfun(@(q) radial_dT_steady(p, q), Q), 'Color', blue, 'LineWidth', 1.5);
yline(p.req.dT_internal_max_C, '--', 'limit', 'Color', grey);
Qm = [heat_cell(p, 40, 25), heat_cell(p, 60, 25)];
plot(Qm, arrayfun(@(q) radial_dT_steady(p, q), Qm), 'o', 'Color', orange, 'MarkerFaceColor', orange);
xlabel('Heat per cell (W)'); ylabel('Core minus surface (C)'); ylim([0 10]); title('Internal gradient at steady state; dots = 40 A and 60 A');

nexttile; hold on;
I = 0:2:100;
plot(I, heat_cell(p, I, 25), 'Color', blue, 'LineWidth', 1.5);
[~, Qb] = heat_busbar(p, I);
plot(I, Qb, 'Color', orange, 'LineWidth', 1.5);
xlabel('Pack current (A)'); ylabel('Heat per cell (W)');
legend({'cell I^2R x pulse factor', 'busbar share'}, 'Location', 'northwest'); title('Heat grows with current squared');

nexttile; hold on;
C = cell_heat_capacity(p);  tm = 0:0.1:20;
cases = {[40 p.req.Tamb_endurance_C p.req.Tcore_max_endurance_C], [60 p.req.Tamb_autocross_C p.req.Tcore_max_autocross_C]};
cols = {blue, orange};  names = {'40 A, endurance', '60 A, autocross'};
for k = 1:2
    Ik = cases{k}(1);  T0 = cases{k}(2);  Tlim = cases{k}(3);
    [~, Qbk] = heat_busbar(p, Ik);
    rate = (heat_cell(p, Ik, 25) + Qbk) / C * 60;               % K per minute
    plot(tm, T0 + rate*tm, 'Color', cols{k}, 'LineWidth', 1.5);
    yline(Tlim, ':', 'Color', cols{k});
    plot((Tlim - T0)/rate, Tlim, 'o', 'Color', cols{k}, 'MarkerFaceColor', cols{k});
    text((Tlim - T0)/rate + 0.3, Tlim - 1.5, sprintf('%s: limit in %.1f min', names{k}, (Tlim - T0)/rate), 'Color', cols{k});
end
xlabel('Time (min)'); ylabel('Cell temperature (C)'); ylim([30 60]);
title('No cooling: time until the limit (adiabatic)');
save_fig(fig, 'model_checks', p);
end
