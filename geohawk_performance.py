#!/usr/bin/env python3
"""
GeoHawk conceptual-design performance model (Python port of matlab/geohawk_final_analysis.m).

The MATLAB script needs XFLR5 polar exports (alphavalues.txt, clvalues.txt, cdvalues.txt) that
are not part of this repository. The only values taken from those files are the handful of 2D
airfoil numbers listed in AIRFOIL below, so this port runs stand-alone and reproduces the
published results.

Usage:
    python python/geohawk_performance.py            # print results and check against the report
    python python/geohawk_performance.py --plots    # also write PNG figures to images/plots/
"""
import argparse
import math
import os
import numpy as np

G = 9.81
# ---------------------------------------------------------------- inputs
ATM = dict(gamma=1.4, gas_const=287.05, temperature=287.6333, rho=1.21609, mu=1.787e-5)
RHO0 = 1.225                                    # sea-level density used for V-n and field performance
# 2D SD7032 values taken from the XFLR5 polar (Re ~ 4.3e5): linear-region slope, zero-lift AoA, Cl,max
AIRFOIL = dict(a0=0.1045, aoa_l0=-4.41, cl_max=1.462, cl_min_3d=-0.25688, t_c=0.0996, x_c=0.266)
WING = dict(span=4.1, chord=0.35)
MASS = 16.826                                   # kg, Part G budget (4.6 kg battery)
CRUISE_V_INPUT = 18.0                           # m/s, speed used for Re, Mach and Cf (as in the script)
ALPHA_DRAG = 4.77                               # deg, operating point for induced drag
BATT = dict(volts=45.6, amp_hours=40.0, usable=0.8, eta_motor=0.85, eta_prop=0.70,
            i_cruise=2.77, i_max=41.5, n_motors=2)
STRUC = dict(n_pos=3.8, n_neg=-1.52, v_dive=44.0)
FIELD = dict(thrust_to=70.0, thrust_rev=20.0, cl_roll=0.37529, mu_to=0.05, mu_brake=0.5, climb_deg=17.0,
             obstacle=50 / 3.281)

# published values (Appendix 9.2 of the final report / Part G output) used for self-check
PUBLISHED = {
    "3D lift slope (1/deg)": 0.0851, "3D CL,max": 1.19, "Induced drag factor K": 0.03811,
    "Total CD0": 0.02294, "Induced CD": 0.02325, "Total CD": 0.04619, "Stall velocity (m/s)": 12.607,
    "Best-range velocity (m/s)": 15.615, "Thrust required (N)": 9.760, "Power required (W)": 152.407,
    "Powertrain efficiency": 0.603, "Max range w/ T/O+landing (km)": 319.553,
    "Endurance w/ T/O+landing (h)": 20462.835 / 3600, "V* (m/s)": 24.4863, "n_aero at cruise": 1.53409,
    "Pull-up radius, n_aero (m)": 46.5371, "Pull-up radius, n_struct (m)": 8.87682,
    "Level-turn radius, n_aero (m)": 21.3647, "Level-turn radius, n_struct (m)": 6.77978,
    "Takeoff total (m)": 89.251, "Landing total (m)": 79.761,
    "Service ceiling @best-range V (km)": 10.624, "Absolute ceiling @best-range V (km)": 11.637,
    "Service ceiling @liftoff V (km)": 10.668, "Absolute ceiling @liftoff V (km)": 11.895,
}


def isa(h):
    """Standard atmosphere density (kg/m^3) for h in metres (array-friendly)."""
    h = np.asarray(h, dtype=float)
    t0, p0, a, R = 288.16, 101325.0, -6.5e-3, 287.0
    t1 = t0 + a * np.minimum(h, 11000)
    p1 = p0 * (t1 / t0) ** (-G / (a * R))
    t11 = t0 + a * 11000
    p11 = p0 * (t11 / t0) ** (-G / (a * R))
    p = np.where(h <= 11000, p1, p11 * np.exp(-G / (R * t11) * (h - 11000)))
    t = np.where(h <= 11000, t1, t11)
    return p / (R * t)


