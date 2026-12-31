function [Q_cell, Q_bus_cell, soc] = cycle_heat(p, t, I_pack_A, T_C, soc0)
%CYCLE_HEAT Time-resolved heat per cell (W) over a cycle.
%   Q_cell     cell Joule heat with DCIR(T, SOC)
%   Q_bus_cell busbar heat share per cell
%   soc        state of charge by coulomb counting
%   T_C may be a scalar (fixed temperature) or a vector the same size as t.
if nargin < 5, soc0 = p.soc0; end
soc        = soc_from_current(p, t, I_pack_A, soc0);
Q_cell     = heat_cell(p, I_pack_A(:), T_C(:), soc);
[~, Q_bus_cell] = heat_busbar(p, I_pack_A(:));
end
