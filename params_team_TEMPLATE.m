function p = params_team()
%PARAMS_TEAM Team-private values. Copy this file to params_team.m (git-ignored),
%   then edit the numbers. Fields must match params_public.m exactly.
p = params_public();      % start from the public values
% Override only what differs, for example:
% p.cell.DCIR_25C_ohm = <measured>;
% p.dcir.spread_sigma = <measured from your pulse tests>;
% p.fan.Q_m3s = [...]; p.fan.dP_Pa = [...];
end
