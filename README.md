# Off-Grid Household Solar PV System – MATLAB Simulink (EE4204)

MATLAB Simulink models of a 1.8 kWp off-grid solar PV system for a Sri Lankan household that uses 5.94 kWh per day with a 2267 W peak load.

## Repository structure

```
.
├── README.md
├── Solar_OffGrid_24h.slx       # Model 1 – complete off-grid system over 24 hours
├── Inverter_SPWM_Check.slx     # Model 2 – SPWM full-bridge inverter waveform and THD
└── PV_Shading_Analysis.slx     # Model 3 – PV array P-V curves under partial shading
```

There are only three files of code: the three `.slx` models. Each model is self-contained (block code in MATLAB Function blocks, parameters in the Model Workspace, plots in the StopFcn callback).

---

## System architecture

The physical system has six parts connected in this order. Power flows from left to right.

| # | Component | Rating | Connects to | Signal on the link |
|---|---|---|---|---|
| 1 | Sunlight | 850 W/m² peak | PV Array | Irradiance G1, G2 |
| 2 | PV Array | 4 × 450 W in series, 1.8 kWp | MPPT Charge Controller | about 146 V DC |
| 3 | MPPT Charge Controller | Buck converter, P&O MPPT, 60 A | 48 V DC Bus | 51.2 V DC |
| 4 | 48 V DC Bus | Common battery terminals | Battery (two-way), Inverter | 48 V DC |
| 5 | Battery | 48 V 200 Ah LiFePO4, 10.24 kWh, BMS | 48 V DC Bus (two-way) | Charge / discharge |
| 6 | Inverter | 3 kVA, 48→400 V DC-DC, H-bridge SPWM, LC filter | House Loads | 230 V, 50 Hz AC |
| 7 | House Loads | 5.94 kWh/day, 2267 W peak | – | – |

Power balance at the DC bus: **Battery power = Charge controller output − Inverter input** (positive = charging, negative = discharging).

```mermaid
flowchart LR
    SUN([Sunlight G1, G2]) --> PV[PV Array 1.8 kWp]
    PV -->|146 V DC| CC[MPPT Charge Controller]
    CC -->|51.2 V DC| BUS((48 V DC Bus))
    BUS <-->|charge / discharge| BAT[Battery 48 V 200 Ah]
    BUS -->|48 V DC| INV[Inverter 3 kVA]
    INV -->|230 V 50 Hz| LOAD[House Loads]
```

---

## Model 1 – `Solar_OffGrid_24h.slx`

Simulates one full day (0 to 24 hours, 10 s step). It contains exactly these blocks in four groups.

### Group A – Inputs (file: Solar_OffGrid_24h.slx)
- **Time of day (h)** – Digital Clock
- **Scenario (1-4)** – Constant: 1 sunny, 2 rainy, 3 battery nearly full, 4 partial shading
- **Monthly bills (kWh)** – Constant
- **Appliances table** – Constant

### Group B – Profiles (file: Solar_OffGrid_24h.slx)
- **Sunlight profile** – gives G1 and G2
- **House load demand** – gives P_load

### Group C – Power system (file: Solar_OffGrid_24h.slx)
- **MPPT (P&O)** – gives the PV voltage reference Vpv_ref
- **Solar PV Array 1.8 kWp** – gives PV current Ipv and power Ppv
- **Ppv measured (1/z)** – one-step delay of Ppv
- **MPPT Charge Controller** – gives battery power P_bat
- **Battery 48V 200Ah LiFePO4** – gives SOC, battery voltage and current
- **SOC measured (1/z)** – one-step delay of SOC
- **Inverter 3 kVA** – gives AC power P_ac and DC input power P_inv_dc; cuts the load at 20 % SOC

### Group D – Results (file: Solar_OffGrid_24h.slx)
- **Design Calculations** – sizing shown on Display blocks
- **Daily Energy Meter** – daily kWh and SOC shown on Display blocks
- **Scopes** – Results scope and PV/Battery details scope

### Connections in Model 1 (every arrow)