def skin_friction(re, mach):
    return 0.455 / ((math.log10(re) ** 2.58) * (1 + 0.144 * mach ** 2) ** 0.65)


def form_factor(t_c, x_c, mach, sweep_deg):
    return (1 + (0.6 / x_c) * t_c + 100 * t_c ** 4) * (1.34 * mach ** 0.18 * math.cos(math.radians(sweep_deg)) ** 0.28)


def run():
    r = {}
    span, chord = WING["span"], WING["chord"]
    S = span * chord
    AR = span ** 2 / S
    a0, aoa_l0, cl_max_2d = AIRFOIL["a0"], AIRFOIL["aoa_l0"], AIRFOIL["cl_max"]
    rho = ATM["rho"]
    sos = math.sqrt(ATM["gamma"] * ATM["gas_const"] * ATM["temperature"])
    mach = CRUISE_V_INPUT / sos
    re_wing = rho * CRUISE_V_INPUT * chord / ATM["mu"]
    # ---- lift (finite-wing correction)
    e = 1.78 * (1 - 0.045 * AR ** 0.68) - 0.64
    a3d = a0 / (1 + a0 * 57.3 / (math.pi * e * AR))
    CL_max = cl_max_2d * a3d / a0
    K = 1 / (math.pi * e * AR)
    r.update(S=S, AR=AR, e=e, a3d=a3d, CL_max=CL_max, K=K)
    # ---- drag buildup
    t_c, x_c = AIRFOIL["t_c"], AIRFOIL["x_c"]
    cd0_wing = skin_friction(re_wing, mach) * form_factor(t_c, x_c, mach, 0) * 1.0 * ((1.977 + 0.52 * t_c) * S) / S
    a_top, a_side, a_max, l_f = 0.26767804, 0.26754051, 0.10390439, 1.15
    f = l_f / math.sqrt(4 * a_max / math.pi)
    cd0_fus = skin_friction(rho * CRUISE_V_INPUT * l_f / ATM["mu"], mach) * (0.9 + 5 / f ** 1.5 + f / 400) \
        * (3.4 * (a_top + a_side) / 2) / S
    l_t, tc_t = 0.29, 0.12
    cd0_tail = skin_friction(rho * CRUISE_V_INPUT * l_t / ATM["mu"], mach) * form_factor(tc_t, 0.3, mach, 0.6) \
        * ((1.977 + 0.52 * tc_t) * 0.64) / S
    cd0_gear = (3 * 0.25 * 0.00495517 * 1.0 + 3 * 0.05 * 0.00136527 * 1.5) / S
    CD0 = cd0_wing + cd0_fus + cd0_tail + cd0_gear
    CL_drag = a3d * (ALPHA_DRAG - aoa_l0)
    CD_i = K * CL_drag ** 2
    r.update(cd0_wing=cd0_wing, cd0_fus=cd0_fus, cd0_tail=cd0_tail, cd0_gear=cd0_gear, CD0=CD0, CD_i=CD_i,
             CD=CD0 + CD_i, CL_drag=CL_drag, mach=mach, re=re_wing)
    # ---- steady level flight, range, endurance
    W = MASS * G
    V_stall = math.sqrt(2 * W / (rho * S * CL_max))
    eta = BATT["eta_motor"] * BATT["eta_prop"]
    E_usable = BATT["volts"] * BATT["amp_hours"] * BATT["usable"] * 3600       # J
    V_range = math.sqrt((2 * W / (rho * S)) * math.sqrt(K / CD0))
    V_endur = math.sqrt((2 * W / (rho * S)) * math.sqrt(K / (3 * CD0)))
    T_req = 0.5 * rho * V_range ** 2 * S * CD0 + 2 * K * W ** 2 / (rho * V_range ** 2 * S)
    P_req = T_req * V_range
    P_elec = BATT["n_motors"] * BATT["i_cruise"] * BATT["volts"]
    CL_cd_max = math.sqrt(1 / (4 * K * CD0))
    R_max = E_usable * eta * CL_cd_max / W
    r.update(W=W, V_stall=V_stall, V_range=V_range, V_endur=V_endur, T_req=T_req, P_req=P_req,
             eta_train=P_req / P_elec, E_usable=E_usable, R_max=R_max, CL_cd_max=CL_cd_max)
    # ---- ceilings (rate of climb vs altitude)
    h = np.arange(0, 25001.0)
    dens = isa(h)
    P_av = BATT["i_max"] * eta * BATT["volts"] * dens / RHO0

    def ceilings(V):
        P_r = (0.5 * dens * V ** 2 * S * CD0 + 2 * K * W ** 2 / (dens * V ** 2 * S)) * V
        rc = (P_av - P_r) / W
        i_abs = int(np.argmax(rc < 0))
        i_svc = int(np.argmax(rc < 100 * 0.3048 / 60))
        return h[i_svc] / 1000, h[i_abs] / 1000, rc
    r["ceil_range"] = ceilings(V_range)[:2]
    V_lo_alt = 1.2 * np.sqrt(2 * W / (dens * S * CL_max))
    P_r = (0.5 * dens * V_lo_alt ** 2 * S * CD0 + 2 * K * W ** 2 / (dens * V_lo_alt ** 2 * S)) * V_lo_alt
    rc_lo = (P_av - P_r) / W
    r["ceil_lo"] = (h[int(np.argmax(rc_lo < 100 * 0.3048 / 60))] / 1000, h[int(np.argmax(rc_lo < 0))] / 1000)
    r.update(h=h, dens=dens, P_av=P_av, rc_lo=rc_lo)
    r["P_req_alt"] = (0.5 * dens * V_range ** 2 * S * CD0 + 2 * K * W ** 2 / (dens * V_range ** 2 * S)) * V_range
    r["rc_range"] = ceilings(V_range)[2]
    # ---- V-n diagram and maneuver radii
    CL_min = AIRFOIL["cl_min_3d"]
    n_pos, n_neg, V_D = STRUC["n_pos"], STRUC["n_neg"], STRUC["v_dive"]
    V_star = math.sqrt(2 * n_pos * W / (RHO0 * CL_max * S))
    V_s1 = math.sqrt(2 * W / (RHO0 * CL_max * S))
    V_neg1 = math.sqrt(2 * W * -1 / (RHO0 * CL_min * S))
    V_neg2 = math.sqrt(2 * W * n_neg / (RHO0 * CL_min * S))
    V_eas = V_range * math.sqrt(rho / RHO0)
    n_aero = 0.5 * RHO0 * V_eas ** 2 * S * CL_max / W
    g = G
    r.update(V_star=V_star, V_s1=V_s1, V_neg1=V_neg1, V_neg2=V_neg2, V_eas=V_eas, n_aero=n_aero,
             R_pu_aero=V_range ** 2 / (g * (n_aero - 1)), R_pu_struct=V_range ** 2 / (g * (n_pos - 1)),
             R_lt_aero=V_range ** 2 / (g * math.sqrt(n_aero ** 2 - 1)),
             R_lt_struct=V_range ** 2 / (g * math.sqrt(n_pos ** 2 - 1)))
    # ---- takeoff and landing
    F = FIELD
    V_lo = 1.2 * V_stall
    q = 0.5 * RHO0 * (0.7 * V_lo) ** 2 * S
    drag = q * (CD0 + K * F["cl_roll"] ** 2)
    lift = q * F["cl_roll"]
    s_g = V_lo ** 2 / (2 * g * ((F["thrust_to"] - drag - F["mu_to"] * (W - lift)) / W))
    n_pu = 0.5 * RHO0 * V_lo ** 2 * S * CL_max / W
    R_to = V_lo ** 2 / (g * (n_pu - 1))
    th = math.radians(F["climb_deg"])
    s_tr = R_to * math.sin(th)
    h_tr = R_to * (1 - math.cos(th))
    s_a = (F["obstacle"] - h_tr) / math.tan(th)
    s_to = s_g + s_tr + s_a
    s_g_l = V_lo ** 2 / (2 * g * ((F["thrust_rev"] + drag + F["mu_brake"] * (W - lift)) / W))
    s_ld = s_g_l + s_tr + s_a
    E_to = F["thrust_to"] * s_to / eta
    E_ld = F["thrust_rev"] * s_g_l / eta
    R_upd = (E_usable - E_to - E_ld) * eta * CL_cd_max / W
    CLc = 2 * W / (rho * V_range ** 2 * S)
    CDc = CD0 + K * CLc ** 2
    endur = (E_usable - E_to - E_ld) * eta * math.sqrt(rho * S) * (CLc ** 1.5 / CDc) / (math.sqrt(2) * W ** 1.5)
    r.update(V_lo=V_lo, s_g=s_g, s_tr=s_tr, s_a=s_a, s_to=s_to, s_g_l=s_g_l, s_ld=s_ld, R_to=R_to, h_tr=h_tr,
             E_to=E_to, E_ld=E_ld, R_upd=R_upd, endur_h=endur / 3600, CLc=CLc, CDc=CDc)
    return r


