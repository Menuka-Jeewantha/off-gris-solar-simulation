# EE4204 Off-Grid Household Solar PV System – Simulink Models

Three self-contained MATLAB Simulink models of a 1.8 kWp off-grid solar PV system for a Sri Lankan household (5.94 kWh/day, 2267 W peak load).
Each `.slx` file carries everything it needs: the block code (MATLAB Function blocks), the parameters (Model Workspace) and the result plotting (StopFcn callback). No external `.m` files are required.

```
EE4204_Solar_Simulink/
├── Solar_OffGrid_24h.slx       # Model 1: complete system over 24 hours (4 scenarios)
├── Inverter_SPWM_Check.slx     # Model 2: switching inverter, LC filter, 230 V waveform, THD
└── PV_Shading_Analysis.slx     # Model 3: P-V curves of the PV array under partial shading
```

| Model | Purpose | Solver | Step | Stop time |
|---|---|---|---|---|
| Solar_OffGrid_24h | Energy flow of the whole system for one day | Fixed-step discrete | 10 s (10/3600 h) | 24 (hours) |
| Inverter_SPWM_Check | Switching waveform of the inverter | Fixed-step discrete | 1 µs | 0.1 s |
| PV_Shading_Analysis | PV array behaviour under shading | Fixed-step discrete | 1 ms | 1 s |

---

## System architecture

```mermaid
flowchart LR
    SUN[Sunlight G1, G2] --> PV[PV Array<br/>4 x 450 W, 1.8 kWp]
    PV -->|~146 V DC| CC[MPPT Charge Controller<br/>Buck, P&O, 60 A]
    CC -->|51.2 V DC| BUS((48 V DC bus))
    BUS <-->|charge / discharge| BAT[Battery<br/>48 V 200 Ah LiFePO4]
    BUS -->|48 V DC| INV[Inverter 3 kVA<br/>DC-DC + H-bridge SPWM + LC filter]
    INV -->|230 V 50 Hz| LOAD[House loads<br/>5.94 kWh/day]
```

Power balance at the DC bus at every time step:

```
Battery power = PV power after charge controller − Inverter DC power
(+ = battery charging, − = battery discharging)
```

---

## Model 1 – `Solar_OffGrid_24h.slx`

Simulates one full day (00:00 to 24:00). **The model time unit is hours.** Every block runs once per 10-second step (8640 steps).

### Block diagram

```mermaid
flowchart LR
    subgraph Inputs
        CLK[Time of day h<br/>Digital Clock]
        SCN[Scenario 1-4<br/>Constant]
        BILL[Monthly bills kWh<br/>Constant]
        APP[Appliances table<br/>Constant]
    end

    subgraph Profiles
        SUNP[Sunlight profile]
        LOADP[House load demand]
    end

    subgraph PowerSystem[Power system]
        MPPT[MPPT P&O]
        PV[Solar PV Array 1.8 kWp]
        CC[MPPT Charge Controller]
        BAT[Battery 48V 200Ah LiFePO4]
        INV[Inverter 3 kVA]
        D1[[Ppv measured<br/>Unit Delay]]
        D2[[SOC measured<br/>Unit Delay]]
    end

    subgraph Outputs
        DES[Design Calculations]
        MTR[Daily Energy Meter]
        SC1[Scope - Results]
        SC2[Scope - PV and Battery details]
        LOG[To Workspace simlog]
    end

    CLK --> SUNP
    SCN --> SUNP
    CLK --> LOADP
    SUNP -->|G1, G2| PV
    MPPT -->|Vpv_ref| PV
    PV -->|Ppv| D1 --> MPPT
    PV -->|Ppv| CC
    LOADP -->|P_load| INV
    D2 -->|SOC| INV
    D2 -->|SOC| CC
    INV -->|P_inv_dc| CC
    CC -->|P_bat| BAT
    SCN --> BAT
    BAT -->|SOC| D2

    BILL --> DES
    APP --> DES
    PV --> MTR
    CC --> MTR
    LOADP --> MTR
    INV --> MTR
    BAT --> MTR
    PV --> SC1
    CC --> SC1
    BAT --> SC1
    INV --> SC1
    MPPT --> SC2
    PV --> SC2
    BAT --> SC2
    SC1 -.-> LOG
```

### Blocks