| From | To | Signal |
|---|---|---|
| Time of day (h) | Sunlight profile | hour |
| Scenario (1-4) | Sunlight profile | scenario |
| Time of day (h) | House load demand | hour |
| Sunlight profile | Solar PV Array | G1, G2 |
| MPPT (P&O) | Solar PV Array | Vpv_ref |
| Solar PV Array | Ppv measured (1/z) | Ppv |
| Ppv measured (1/z) | MPPT (P&O) | Ppv of previous step |
| Solar PV Array | MPPT Charge Controller | Ppv |
| House load demand | Inverter 3 kVA | P_load |
| Inverter 3 kVA | MPPT Charge Controller | P_inv_dc |
| MPPT Charge Controller | Battery | P_bat |
| Scenario (1-4) | Battery | start SOC |
| Battery | SOC measured (1/z) | SOC |
| SOC measured (1/z) | Inverter 3 kVA | SOC |
| SOC measured (1/z) | MPPT Charge Controller | SOC |
| Monthly bills, Appliances table | Design Calculations | bill and appliance data |
| PV Array, Charge Controller, Inverter, Battery | Daily Energy Meter | power and SOC |
| Power system signals | Scopes | all signals |

```mermaid
flowchart TB
    subgraph Inputs
        CLK[Time of day h]
        SCN[Scenario 1-4]
        BILL[Monthly bills]
        APP[Appliances table]
    end
    subgraph Profiles
        SUNP[Sunlight profile]
        LOADP[House load demand]
    end
    subgraph Power_system[Power system]
        MPPT[MPPT P&O]
        PV[Solar PV Array 1.8 kWp]
        D1[[Ppv measured 1/z]]
        CC[MPPT Charge Controller]
        BAT[Battery 48 V 200 Ah]
        D2[[SOC measured 1/z]]
        INV[Inverter 3 kVA]
    end
    subgraph Results
        DES[Design Calculations]
        MTR[Daily Energy Meter]
        SC[Scopes]
    end
    CLK --> SUNP
    SCN --> SUNP
    CLK --> LOADP
    SUNP -->|G1, G2| PV
    MPPT -->|Vpv_ref| PV
    PV -->|Ppv| D1 --> MPPT
    PV -->|Ppv| CC
    LOADP -->|P_load| INV
    INV -->|P_inv_dc| CC
    CC -->|P_bat| BAT
    SCN -.->|start SOC| BAT
    BAT -->|SOC| D2
    D2 --> INV
    D2 --> CC
    BILL --> DES
    APP --> DES
    Power_system -.-> MTR
    Power_system -.-> SC
```

---

## Model 2 – `Inverter_SPWM_Check.slx`

Checks the inverter waveform for 0.1 s with a 1 µs step at a 2.2 kW load. It contains exactly these blocks, connected in a straight line:

**Clock → Full-Bridge SPWM Inverter + LC Filter + Load → Scope – AC output**

Inside the inverter block, the stages are:

**Sine reference 325 V peak → Unipolar SPWM (10 kHz carrier, m = 0.81) → H-bridge (400 V DC) → LC filter (3 mH, 10 µF) → 24 Ω load**

Result: 230.0 V rms, 9.56 A rms, THD 0.73 %.

```mermaid
flowchart LR
    CLK[Clock] --> REF[Sine reference 325 V]
    REF --> PWM[Unipolar SPWM 10 kHz]
    PWM --> HB[H-bridge 400 V DC]
    HB --> LC[LC filter 3 mH / 10 uF]
    LC --> LOAD[2.2 kW load]
    LOAD --> SC[Scope AC output]
```

---

## Model 3 – `PV_Shading_Analysis.slx`

Sweeps the PV array voltage from 0 to 200 V in 1 s (1 ms step). It contains exactly these blocks:

**Clock → Voltage sweep (×200) → four PV array blocks → Mux → Maximum Power Finder → two Display blocks**

The four PV array blocks are identical except for the shading: modules 1–2 are at 1000 W/m², and modules 3–4 are at 1000, 600, 250 or 100 W/m².

Result: maximum power 1574 W, 1007 W, 774 W and 774 W.

```mermaid
flowchart LR
    CLK[Clock] --> SWP[Voltage sweep 0-200 V]
    SWP --> PV1[PV array, shade 1000]
    SWP --> PV2[PV array, shade 600]
    SWP --> PV3[PV array, shade 250]
    SWP --> PV4[PV array, shade 100]
    PV1 --> MUX[Mux]
    PV2 --> MUX
    PV3 --> MUX
    PV4 --> MUX
    MUX --> MPF[Maximum Power Finder]
    MPF --> DISP[Displays: max power and voltage]
```

---

## Diagram instructions

When drawing an architecture diagram of this repository:

- Draw the **System architecture** chain first: Sunlight → PV Array → MPPT Charge Controller → 48 V DC Bus ↔ Battery, 48 V DC Bus → Inverter → House Loads.
- Then draw the three models as three separate groups, each linked to its own `.slx` file. Use only the block names and connections listed above. Do not invent other components.
- Label the arrows with the signal names given in the connection tables.