def report(r):
    rows = {
        "3D lift slope (1/deg)": r["a3d"], "3D CL,max": r["CL_max"], "Induced drag factor K": r["K"],
        "Total CD0": r["CD0"], "Induced CD": r["CD_i"], "Total CD": r["CD"], "Stall velocity (m/s)": r["V_stall"],
        "Best-range velocity (m/s)": r["V_range"], "Thrust required (N)": r["T_req"],
        "Power required (W)": r["P_req"], "Powertrain efficiency": r["eta_train"],
        "Max range w/ T/O+landing (km)": r["R_upd"] / 1000, "Endurance w/ T/O+landing (h)": r["endur_h"],
        "V* (m/s)": r["V_star"], "n_aero at cruise": r["n_aero"],
        "Pull-up radius, n_aero (m)": r["R_pu_aero"], "Pull-up radius, n_struct (m)": r["R_pu_struct"],
        "Level-turn radius, n_aero (m)": r["R_lt_aero"], "Level-turn radius, n_struct (m)": r["R_lt_struct"],
        "Takeoff total (m)": r["s_to"], "Landing total (m)": r["s_ld"],
        "Service ceiling @best-range V (km)": r["ceil_range"][0], "Absolute ceiling @best-range V (km)": r["ceil_range"][1],
        "Service ceiling @liftoff V (km)": r["ceil_lo"][0], "Absolute ceiling @liftoff V (km)": r["ceil_lo"][1],
    }
    print(f"{'Quantity':44s}{'This model':>14s}{'Published':>14s}{'Diff %':>9s}")
    worst = 0
    for k, v in rows.items():
        p = PUBLISHED[k]
        d = 100 * (v - p) / p
        worst = max(worst, abs(d))
        print(f"{k:44s}{v:14.4f}{p:14.4f}{d:9.2f}")
    print(f"\nLargest deviation from published values: {worst:.2f} %")
    print(f"Wing area {r['S']:.3f} m^2, AR {r['AR']:.2f}, W/S {r['W'] / r['S']:.1f} N/m^2, L/D at best-range speed {r['CL_cd_max']:.1f}")
    return worst


