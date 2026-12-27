function Q = heat_cell(p, I_pack_A, T_C)
%HEAT_CELL Joule heat per cell (W) for a pack-level current I_pack_A (A).
%   Current splits evenly over the parallel group: I_cell = I_pack / n_parallel.
%   Uses I^2 (so regen current heats too). SOC dependence: add in Phase 2.
I_cell = I_pack_A ./ p.pack.n_parallel;
Q = I_cell.^2 .* dcir_at_temperature(p, T_C);
end
