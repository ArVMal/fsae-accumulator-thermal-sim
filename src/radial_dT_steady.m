function dT = radial_dT_steady(p, Q_W)
%RADIAL_DT_STEADY Center-to-surface temperature difference (C) of a solid
%   cylinder with uniform volumetric heating Q_W (W) and constant k:
%   dT = q''' r^2 / (4 k).
r = p.cell.diameter_m/2;
V = pi*r^2*p.cell.height_m;
q = Q_W / V;
dT = q * r^2 / (4*p.cell.k_radial_WmK);
end
