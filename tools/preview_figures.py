"""Preview figures for the repo, made WITHOUT MATLAB.

This is an independent Python implementation of the same equations as src/*.m. It reads its
numbers from params_public.m, so there is one source of truth. Running run_all in MATLAB makes
the same figures (and overwrites these). Comparing the two is a free cross-check.

    python tools/preview_figures.py            public figures -> figures/
    (if data/team/Master_DCIR_Summary.csv exists) measured-data figures -> figures/team/

Needs: numpy, pandas, matplotlib.
"""
import os, re, sys
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BLUE, ORANGE, AQUA = "#257de0", "#f47230", "#00b894"
INK, QUIET, GRID = "#191919", "#666666", "#e6e6e6"

plt.rcParams.update({
    "font.size": 10, "axes.edgecolor": QUIET, "axes.labelcolor": INK, "text.color": INK,
    "xtick.color": QUIET, "ytick.color": QUIET, "axes.titlesize": 11, "axes.titleweight": "bold",
    "axes.titlelocation": "left", "axes.spines.top": False, "axes.spines.right": False,
    "axes.grid": True, "grid.color": GRID, "grid.linewidth": 0.8, "axes.axisbelow": True,
    "figure.facecolor": "white", "axes.facecolor": "white", "savefig.facecolor": "white",
})


# ---------------------------------------------------------------- parameters
def parse_params(path):
    p = {}
    for line in open(path, encoding="utf-8"):
        line = line.split("%")[0].strip()
        m = re.match(r"^p\.([\w.]+)\s*=\s*(.+?);$", line)
        if not m:
            continue
        key, val = m.groups()
        if "p." in val or "'" in val:
            continue
        try:
            if val.startswith("["):
                p[key] = np.array([float(x) for x in val.strip("[]").split()])
            else:
                p[key] = float(eval(val, {"__builtins__": {}}, {}))
        except Exception:
            pass
    return p


P = parse_params(os.path.join(ROOT, "params_public.m"))
NPAR = P["pack.n_parallel"]
CELL_C = P["cell.mass_kg"] * P["cell.cp_JkgK"]


def dcir(T_C, soc=None, p=P):
    R = p["cell.DCIR_25C_ohm"] * np.exp(p["dcir.Ea_J_mol"] / p["dcir.R_gas_J_molK"]
                                        * (1 / (np.asarray(T_C) + 273.15) - 1 / p["dcir.Tref_K"]))
    if soc is not None:
        R = R * np.interp(np.clip(soc, 0, 1), p["dcir.soc_grid"], p["dcir.soc_factor"])
    return R


def heat_cell(I_pack, T_C, soc=None):
    # R is the 1 s value; the pulse factor covers the longer real pulse (conservative, see docs)
    return (np.asarray(I_pack) / NPAR) ** 2 * dcir(T_C, soc) * P.get("dcir.pulse_factor", 1.0)


def heat_busbar(I_pack):
    qb = np.asarray(I_pack) ** 2 * P["bus.R_ohm"]
    return qb, qb / P["bus.cells_per_busbar"]


def biot(h):
    return h * (P["cell.diameter_m"] / 4) / P["cell.k_radial_WmK"]


def radial_dT(Q):
    r = P["cell.diameter_m"] / 2
    V = np.pi * r ** 2 * P["cell.height_m"]
    return Q / V * r ** 2 / (4 * P["cell.k_radial_WmK"])


# ---------------------------------------------------------------- drive cycle
LAPS = pd.read_csv(os.path.join(ROOT, "data", "public", "waterloo_2025_endurance_laps.csv"))
DT = P["cycle.dt_s"]


def synth(mode):
    if mode == "endurance":
        laps = np.tile(LAPS.time_s.values, 2)[: int(P["cycle.n_laps_endurance"])]
        target, regen = P["req.I_rms_endurance_A"], True
    else:
        laps, target, regen = [P["cycle.autocross_lap_s"]], P["req.I_rms_autocross_A"], False
    frac, lvl = P["cycle.tpl_frac"], P["cycle.tpl_lvl"]
    edges = np.concatenate([[0], np.cumsum(frac)]); edges[-1] = 1
    I = []
    for L in laps:
        n = round(L / DT); ph = (np.arange(n) + 0.5) / n
        seg = np.clip(np.searchsorted(edges, ph, side="right") - 1, 0, len(lvl) - 1)
        I.append(lvl[seg])
    I = np.concatenate(I)
    if not regen: I = np.maximum(I, 0)
    w = max(1, round(P["cycle.smooth_s"] / DT))
    I = np.convolve(I, np.ones(w) / w, "same")
    if not regen: I = np.maximum(I, 0)
    I = I * target / np.sqrt(np.mean(I ** 2))
    return np.arange(len(I)) * DT, I


