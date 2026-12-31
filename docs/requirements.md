# Requirements and inputs

Conservative choices are listed in `docs/conservative_choices.md`.

Public values are generic and safe to commit. Team mode (`run_all('team')`) swaps in the measured values from `params_team.m`, which is git-ignored.

## Requirements

| ID | Requirement | Value | Source |
| --- | --- | --- | --- |
| R1 | Peak cell core temperature, autocross (60 A RMS pack current, 37 C ambient, no regen) | below 55 C | design target |
| R2 | Peak cell core temperature, endurance (40 A RMS pack current, 33 C ambient) | below 43 C | design target |
| R3 | Core-to-surface gradient inside a cell | within 5 C | design target |
| R4 | Cell-to-cell gradient in a module | within 5 C | design target (to be confirmed) |
| R5 | Absolute cell temperature limit | below 60 C or the datasheet maximum, whichever is lower | competition rules |
| R6 | Monitored cells | at least 20 % of cells | competition rules (check the current rulebook) |
| R7 | Fan electrical power per module | at most 7.2 W, 15 A peak | design budget |

## Inputs

Status key: **measured** = from a test or published results; **datasheet** = verify against your copy; **team slides** = taken from the team's design slides; **assumed** = engineering assumption, swept in studies; **invented** = illustrative, replace when real data exists; **generated** = computed from measured values plus assumptions, not measured.

| Input | Public value | Team-mode value | Status | Where |
| --- | --- | --- | --- | --- |
| Lap times | 11 laps, 74.5 to 85.5 s | same | measured (2025 results) | `data/public/waterloo_2025_endurance_laps.csv` |
| Autocross lap | 75.240 s | same | measured (2025 results) | `params_public.m` |
| Current shape within a lap | 12-step template | same | invented, scaled to the RMS target | `params_public.m` |
| RMS targets | 40 A endurance, 60 A autocross | same | team slides | `params_public.m` |
| Cell capacity, mass, size, max current | 4.5 Ah, 69 g, 21.45 x 70.75 mm, 60 A | same | datasheet, verify | `params_public.m` |
| DCIR at 25 C, SOC 0.5 | 6.57 mOhm | 8.42 mOhm (median of 64 cells, no SOC correction) | datasheet / measured | `params_team.m` |
| Pulse-length factor on heat | 1.5 | 1.5 | assumed, conservative (range 1.0 to 1.5) | `params_public.m` |
| Cell-to-cell DCIR spread | 10 % sigma | 2.5 % robust, 18 % with tail | assumed, conservative / measured | `params_team.m` |
| Pulse-to-pulse repeatability | not used | 1.0 % | measured | `fit_dcir.m` |
| DCIR vs temperature (Ea) | 10 kJ/mol | 10 kJ/mol | assumed, conservative; the data span only 1.7 C so cannot fit it | `params_public.m` |
| DCIR vs SOC | factor table, 1.0 at SOC 0.5 | same | assumed | `params_public.m` |
| SOC at the pulse tests | 0.5 | 0.5 | assumed, conservative (OCV near 3.50 V suggests about 0.2) | `params_public.m` |
| DCIR map (T x SOC) | not used | 7 x 6 grid | generated | `data/team/dcir_map_generated.csv` |
| Cell cp, radial k | 900 J/kgK, 0.8 W/mK | same | team slides | `params_public.m` |
| Axial k | 5 W/mK | same | assumed, conservative; sweep 5 to 30 | `params_public.m` |
| Busbar resistance | 0.25 mOhm | same | derived from team slides (0.40 W at 40 A, 0.89 W at 60 A) | `params_public.m` |
| Cells per busbar | 3 | same | assumed (one 3P group) | `params_public.m` |
| Airflow uncertainty | plus or minus 18 % | same | team slides (CFD vs bench) | `params_public.m` |
| Fan curve | placeholder points | same | invented; replace with datasheet in Phase 4 | `params_public.m` |

## Checks the data allow

- The pulse tests show a real cell-to-cell spread (2.5 % robust) about 2.5 times larger than the pulse-to-pulse repeatability (1.0 %), so the spread is not just measurement noise.
- A handful of cells sit far above the median (5 of 64 above 1.5 times the median). The spread used in Monte Carlo should describe the cells that go into the pack, not every cell tested.
- The measurement temperatures cover 23.8 to 25.5 C. That range cannot identify an activation energy; pulses at about 10 C and 40 C would.