def make_plots(r, outdir):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    os.makedirs(outdir, exist_ok=True)
    navy, orange, blue = "#10223D", "#E0621A", "#2F6DB5"

    def save(fig, name):
        fig.tight_layout()
        fig.savefig(os.path.join(outdir, name), dpi=170)
        plt.close(fig)

    a0, aoa0, clmax2d = AIRFOIL["a0"], AIRFOIL["aoa_l0"], AIRFOIL["cl_max"]
    a3 = r["a3d"]
    # lift curves
    al = np.linspace(-6, 14, 200)
    a_stall3 = r["CL_max"] / a3 + aoa0
    fig, ax = plt.subplots(figsize=(7, 4.6))
    lin2 = a0 * (al - aoa0)
    ax.plot(al[lin2 <= clmax2d], lin2[lin2 <= clmax2d], color=blue, lw=2.5, label="2D linear fit (SD 7032, XFLR5)")
    ax.plot([clmax2d / a0 + aoa0, 12.5], [clmax2d, clmax2d], color=blue, lw=2.5, ls=":")
    a3x = np.linspace(-6, a_stall3, 100)
    ax.plot(a3x, a3 * (a3x - aoa0), color=orange, lw=2.5, label="3D wing (finite-wing correction)")
    ax.scatter([a_stall3], [r["CL_max"]], color=orange, zorder=5)
    ax.annotate(f"CL,max = {r['CL_max']:.2f} at {a_stall3:.1f} deg", (a_stall3, r["CL_max"]), (-3.5, 1.45), arrowprops=dict(arrowstyle="->"))
    ax.set(xlabel="Angle of attack (deg)", ylabel="Lift coefficient", title="2D vs 3D lift curve"); ax.grid(alpha=.3); ax.legend()
    save(fig, "lift_curve_2d_vs_3d.png")
    # drag polar
    cl = np.linspace(0, 1.2, 100)
    fig, ax = plt.subplots(figsize=(7, 4.6))
    ax.plot(r["CD0"] + r["K"] * cl ** 2, cl, color=orange, lw=2.5, label="CD = CD0 + K CL^2")
    ax.scatter([r["CD"]], [r["CL_drag"]], color=navy, zorder=5, label=f"Operating point (alpha = {ALPHA_DRAG} deg)")
    ax.set(xlabel="Drag coefficient CD", ylabel="Lift coefficient CL", title="GeoHawk drag polar"); ax.grid(alpha=.3); ax.legend()
    save(fig, "drag_polar.png")
    # power vs altitude
    h = r["h"] / 1000
    fig, ax = plt.subplots(figsize=(7, 4.6))
    ax.plot(h, r["P_av"], color=blue, lw=2.5, label="Power available")
    ax.plot(h, r["P_req_alt"], color=orange, lw=2.5, label="Power required (best-range speed)")
    ax.axvline(r["ceil_range"][0], color="gray", ls="--", label=f"Service ceiling {r['ceil_range'][0]:.1f} km")
    ax.axvline(r["ceil_range"][1], color=navy, ls="--", label=f"Absolute ceiling {r['ceil_range'][1]:.1f} km")
    ax.set(xlim=(0, 13), ylim=(0, 1200), xlabel="Altitude (km)", ylabel="Power (W)", title="Power vs altitude"); ax.grid(alpha=.3); ax.legend()
    save(fig, "power_vs_altitude.png")
    # rate of climb
    fig, ax = plt.subplots(figsize=(7, 4.6))
    ax.plot(h, r["rc_range"], color=orange, lw=2.5, label="At best-range speed")
    ax.plot(h, r["rc_lo"], color=blue, lw=2.5, label="At liftoff speed (1.2 V_stall)")
    ax.axhline(0, color="k", lw=.8); ax.axvline(0.0762, color="gray", ls=":", label="Cruise altitude (76.2 m)")
    ax.set(xlim=(0, 13), ylim=(-1, 6), xlabel="Altitude (km)", ylabel="Rate of climb (m/s)", title="Rate of climb vs altitude"); ax.grid(alpha=.3); ax.legend()
    save(fig, "rate_of_climb.png")
    # V-n diagram
    fig, ax = plt.subplots(figsize=(7, 4.6))
    W, S, CLm, CLn = r["W"], r["S"], r["CL_max"], AIRFOIL["cl_min_3d"]
    vp = np.linspace(r["V_s1"], r["V_star"], 60)
    vn = np.linspace(r["V_neg1"], r["V_neg2"], 60)
    npos = 0.5 * RHO0 * vp ** 2 * S * CLm / W
    nneg = 0.5 * RHO0 * vn ** 2 * S * CLn / W
    VD = STRUC["v_dive"]
    poly_x = list(vp) + [VD, VD] + list(vn[::-1]) + [r["V_neg1"], r["V_s1"], r["V_s1"]]
    poly_y = list(npos) + [STRUC["n_pos"], STRUC["n_neg"]] + list(nneg[::-1]) + [0, 0, npos[0]]
    poly_x = list(vp) + [VD, VD] + [v for v in vn[::-1]] + [r["V_neg1"], r["V_s1"]]
    poly_y = list(npos) + [STRUC["n_pos"], STRUC["n_neg"]] + list(nneg[::-1]) + [0, 0]
    ax.plot(poly_x + [poly_x[0]], poly_y + [poly_y[0]], color=navy, lw=2.5)
    ax.plot([r["V_star"], VD], [STRUC["n_pos"]] * 2, color=navy, lw=2.5)
    ax.plot([r["V_neg2"], VD], [STRUC["n_neg"]] * 2, color=navy, lw=2.5)
    ax.axvline(r["V_eas"], color=blue, ls="--", label=f"Cruise (EAS) {r['V_eas']:.1f} m/s")
    ax.axvline(r["V_star"], color=orange, ls="--", label=f"V* = {r['V_star']:.1f} m/s")
    ax.axvline(VD, color="gray", ls="--", label="V_D = 44 m/s")
    ax.set(xlim=(10, 50), ylim=(-3, 6), xlabel="Equivalent airspeed (m/s)", ylabel="Load factor n", title="V-n diagram"); ax.grid(alpha=.3); ax.legend(loc="upper left")
    save(fig, "v_n_diagram.png")
    # field performance
    th = np.radians(FIELD["climb_deg"])
    fig, axs = plt.subplots(1, 2, figsize=(11, 3.8), sharey=True)
    ang = np.linspace(0, th, 30)
    x_tr = r["s_g"] + r["R_to"] * np.sin(ang)
    y_tr = r["R_to"] * (1 - np.cos(ang))
    axs[0].plot([0, r["s_g"]], [0, 0], color="r", lw=3, label="Ground roll")
    axs[0].plot(x_tr, y_tr, color=blue, lw=3, label="Transition")
    axs[0].plot([x_tr[-1], r["s_to"]], [y_tr[-1], FIELD["obstacle"]], color="g", lw=3, label="Climb")
    axs[0].set(title=f"Takeoff: {r['s_to']:.1f} m ({r['s_to'] * 3.281:.0f} ft)", xlabel="Distance (m)", ylabel="Altitude (m)")
    xa = np.linspace(0, r["s_a"], 2)
    axs[1].plot([0, r["s_a"]], [FIELD["obstacle"], r["h_tr"]], color="g", lw=3, label="Approach")
    x_fl = r["s_a"] + r["R_to"] * np.sin(ang[::-1])[::-1] * 0 + (r["R_to"] * (np.sin(th) - np.sin(th - ang)))
    y_fl = r["R_to"] * (1 - np.cos(th - ang))
    axs[1].plot(x_fl, y_fl, color=blue, lw=3, label="Flare")
    axs[1].plot([r["s_a"] + r["s_tr"], r["s_ld"]], [0, 0], color="r", lw=3, label="Ground roll")
    axs[1].set(title=f"Landing: {r['s_ld']:.1f} m ({r['s_ld'] * 3.281:.0f} ft)", xlabel="Distance (m)")
    for a in axs: a.grid(alpha=.3); a.legend()
    save(fig, "takeoff_landing_trajectories.png")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--plots", action="store_true", help="write figures to images/plots/")
    args = ap.parse_args()
    res = run()
    report(res)
    if args.plots:
        out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "images", "plots")
        make_plots(res, os.path.normpath(out))
        print("Figures written to", os.path.normpath(out))