def rms_window(t, I, win):
    w = round(win / DT); c = np.cumsum(np.concatenate([[0], I ** 2]))
    m = (c[w:] - c[:-w]) / w; k = int(np.argmax(m))
    return float(np.sqrt(m[k])), t[k]


def soc_of(I, soc0=1.0):
    Ic = I / NPAR
    return soc0 - np.concatenate([[0], np.cumsum((Ic[1:] + Ic[:-1]) / 2 * DT)]) / (P["cell.capacity_Ah"] * 3600)


def save(fig, name, sub=""):
    folder = os.path.join(ROOT, "figures", sub)
    os.makedirs(folder, exist_ok=True)
    fig.savefig(os.path.join(folder, name + ".png"), dpi=130, bbox_inches="tight")
    plt.close(fig)
    print("wrote", os.path.join("figures", sub, name + ".png"))


def label(ax, x, y, s, color=INK, **kw):
    ax.text(x, y, s, color=color, fontsize=9, bbox=dict(fc="white", ec="none", alpha=0.85, pad=1.5), **kw)


# ---------------------------------------------------------------- figures
def fig_cycle():
    te, Ie = synth("endurance"); ta, Ia = synth("autocross")
    fig, ax = plt.subplots(2, 2, figsize=(11.5, 7.6))
    a = ax[0, 0]
    Iw, t0 = rms_window(te, Ie, 60)
    a.axvspan(t0, t0 + 60, color=ORANGE, alpha=0.18, lw=0)
    a.plot(te, Ie, color=BLUE, lw=0.5)
    a.axhline(np.sqrt(np.mean(Ie ** 2)), color=QUIET, ls="--", lw=1)
    label(a, te[-1], np.sqrt(np.mean(Ie ** 2)) + 2, f"RMS {np.sqrt(np.mean(Ie**2)):.0f} A", QUIET, ha="right")
    a.axhline(Ie.mean(), color=QUIET, ls=":", lw=1)
    label(a, te[-1], Ie.mean() - 7, f"mean {Ie.mean():.0f} A", QUIET, ha="right")
    label(a, t0 + 70, 70, f"hardest 60 s: {Iw:.0f} A RMS", ORANGE)
    a.set(xlabel="Time (s)", ylabel="Pack current (A)", ylim=(-40, 80))
    a.set_title("Endurance: 22 laps, regen allowed")
    a = ax[0, 1]
    a.plot(ta, Ia, color=BLUE, lw=1.2)
    a.axhline(np.sqrt(np.mean(Ia ** 2)), color=QUIET, ls="--", lw=1)
    label(a, ta[-1], np.sqrt(np.mean(Ia ** 2)) + 2, f"RMS {np.sqrt(np.mean(Ia**2)):.0f} A", QUIET, ha="right")
    a.set(xlabel="Time (s)", ylabel="Pack current (A)", ylim=(0, 125))
    a.set_title("Autocross: one lap, no regen")
    a = ax[1, 0]
    a.bar(LAPS.lap, LAPS.time_s, color=BLUE, width=0.75)
    a.axhline(LAPS.time_s.mean(), color=QUIET, ls="--", lw=1)
    label(a, 11.45, LAPS.time_s.mean() + 0.6, f"mean {LAPS.time_s.mean():.1f} s", QUIET, ha="right")
    a.set(xlabel="Lap", ylabel="Lap time (s)", ylim=(60, 90), xticks=LAPS.lap)
    a.set_title("Lap times used (2025 results)")
    a = ax[1, 1]
    edges = np.concatenate([[0], np.cumsum(P["cycle.tpl_frac"])]); lv = P["cycle.tpl_lvl"]
    a.step(edges, np.concatenate([lv, lv[-1:]]), where="post", color=ORANGE, lw=1.8)
    a.set(xlabel="Fraction of lap", ylabel="Relative current (1 = full power)", ylim=(-0.6, 1.2))
    a.set_title("Lap shape: invented, then scaled to the RMS target")
    fig.tight_layout(); save(fig, "cycle_overview")
    return (te, Ie), (ta, Ia)


