# Conservative choices

"Conservative" here means the direction that makes cells hotter or cooling harder. Each value is an
assumption, tagged `[assumed, CONSERVATIVE]` in `params_public.m`. Replace it with a measured value when
you have one, and sweep it in the Phase 7 studies so results say how much they depend on it.

## Applied in the code now

| Parameter | Value | Range considered | Why this end | Where it is used |
| --- | --- | --- | --- | --- |
| `dcir.pulse_factor` | 1.5 | 1.0 to 1.5 | Resistance rises during a multi-second pulse; the 1 s value understates heat | `heat_cell` (so every heat, SOC-heat, gradient and no-cooling result) |
| `dcir.Ea_J_mol` | 10 kJ/mol | 10 to 30 | A low activation energy keeps resistance high when the cell is hot | `dcir_at_temperature`; the generated DCIR map; the temperature normalisation in `fit_dcir` |
| `dcir.soc_at_measurement` | 0.5 | 0.2 to 0.5 | Assuming 0.5 applies no low-SOC correction, so the reference resistance is highest | `fit_dcir` (reference resistance and the generated map) |

## Set now, used in later phases

| Parameter | Value | Range considered | Why this end | Used in |
| --- | --- | --- | --- | --- |
| `cell.k_axial_WmK` | 5 | 5 to 30 | Poor axial conduction spreads heat least | Phase 3 end-cap and axial model |
| `dcir.spread_sigma` | 0.10 | 0.026 (measured, tail excluded) to 0.18 (tail included) | A wider spread makes a hotter hottest cell | Phase 7 Monte Carlo (public build) |

## Planned, not coded yet

| Item | Conservative treatment | Used in |
| --- | --- | --- |
| Heat transfer coefficient `h` | Design with `h` reduced by 18 % (the CFD versus bench gap) | Phase 4 airflow and Phase 7 studies |
| Fan curve | Use the datasheet curve derated for inlet losses; the current points are placeholders | Phase 4 |
| DCIR spread in team mode | Bootstrap the measured cells including the high-DCIR tail | Phase 7 Monte Carlo |

## Left as given (not changed)

| Item | Value | Note |
| --- | --- | --- |
| Ambient temperatures | 33 C endurance, 37 C autocross | Already the hot-day requirement |
| Autocross regen | none | Already the harder case |
| Cell cp and radial k | 900 J/kgK, 0.8 W/mK | Team slides; a lower cp would heat faster, so sweep it |
| Busbar resistance | 0.25 mOhm | Derived from team slides; contact resistance at welds is not included, so sweep plus 30 % |
| Equal current sharing in a parallel group | assumed equal | In a real group the lower-resistance cells carry more current and make more heat; add in Monte Carlo |
| Starting SOC | 1.0 | Typical for a run; a lower start raises resistance |
| Drive-cycle current shape | invented, peaky | Real shapes may be smoother; replace with a log |