| Block | Type | Inputs | Outputs | Operation |
|---|---|---|---|---|
| Time of day (h) | Digital Clock | – | hour | Simulation time in hours, 0–24 |
| Scenario (1-4) | Constant | – | scenario | 1 sunny, 2 rainy, 3 battery nearly full, 4 partial shading |
| Sunlight profile | MATLAB Function | hour, scenario | G1, G2 (W/m²) | Clear-sky curve `850·sin²(π(h−6)/12)`, 15-minute points joined linearly. Scenario 2 multiplies by a cloud factor (≈ 0.3). Scenario 4 sets G2 = 0.25·G1 from 12:00 to 17:00 |
| House load demand | MATLAB Function | hour | P_load (W) | 24 hourly base-load values plus appliance events (iron 06:30, pump 07:00, washing machine 09:00, rice cooker 11:30, pump 17:00, iron 19:00); ≈ 6.0 kWh/day |
| MPPT (P&O) | MATLAB Function | Ppv (previous step) | Vpv_ref (V) | Perturb and Observe: if power fell, reverse direction; step ±1 V; limits 20–200 V; resets to 150 V at night |
| Solar PV Array 1.8 kWp | MATLAB Function | G1, G2, Vpv | Ipv (A), Ppv (W) | Single-diode model of 4 × 450 W modules in series; cell temperature from NOCT; two module pairs each with a bypass diode; string current found by bisection |
| Inverter 3 kVA | MATLAB Function | P_load, SOC | P_ac, P_dc, I_ac, load_on | Average model, losses 25 W + 2×10⁻⁵·P²; limited to 3 kVA; disconnects at SOC ≤ 20 %, reconnects at SOC ≥ 30 % |
| MPPT Charge Controller | MATLAB Function | Ppv, P_inv_dc, SOC | P_bat, Ppv_used, curtail | `P_bat = 0.97·Ppv − P_inv_dc`; if SOC ≥ 95 % and surplus, `P_bat = 0` and curtail = 1; limited to ±5 kW |
| Battery 48V 200Ah LiFePO4 | MATLAB Function | P_bat, scenario | SOC, V_bat, I_bat | 10.24 kWh; OCV from SOC table (44.8–54.4 V); R = 0.02 Ω; 97 % efficiency; coulomb counting `SOC += η·P_bat·Δt / (3600·10240)` |
| Ppv measured | Unit Delay | Ppv | Ppv (k−1) | One-step measurement delay; breaks the MPPT ↔ PV algebraic loop |
| SOC measured | Unit Delay | SOC | SOC (k−1) | One-step measurement delay; breaks the battery ↔ controller loop |
| Design Calculations | MATLAB Function | bills (1×6), appliances (10×4) | 9 values → Display blocks | Daily energy, survey energy, peak load, PV kWp, number of modules, battery kWh and Ah, inverter kW, controller current |
| Daily Energy Meter | MATLAB Function | Ppv, Ppv_used, P_load, P_ac, SOC | 7 values → Display blocks | Integrates energy (kWh) over the day; records SOC min, max and end (%) |
| Scope – Results | Scope (4 graphs) | Mux signals | – | (1) G1, G2 (2) Ppv, Ppv_used, P_load, P_ac (3) P_bat (4) SOC %, load_on × 100 |
| Scope – PV and Battery details | Scope (3 graphs) | Vpv_ref, Ipv, V_bat | – | MPPT voltage, PV current, battery voltage |
| To Workspace | To Workspace | 10 signals | `simlog` | Data for the end-of-run figure and summary |

### Operation in one time step (every 10 s)

1. The clock gives the time of day; the **Sunlight profile** and **House load demand** blocks give G1, G2 and P_load.
2. **MPPT** reads the PV power of the previous step and sets a new PV voltage reference.
3. The **PV array** calculates current and power at that voltage and sunlight.
4. The **Inverter** reads the load demand and the last SOC, decides whether the load is connected, and gives its DC input power.
5. The **Charge Controller** calculates the battery power from the power balance and applies the 95 % charge limit.
6. The **Battery** updates its SOC, voltage and current.
7. The **Energy Meter** adds this step's energy; the scopes and `simlog` record the signals.

### Control logic (energy management)

```mermaid
flowchart TD
    A[PV power available] --> B{PV > inverter demand?}
    B -- Yes --> C{SOC >= 95 %?}
    C -- No --> D[Charge battery with surplus]
    C -- Yes --> E[Stop charging, curtail PV]
    B -- No --> F[Battery supplies the deficit]
    F --> G{SOC <= 20 %?}
    G -- Yes --> H[Inverter disconnects load]
    G -- No --> I[Load supplied]
    H --> J{SOC >= 30 %?}
    J -- Yes --> I
```

### Stored inside the model

| Item | Location in the .slx |
|---|---|
| Parameters (structure `P`) | Modeling → Model Explorer → Model Workspace |
| Block code | Inside each MATLAB Function block (double-click to open) |
| End-of-run figure and energy summary | Model Properties → Callbacks → StopFcn |
| Bills and appliance data | "Monthly bills (kWh)" and "Appliances" constant blocks |

### Scenario results