def fig_heat(cyc):
    modes = [("Endurance", cyc[0], P["req.Tamb_endurance_C"]), ("Autocross", cyc[1], P["req.Tamb_autocross_C"])]
    fig, ax = plt.subplots(2, 2, figsize=(11.5, 6.6), sharex="col")
    rows = []
    for k, (name, (t, I), Tc) in enumerate(modes):
        soc = soc_of(I)
        Qc = heat_cell(I, Tc, soc); _, Qb = heat_busbar(I); Q = Qc + Qb
        Irms = np.sqrt(np.mean(I ** 2))
        Qr = heat_cell(Irms, Tc, 0.5) + heat_busbar(Irms)[1]
        w = round(60 / DT); c = np.cumsum(np.concatenate([[0], Q])); worst = ((c[w:] - c[:-w]) / w).max()
        rows.append((name, float(Qr), float(Q.mean()), float(worst), float(Q.max()), float(np.trapezoid(Q, t) / 1e3), float(soc[-1])))
        ax[0, k].plot(t, Q, color=BLUE, lw=0.5)
        ax[0, k].axhline(Qr, color=QUIET, ls="--", lw=1)
        label(ax[0, k], t[-1], Qr + 0.15, f"RMS shortcut {Qr:.2f} W", QUIET, ha="right")
        ax[0, k].set(ylabel="Heat per cell (W)"); ax[0, k].set_title(f"{name}: heat per cell at {Tc:.0f} °C ambient")
        ax[1, k].plot(t, soc, color=ORANGE, lw=1.5)
        label(ax[1, k], t[-1], soc[-1] - 0.1, f"ends at {soc[-1]:.2f}", ORANGE, ha="right")
        ax[1, k].set(xlabel="Time (s)", ylabel="State of charge", ylim=(0, 1.05)); ax[1, k].set_title(f"{name}: state of charge")
    fig.tight_layout(); save(fig, "heat_summary")
    return rows


def fig_checks():
    fig, ax = plt.subplots(2, 2, figsize=(11.5, 7.6))
    a = ax[0, 0]; h = np.arange(10, 151, 2)
    a.axvspan(56, 74, color=BLUE, alpha=0.12, lw=0); a.plot(h, biot(h), color=BLUE, lw=1.8)
    a.axhline(0.1, color=QUIET, ls="--", lw=1); label(a, 148, 0.12, "single node valid below 0.1", QUIET, ha="right")
    label(a, 65, 0.8, "team h range", BLUE, ha="center")
    a.set(xlabel="Heat transfer coefficient h (W/m²K)", ylabel="Biot number", ylim=(0, 1))
    a.set_title("Biot number: radial nodes are needed")
    a = ax[0, 1]; Q = np.arange(0, 8.01, 0.05)
    a.plot(Q, radial_dT(Q), color=BLUE, lw=1.8)
    a.axhline(P["req.dT_internal_max_C"], color=QUIET, ls="--", lw=1); label(a, 0.05, P["req.dT_internal_max_C"] + 0.1, "5 °C limit", QUIET)
    Qm = np.array([float(heat_cell(40, 25)), float(heat_cell(60, 25))])
    a.plot(Qm, radial_dT(Qm), "o", color=ORANGE)
    for q, lab in zip(Qm, ["40 A", "60 A"]): label(a, q + 0.1, radial_dT(q) - 0.7, f"{lab}: {radial_dT(q):.1f} °C", ORANGE)
    a.set(xlabel="Heat per cell (W)", ylabel="Core minus surface (°C)", ylim=(0, 10))
    a.set_title("Internal gradient at steady state")
    a = ax[1, 0]; I = np.arange(0, 101, 2)
    a.plot(I, heat_cell(I, 25), color=BLUE, lw=1.8); a.plot(I, heat_busbar(I)[1], color=ORANGE, lw=1.8)
    label(a, 56, float(heat_cell(56, 25)) - 1.2, f"cell I²R x pulse factor {P['dcir.pulse_factor']:.1f}", BLUE, ha="left")
    label(a, 62, float(heat_busbar(62)[1]) + 0.5, "busbar share", ORANGE, ha="left")
    a.set(xlabel="Pack current (A)", ylabel="Heat per cell (W)"); a.set_title("Heat grows with current squared")
    a = ax[1, 1]; tm = np.arange(0, 20.01, 0.1)
    for I0, T0, Tl, col, nm in [(40, P["req.Tamb_endurance_C"], P["req.Tcore_max_endurance_C"], BLUE, "40 A, endurance"),
                                (60, P["req.Tamb_autocross_C"], P["req.Tcore_max_autocross_C"], ORANGE, "60 A, autocross")]:
        rate = (float(heat_cell(I0, 25)) + float(heat_busbar(I0)[1])) / CELL_C * 60
        a.plot(tm, T0 + rate * tm, color=col, lw=1.8); a.axhline(Tl, color=col, ls=":", lw=1)
        tl = (Tl - T0) / rate; a.plot([tl], [Tl], "o", color=col)
        label(a, tl + 0.4, Tl - 2.4, f"{nm}: limit in {tl:.1f} min", col)
    a.set(xlabel="Time (min)", ylabel="Cell temperature (°C)", ylim=(30, 60)); a.set_title("No cooling: time until the limit")
    fig.tight_layout(); save(fig, "model_checks")


