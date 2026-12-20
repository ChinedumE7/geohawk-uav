# GeoHawk: Conceptual Design of a Fixed-Wing Urban Mapping UAV

<img width="1800" height="1440" alt="geohawk_iso_front_ground" src="https://github.com/user-attachments/assets/350d907a-bd7f-41b2-bba1-84794b319446" />


GeoHawk is a low-cost, bulk-producible, electric fixed-wing UAV concept for aerial urban mapping, designed by **Group 9 (ASCENDE)** for AERE 2610 / ENGL 3140 at Iowa State University. The mission is to map **400 square miles in one workday** with a small fleet, replacing a mix of crewed Cessna flights and ground vehicles with a LiDAR-equipped UAV that flies below 400 ft.

> **Status:** conceptual design. Every performance number here is a theoretical estimate under ideal conditions (no wind, standard atmosphere). Nothing has been built or flight-tested.

**Team:** Teerth Mittal · Chinedum Junior Daniel Echedom · Wesley Johnson · Ethan Yarkosky
**Course staff:** Prof. Travis Grager, Dr. Jeanine Aune · December 2026

---

## Contents
- [Why GeoHawk](#why-geohawk)
- [Mission and requirements](#mission-and-requirements)
- [Design summary](#design-summary)
- [Key results](#key-results)
- [Requirements compliance](#requirements-compliance)
- [Figures](#figures)
- [Repository layout](#repository-layout)
- [Run the analysis](#run-the-analysis)
- [Assumptions, limitations and open items](#assumptions-limitations-and-open-items)
- [Next steps](#next-steps)

## Why GeoHawk
Large-scale mapping today relies on satellites, Cessna aircraft, cars and bikes. We estimated that mapping 100 large US cities costs about **$8.5M–$11.5M per year** (vehicle upkeep, drivers, and Cessna hire). A Cessna covers roughly 250 mi² per 4–5 h flight, often at night because daytime urban airspace is booked, and its imagery is too coarse to skip ground-based support. A UAV flying at 250 ft can image at higher quality, in daylight, at lower cost.

## Mission and requirements

| Requirement | Target | Rationale |
|---|---|---|
| Total coverage | 400 mi² | Mission goal |
| Fleet size | up to 25 UAVs | Mission goal |
| Sorties per UAV | 2 per day | Needed for 400 mi² |
| Coverage per flight | 8–10 mi² | 400 / (25 × 2) = 8 |
| Endurance | 2.5 h | High-endurance mapping |
| Cruise speed | 18 m/s | Typical for UAVs |
| Takeoff / landing distance | < 220 ft (67 m) / < 150 ft (46 m) | Research-based |
| Gross takeoff mass | 25 kg | Empirical data |
| Maximum payload | 4 kg | LiDAR sensor |
| Cruise altitude | 250 ft (76.2 m) | FAA 400 ft limit with margin |

<img width="933" height="518" alt="mission_profile" src="https://github.com/user-attachments/assets/e4e0084e-4c73-4a9e-b848-0ab7683b5f91" />

## Design summary

| Item | Value |
|---|---|
| Configuration | Fixed-wing, rectangular wing, H-tail on a boom, tail-dragger gear (three wheel assemblies) |
| Wing | SD 7032 airfoil, span 4.1 m, chord 0.35 m, area 1.435 m², aspect ratio 11.7, no taper, no sweep |
| Tail | H-tail, NACA 0012, span 1.0 m, chord 0.29 m, tail volume coefficients 0.6 (horizontal) and 0.05 (vertical) |
| Fuselage | 1.15 m long, 0.104 m² maximum cross-section, sized around the battery |
| Overall length | 1.75 m (nose to horizontal stabilizer) |
| Landing gear | 0.2 m struts, 0.1 m diameter × 0.05 m wheels |
| Propulsion | 2 × T-Motor AT5220-B KV220 with 2 × AUZ 16×10 propellers, rear-facing, one per wing |
| Battery | RevoGreen 12S 45.6 V 40 Ah, 1.824 kWh (best energy per mass in the trade study, 0.388 kWh/kg) |
| Payload | RIEGL miniVUX-3UAV LiDAR, 1.75 kg, 120° swath, mounted externally at the nose |
| Gross mass | 16.826 kg (airframe 8.0, battery 4.6, LiDAR 1.75, avionics 1.5, propulsion 0.976) |
| Wing loading | 115 N/m² (11.7 kg/m²) |

<img width="1140" height="743" alt="three_view_drawing" src="https://github.com/user-attachments/assets/ab820a17-b967-4373-88f7-428b62c6997c" />

### Key design decisions
1. **Baseline from the Delair DT26.** Sizing coefficients from this terrain-mapping UAV, scaled up for range and endurance.
2. **Camera to LiDAR.** The original 61 MP camera covered only about 2.2 mi² per sortie (about 89 UAVs for 400 mi²). The LiDAR's 120° swath at 250 ft gives a 264 m swath and roughly 16 mi² per sortie at the computed range, which cut the fleet to 13.
3. **Electric propulsion with rear-facing propellers** to avoid propeller wash over the wing.
4. **H-tail with NACA 0012.** NACA 0020 was rejected after XFLR5 showed about 21% more parasitic drag.
5. **Cruise at best-range speed** (15.6 m/s) rather than the 18 m/s initial guess.

## Key results

All values come from the MATLAB script and are reproduced by the Python port (see [verification](#run-the-analysis)).

| Quantity | Value |
|---|---|
| Stall speed | 12.6 m/s |
| Best-range cruise speed | 15.6 m/s at 250 ft |
| Lift-to-drag at cruise | 16.9 |
| Total drag coefficient | 0.0462 (CD0 = 0.0229, induced = 0.0233) |
| Thrust / power required at cruise | 9.76 N / 152.4 W |
| Maximum range (with takeoff and landing energy) | about 320 km |
| Endurance (with takeoff and landing energy) | 5.68 h |
| Service / absolute ceiling | 10.6 km / 11.6 km (inflated; see limitations) |
| Load limits | +3.8 g / −1.52 g, V* = 24.5 m/s, V_D = 44 m/s |
| Minimum turn radius at cruise (aerodynamic limit) | 21.4 m level turn, 46.5 m pull-up |
| Takeoff distance over a 50 ft obstacle | 89.3 m (293 ft) |
| Landing distance over a 50 ft obstacle | 79.8 m (262 ft) |

## Requirements compliance

| Requirement | Goal | Design value | Status |
|---|---|---|---|
| Total coverage | 400 mi² | 400 mi² | Met |
| Fleet size | ≤ 25 UAVs | 13 UAVs (see open items) | Met |
| Sorties per UAV | 2 | 2 | Met |
| Coverage per flight | 8–10 mi² | about 16 mi² | Surpassed |
| Endurance | 2.5 h | 5.68 h | Surpassed |
| Cruise speed | 18 m/s | 15.6 m/s | Met |
| Takeoff distance | < 220 ft | 293 ft | **Not met** (+33%) |
| Landing distance | < 150 ft | 262 ft | **Not met** (+74%) |
| Gross takeoff mass | 25 kg | 16.8 kg | Met |
| Maximum payload | 4 kg | 1.75 kg | Met |
| Cruise altitude | 250 ft | 250 ft | Met |

The takeoff and landing distances were goals, not hard limits, and runways of this length are widespread (about 182 of Iowa's roughly 294 airfields are private-use). They are the priority for the next design iteration.

## Figures

| | |
|---|---|
| <img width="1190" height="782" alt="lift_curve_2d_vs_3d" src="https://github.com/user-attachments/assets/5039a664-ef47-4f52-a884-82033e37897e" />|
|<img width="1190" height="782" alt="power_vs_altitude" src="https://github.com/user-attachments/assets/66d5b370-cebe-48e4-8227-2a4fa349f8e4" /> |
| <img width="1190" height="782" alt="v_n_diagram" src="https://github.com/user-attachments/assets/9ba8bd9d-a9e4-4c7d-aeac-08a15f470459" /> | <img width="1870" height="646" alt="takeoff_landing_trajectories" src="https://github.com/user-attachments/assets/4186b081-7a22-4084-8cb7-0842b7993bce" /> |

The plots above are regenerated by `python/geohawk_performance.py --plots`. More renders are in [`images/renders/`](images/renders/), and the original report figures are in [`images/figures/`](images/figures/).

| | |
|---|---|
| <img width="1800" height="1440" alt="geohawk_top_view" src="https://github.com/user-attachments/assets/2ced9338-487d-41f4-a1d8-78972257c2cc" /> | <img width="1800" height="1440" alt="geohawk_front_view" src="https://github.com/user-attachments/assets/7e275141-b0e6-478e-a4a0-04a2e3d3075a" /> |

## Repository layout

```
geohawk-uav/
├── README.md
├── requirements.txt
├── python/
│   └── geohawk_performance.py     # stand-alone performance model + plots, self-checks against the report
├── matlab/
│   ├── geohawk_final_analysis.m   # final MATLAB script from the report appendix
│   └── example_output.txt         # console output published in the report
├── docs/
│   ├── Final_Project_Report_ASCENDE.pdf
│   ├── GeoHawk_Technical_Design_Review.pptx / .pdf
│   └── project_parts/             # Parts E, F and G progress reports
└── images/
    ├── renders/                   # SolidWorks renders
    ├── figures/                   # figures from the report (drawing, mission profile, climb, trajectories)
    └── plots/                     # generated by the Python model
```

## Run the analysis

**Python (no data files needed)**
```bash
pip install -r requirements.txt
python python/geohawk_performance.py            # prints results and compares with the published values
python python/geohawk_performance.py --plots    # also writes figures to images/plots/
```
The script reads only a handful of 2D SD 7032 values from the XFLR5 polar (lift slope 0.1045 /deg, zero-lift angle −4.41°, Cl,max 1.462). It reproduces 25 published results (finite-wing lift, drag buildup, range, endurance, ceilings, V–n limits, turn radii, takeoff and landing) with a **maximum deviation of 0.05%**.

**MATLAB**
`matlab/geohawk_final_analysis.m` also needs `alphavalues.txt`, `clvalues.txt` and `cdvalues.txt` (XFLR5 polar exports for the SD 7032 at Re ≈ 4.3 × 10⁵), which are not included. The script was transcribed from the report appendix and has not been re-run for this repository.

## Assumptions, limitations and open items
- **Theory only.** Ideal conditions, no wind, standard atmosphere, steady level cruise with no turns. CFD, FEA and wind tunnel testing are still to do.
- **Inflated ceilings.** The 10.6 km service ceiling is well above the 5–7 km typical for small fixed-wing UAVs, and ignores visual line of sight and radio range.
- **Fleet size.** The final report gives 13 UAVs. Earlier progress reports (Parts E–G) gave 15, which matches a model that also includes a 40 W avionics and LiDAR electrical load; with that load, endurance drops to about 4.9 h and coverage to about 14 mi² per sortie. Treat 13 as the ideal case and 15 as the conservative case.
- **Battery mass.** The Part G mass budget counts the battery at 4.6 kg (total 16.826 kg, used for all performance numbers); the datasheet value in the trade study is 4.7 kg (total 16.926 kg).
- **Power available.** The final script sizes available power from a single motor's maximum current (about 1.13 kW); Part E used both motors (about 2.25 kW). The ceilings depend on this choice.
- **Takeoff goal.** Part G quotes a 250 ft takeoff goal; the final report uses 220 ft.
- **Renders** show the airframe only; the wing-mounted motors are not modeled.

## Next steps
Close the takeoff and landing gap (thrust, wing loading or gear), verify lift and drag with CFD, check structures with FEA, validate with wind tunnel tests, and move into the preliminary design phase.

## Credits
Developed by Group 9 (ASCENDE) for AERE 2610 / ENGL 3140, Iowa State University College of Engineering. Key references: FAA 14 CFR Part 107; Delair DT26 datasheets; RIEGL miniVUX-3UAV datasheet; T-Motor fixed-wing UAV propulsion data; Majka, "Flight Loads of Mini UAV" (2013). The full list is in the final report.

