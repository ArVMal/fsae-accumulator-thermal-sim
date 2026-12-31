function soc = soc_from_current(p, t, I_pack_A, soc0)
%SOC_FROM_CURRENT Coulomb counting. Positive pack current discharges.
if nargin < 4, soc0 = p.soc0; end
I_cell = I_pack_A(:) ./ p.pack.n_parallel;
soc = soc0 - cumtrapz(t(:), I_cell) / (p.cell.capacity_Ah*3600);
end