def fig_dcir_model():
    fig, ax = plt.subplots(1, 2, figsize=(11.5, 4.4))
    T = np.arange(0, 56)
    for Ea, c in [(10e3, BLUE), (20e3, ORANGE), (30e3, AQUA)]:
        R = P["cell.DCIR_25C_ohm"] * np.exp(Ea / P["dcir.R_gas_J_molK"] * (1 / (T + 273.15) - 1 / P["dcir.Tref_K"]))
        ax[0].plot(T, 1e3 * R, color=c, lw=1.8)
        label(ax[0], 55.8, 1e3 * R[-1], f"Ea {Ea/1e3:.0f} kJ/mol", c, va="center")
    ax[0].axvline(25, color=QUIET, ls=":", lw=1)
    ax[0].set(xlabel="Temperature (°C)", ylabel="DCIR (mΩ)", xlim=(0, 75))
    ax[0].set_title("Assumed activation energy sets the temperature slope")
    S = np.linspace(0, 1, 101)
    for Tc, c in [(10, BLUE), (25, ORANGE), (40, AQUA)]:
        ax[1].plot(S, 1e3 * dcir(Tc, S), color=c, lw=1.8); label(ax[1], 1.01, 1e3 * float(dcir(Tc, 1.0)), f"{Tc} °C", c, va="center")
    ax[1].set(xlabel="State of charge", ylabel="DCIR (mΩ)", xlim=(0, 1.12)); ax[1].set_title("DCIR rises at low SOC (assumed factors)")
    fig.tight_layout(); save(fig, "dcir_model")


# ---------------------------------------------------------------- measured data (private)
def load_dcir(path):
    raw = pd.read_csv(path)
    pul = raw[["dcir_1", "dcir_2", "dcir_3"]].apply(pd.to_numeric, errors="coerce")
    pul = pul.mask(pul < 0.1, pul * 1000)
    note = raw["note"].fillna("")
    keep = note != "don't use"
    d = pd.DataFrame({"cell": raw.battery_number, "ocv": raw.OCV, "T": raw.temp,
                      "R": pul.mean(axis=1, skipna=True), "sd": pul.std(axis=1, skipna=True).fillna(0)})[keep]
    return d.groupby("cell", as_index=False).mean(), len(raw), int((~keep).sum())


