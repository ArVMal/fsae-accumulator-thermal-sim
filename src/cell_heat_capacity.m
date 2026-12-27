function C = cell_heat_capacity(p)
%CELL_HEAT_CAPACITY Lumped heat capacity of one cell, J/K.
C = p.cell.mass_kg * p.cell.cp_JkgK;
end
