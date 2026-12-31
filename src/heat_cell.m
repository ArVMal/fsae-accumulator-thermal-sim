function Q = heat_cell(p, I_pack_A, T_C, soc)
%HEAT_CELL Joule heat per cell (W) for a pack-level current I_pack_A (A).
%   Current splits evenly over the parallel group: I_cell = I_pack / n_parallel.
%   Uses I^2 (so regen current heats too). soc is optional.
%   Heat = I_cell^2 * R(T, SOC) * p.dcir.pulse_factor (conservative, see docs/conservative_choices.md).
I_cell = I_pack_A ./ p.pack.n_parallel;
if nargin >= 4
    R = dcir_at_temperature(p, T_C, soc);
else
    R = dcir_at_temperature(p, T_C);
end
pf = 1;
if isfield(p.dcir, 'pulse_factor'), pf = p.dcir.pulse_factor; end
Q = I_cell.^2 .* R .* pf;      % R is the 1 s value; pf covers the longer real pulse
end
