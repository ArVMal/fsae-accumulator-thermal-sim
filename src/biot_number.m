function Bi = biot_number(p, h_Wm2K)
%BIOT_NUMBER Biot number for one cylinder, Lc = r/2. Bi > 0.1 means a single
%   lumped node is not valid and radial nodes are needed.
r = p.cell.diameter_m/2;
Bi = h_Wm2K * (r/2) / p.cell.k_radial_WmK;
end
