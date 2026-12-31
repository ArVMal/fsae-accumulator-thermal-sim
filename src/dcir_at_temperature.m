function R = dcir_at_temperature(p, T_C, soc)
%DCIR_AT_TEMPERATURE Cell DC resistance (ohm) at temperature T_C (deg C) and SOC (0..1).
%   If p.dcir.map exists (team data, built by fit_dcir) it is read with interp2.
%   Otherwise: Arrhenius scaling from the 25 C value times a separable SOC factor.
%   Without soc, the SOC is taken as the reference (0.5, factor 1).
if isfield(p.dcir, 'map')
    if nargin < 3, soc = 0.5; end
    Tg = p.dcir.map.T_C;  Sg = p.dcir.map.soc;
    Tq = min(max(T_C, min(Tg)), max(Tg)) + 0*soc;      % implicit expansion to a common size
    Sq = min(max(soc, min(Sg)), max(Sg)) + 0*T_C;
    R = interp2(Tg, Sg, p.dcir.map.R_ohm, Tq, Sq, 'linear');
    return
end
T_K = T_C + 273.15;
R = p.cell.DCIR_25C_ohm .* exp((p.dcir.Ea_J_mol/p.dcir.R_gas_J_molK) ...
        .* (1./T_K - 1/p.dcir.Tref_K));
if nargin >= 3
    soc = min(max(soc, 0), 1);
    R = R .* interp1(p.dcir.soc_grid, p.dcir.soc_factor, soc, 'linear');
end
end