| Scenario | PV available | PV used | Load supplied | SOC min / max / end |
|---|---|---|---|---|
| 1 Sunny day | 8.02 kWh | 8.02 kWh | 6.005 of 6.005 kWh | 33.0 / 83.5 / 58.0 % |
| 2 Rainy day | 2.27 kWh | 2.27 kWh | 4.62 of 6.005 kWh (cut-off at 19:00) | 20.0 / 50.0 / 20.0 % |
| 3 Battery nearly full | 8.02 kWh | 5.47 kWh (2.55 kWh curtailed) | 6.005 of 6.005 kWh | 68.0 / 95.0 / 69.6 % |
| 4 Partial shading | 4.96 kWh | 4.96 kWh | 6.005 of 6.005 kWh | 29.7 / 56.5 / 29.7 % |

---

## Model 2 – `Inverter_SPWM_Check.slx`

Zooms into the inverter for 0.1 s (5 cycles of 50 Hz) at the heaviest load of the day (2.2 kW). A 1 µs step is needed to resolve the 10 kHz switching, which is why this is a separate model.

```mermaid
flowchart LR
    CLK[Clock t, 1 us] --> INV[Full-Bridge SPWM Inverter<br/>+ LC Filter + Load]
    INV -->|V_ac| MUX[Mux]
    INV -->|V_ref| MUX
    MUX --> SC[Scope - AC output]
    INV -->|I_ac| SC
    INV --> LOG[To Workspace invlog]
```

| Stage | Operation |
|---|---|
| Reference | `v_ref = 230·√2·sin(2π·50·t)` (325 V peak) |
| Modulation | `m = v_ref / 400 V` (index 0.81) |
| Carrier | 10 kHz triangle, −1 to +1 |
| Unipolar SPWM | Leg A on when `m > carrier`; leg B on when `−m > carrier`; bridge output `u = A − B ∈ {−1, 0, +1}` × 400 V |
| LC filter | `L di/dt = u·Vdc − v_C − r·i` (L = 3 mH, r = 0.1 Ω); `C dv/dt = i − v_C/R` (C = 10 µF) |
| Load | `R = 230² / 2200 = 24 Ω` |
| End of run (StopFcn) | Plots the last 3 cycles; FFT of the voltage gives rms value and THD |

**Result:** 230.0 V rms, 9.56 A rms, THD 0.73 %.

---

## Model 3 – `PV_Shading_Analysis.slx`

Sweeps the array voltage from 0 to 200 V in 1 s and records the power of four shading cases.

```mermaid
flowchart LR
    CLK[Clock 1 ms] --> GAIN[Gain x200<br/>Voltage sweep 0-200 V]
    G1[G1 = 1000 W/m2] --> PV1 & PV2 & PV3 & PV4
    C1[G2 = 1000] --> PV1[PV array<br/>modules 3-4 at 1000]
    C2[G2 = 600] --> PV2[PV array<br/>modules 3-4 at 600]
    C3[G2 = 250] --> PV3[PV array<br/>modules 3-4 at 250]
    C4[G2 = 100] --> PV4[PV array<br/>modules 3-4 at 100]
    GAIN --> PV1 & PV2 & PV3 & PV4
    PV1 & PV2 & PV3 & PV4 -->|Ppv| MUX[Mux P]
    MUX --> MPP[Maximum Power Finder]
    GAIN --> MPP
    MPP --> D1[Display: maximum power W]
    MPP --> D2[Display: voltage at maximum V]
    MUX --> SC[Scope]
    MUX --> LOG[To Workspace pvlog]
```

| Block | Operation |
|---|---|
| Voltage sweep | Clock × 200 gives the array voltage, 0 to 200 V |
| PV array (×4) | Same single-diode model as Model 1; modules 1–2 at 1000 W/m², modules 3–4 at 1000, 600, 250 or 100 W/m² |
| Maximum Power Finder | Keeps the highest power of each curve and the voltage where it occurs |
| End of run (StopFcn) | Plots the four P-V curves and prints the maxima |

**Result:**

| Modules 3–4 irradiance | Maximum power | Voltage |
|---|---|---|
| 1000 W/m² | 1574 W | 145.0 V |
| 600 W/m² | 1007 W | 148.6 V |
| 250 W/m² | 774 W | 71.4 V |
| 100 W/m² | 774 W | 71.4 V |

Under heavy shade the bypass diodes create two peaks; the global maximum moves to about 71 V, where only modules 1–2 produce power. A P&O tracker near 148 V stays on the smaller local peak (seen in Scenario 4 of Model 1).

---

## How to run

1. Open a model in MATLAB/Simulink (no other files needed).
2. Model 1: double-click **Scenario (1-4)**, enter 1–4, press **Run**.
3. Results appear on the scopes and Display blocks; a summary figure and energy totals appear automatically when the run ends.
4. To use other bills or appliances, edit the **Monthly bills (kWh)** and **Appliances** constant blocks.
