function [Q_busbar, Q_per_cell] = heat_busbar(p, I_pack_A)
%HEAT_BUSBAR Joule heat (W) in one busbar, and its share per connected cell.
%   Cells in series, so the busbar carries the full pack current. Its heat is
%   split over p.bus.cells_per_busbar cells (the 3P group it joins).
Q_busbar   = I_pack_A.^2 .* p.bus.R_ohm;
Q_per_cell = Q_busbar ./ p.bus.cells_per_busbar;
end
