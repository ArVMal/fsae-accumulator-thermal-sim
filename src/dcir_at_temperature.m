function R = dcir_at_temperature(p, T_C)
%DCIR_AT_TEMPERATURE Cell DC resistance (ohm) at temperature T_C (deg C).
%   Arrhenius-type scaling from the 25 C value. SOC dependence: add in Phase 1.
T_K = T_C + 273.15;
R = p.cell.DCIR_25C_ohm .* exp((p.dcir.Ea_J_mol/p.dcir.R_gas_J_molK) ...
        .* (1./T_K - 1/p.dcir.Tref_K));
end
