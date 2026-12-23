EE4204 - Self-contained Simulink models (no .m files needed after building)
==========================================================================
STEP 1 (once):  open MATLAB in this folder and run   build_all_models
                It creates 3 .slx files. Everything they need is stored INSIDE them:
                - block code (MATLAB Function blocks)
                - parameters (Model Workspace of each model)
                - sunlight, load and scenario data (calculated inside blocks)
                - design calculations and daily energy (Display blocks)
                - result plots + summaries (StopFcn callback, run automatically)
STEP 2:         copy the 3 .slx files to a new empty folder, open each and press Run,
                to prove they work on their own. Submit only the .slx files.

Solar_OffGrid_24h.slx      Double-click "Scenario (1-4)": 1 sunny, 2 rainy, 3 battery nearly full,
                           4 partial shading. Run. Time axis is in hours (0-24).
                           Displays: design calculations (from bills + appliances) and daily energy.
Inverter_SPWM_Check.slx    Run: 230 V waveform figure + THD in the Command Window.
PV_Shading_Analysis.slx    Run: P-V curves under shading; displays show maximum power and its voltage.

To change bills or appliances: double-click the "Monthly bills (kWh)" and "Appliances" constant blocks.
To change other parameters: Modeling > Model Explorer > (model) > Model Workspace.

Expected results: scenario 1: PV 8.02 kWh, load 6.01 kWh fully supplied, SOC 50 -> 33 -> 83.5 -> 58 %
                  scenario 2: PV 2.27 kWh, load cut at 20 % SOC (4.62 of 6.01 kWh supplied)
                  scenario 3: SOC limited to 95 %, 2.55 kWh PV curtailed
                  scenario 4: PV 4.96 kWh, SOC ends 29.7 %
                  inverter: 230.0 V rms, 9.56 A, THD 0.73 %
                  shading: 1574 W @145 V, 1007 W @148.6 V, 774 W @71.4 V (G2 = 250 and 100)