def team_figures(path):
    M, nrows, ndrop = load_dcir(path)
    soc_meas = P["dcir.soc_at_measurement"]; Ea = P["dcir.Ea_J_mol"]; Rg = P["dcir.R_gas_J_molK"]; Tref = P["dcir.Tref_K"]
    socf = float(np.interp(soc_meas, P["dcir.soc_grid"], P["dcir.soc_factor"]))
    arr = np.exp(Ea / Rg * (1 / (M["T"] + 273.15) - 1 / Tref))
    R25 = M.R / arr / socf
    med, mean = float(np.median(R25)), float(R25.mean())
    sig_r = float(1.4826 * np.median(np.abs(R25 - med)) / med); sig_l = float(np.log(R25).std(ddof=1))
    rep = float((M.sd / M.R).mean())
    b = np.polyfit(M["T"], M.R, 1); res = M.R - np.polyval(b, M["T"])
    se = np.sqrt((res ** 2).sum() / (len(M) - 2) / ((M["T"] - M["T"].mean()) ** 2).sum())
    slope_arr = -Ea / (Rg * (M["T"].mean() + 273.15) ** 2) * M.R.median()
    stats = dict(n=len(M), dropped=ndrop, med=med, mean=mean, sig_r=sig_r, sig_l=sig_l, rep=rep,
                 slope=b[0], ci=(b[0] - 2 * se, b[0] + 2 * se), slope_arr=float(slope_arr),
                 Tmin=M["T"].min(), Tmax=M["T"].max(), ocv=M.ocv.mean(), R25=R25.values)
    print({k: (round(v, 4) if isinstance(v, float) else v) for k, v in stats.items() if k != "R25"})

    fig, ax = plt.subplots(2, 2, figsize=(11.5, 7.6))
    order = np.argsort(M.R.values); Rs = M.R.values[order]; sd = M.sd.values[order]; tail = R25.values[order] > 1.5 * med
    a = ax[0, 0]; xs = np.arange(1, len(M) + 1)
    a.errorbar(xs[~tail], Rs[~tail], sd[~tail], fmt="o", ms=4, color=BLUE, ecolor=BLUE, lw=1)
    a.errorbar(xs[tail], Rs[tail], sd[tail], fmt="o", ms=5, color=ORANGE, ecolor=ORANGE, lw=1)
    a.axhline(M.R.median(), color=QUIET, ls="--", lw=1); label(a, 1, M.R.median() + 0.5, f"median {M.R.median():.1f} mΩ", QUIET)
    label(a, xs[tail][0] - 1, Rs[tail][0] + 1.5, f"{int(tail.sum())} cells above 1.5 x median", ORANGE, ha="right")
    a.set(xlabel="Cell rank (lowest to highest)", ylabel="DCIR (mΩ), bars = pulse std"); a.set_title(f"{len(M)} cells, sorted by DCIR")
    a = ax[0, 1]
    a.hist(R25, bins=20, color=BLUE, edgecolor="white"); a.axvline(med, color=QUIET, ls="--", lw=1)
    label(a, med + 0.2, a.get_ylim()[1] * 0.9, f"median {med:.2f} mΩ", QUIET)
    a.set(xlabel="DCIR at 25 °C, SOC 0.5 (mΩ)", ylabel="Cells"); a.set_title(f"Spread: {100*sig_r:.1f} % robust, {100*sig_l:.0f} % with tail")
    a = ax[1, 0]
    a.scatter(M.R, M.sd, s=22, color=BLUE)
    a.set(xlabel="Cell DCIR (mΩ)", ylabel="Pulse-to-pulse std (mΩ)"); a.set_title(f"Repeatability: {100*rep:.1f} % of the value")
    a = ax[1, 1]
    a.scatter(M["T"], M.R, s=22, color=BLUE); xs2 = np.array([M["T"].min(), M["T"].max()])
    a.plot(xs2, np.polyval(b, xs2), color=ORANGE, lw=1.8)
    a.set(xlabel="Measurement temperature (°C)", ylabel="DCIR (mΩ)")
    a.set_title(f"Only {M['T'].max()-M['T'].min():.1f} °C of range: slope {b[0]:+.2f} ± {2*se:.2f} mΩ/°C")
    fig.tight_layout(); save(fig, "dcir_measured", "team")

    Tg = np.array([0, 10, 15, 25, 35, 45, 55.]); Sg = P["dcir.soc_grid"]
    Fs = np.interp(Sg, P["dcir.soc_grid"], P["dcir.soc_factor"])
    Rmap = med * np.outer(Fs, np.exp(Ea / Rg * (1 / (Tg + 273.15) - 1 / Tref)))
    pd.DataFrame(np.vstack([np.concatenate([[np.nan], Tg]), np.column_stack([Sg, Rmap])])).to_csv(
        os.path.join(ROOT, "data", "team", "dcir_map_generated.csv"), header=False, index=False, na_rep="NaN")
    fig, a = plt.subplots(figsize=(8, 4.6))
    im = a.imshow(Rmap, origin="lower", aspect="auto", cmap="Blues",
                  extent=[-5, 60, -0.05, 1.05]) if False else a.pcolormesh(Tg, Sg, Rmap, cmap="Blues", shading="nearest")
    cb = fig.colorbar(im, ax=a); cb.set_label("DCIR (mΩ)")
    for i, s in enumerate(Sg):
        for j, t in enumerate(Tg):
            a.text(t, s, f"{Rmap[i, j]:.1f}", ha="center", va="center", fontsize=7.5, color=INK if Rmap[i, j] < Rmap.max() * 0.7 else "white")
    a.grid(False); a.set(xlabel="Temperature (°C)", ylabel="State of charge")
    a.set_title("Generated map: measured median x assumed Ea and SOC factors")
    fig.tight_layout(); save(fig, "dcir_map_generated", "team")
    return stats, Tg, Sg, Rmap


if __name__ == "__main__":
    cyc = fig_cycle(); rows = fig_heat(cyc); fig_checks(); fig_dcir_model()
    print("%-10s %9s %9s %9s %9s %9s %8s" % ("cycle", "RMS-heat", "mean", "worst60s", "peak", "E_kJ", "SOC_end"))
    for r in rows: print("%-10s %8.2fW %8.2fW %8.2fW %8.2fW %9.1f %8.2f" % r)
    f = os.path.join(ROOT, "data", "team", "Master_DCIR_Summary.csv")
    if os.path.exists(f): team_figures(f)
