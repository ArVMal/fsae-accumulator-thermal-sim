# Requirements

Generic values for the public repository. Replace in `params_team.m` for the real design.

| ID | Requirement | Value | Source |
| --- | --- | --- | --- |
| R1 | Peak cell core temperature, autocross (60 A RMS pack current, 37 C ambient, no regen) | below 55 C | design target (assumed) |
| R2 | Peak cell core temperature, endurance (40 A RMS pack current, 33 C ambient) | below 43 C | design target (assumed) |
| R3 | Core-to-surface gradient inside a cell | within 5 C | design target (assumed) |
| R4 | Cell-to-cell gradient in a module | within 5 C | design target (to be confirmed) |
| R5 | Absolute cell temperature limit | below 60 C or the datasheet maximum, whichever is lower | competition rules |
| R6 | Monitored cells | at least 20 % of cells | competition rules (check current rulebook) |
| R7 | Fan electrical power per module | at most 7.2 W, 15 A peak | design budget (assumed) |

Add a row for any requirement before modelling against it.

## Inputs and their status

| Input | Status | Source |
| --- | --- | --- |
| Cell mass, size, capacity | datasheet, to verify | cell datasheet |
| DCIR at 25 C | datasheet, to verify | cell datasheet |
| DCIR vs temperature | assumed (Arrhenius) | replace with pulse-test fit |
| Axial conductivity | assumed | sweep 5 to 30 W/mK |
| Fan PQ curve | placeholder | replace with fan datasheet |
| Drive cycle | not yet loaded | published FSAE energy-meter data, or synthetic |
