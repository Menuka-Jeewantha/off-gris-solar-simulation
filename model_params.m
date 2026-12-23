% ===== Parameters of the off-grid solar PV system (stored inside the model) =====
% Edit here: Simulink > Modeling > Model Explorer > Model Workspace
P.Ts = 10;                                  % time step (s)
% --- design inputs used by the Design Calculations block ---
P.PSH = 4.8;  P.eta_sys = 0.75;  P.P_mod = 450;              % peak sun hours, PV derating, module W
P.autonomy = 1;  P.DoD = 0.8;  P.eta_inv_d = 0.92;  P.eta_bat_d = 0.95;  P.Vbat_nom = 51.2;
% --- PV module 450 W (Voc 49.5 V, Isc 11.6 A, Vmp 41.5 V, Imp 10.85 A), 4 in series ---
P.pv_Voc = 49.5;  P.pv_Isc = 11.6;  P.pv_Ncell = 72;
P.pv_n = 1.545;   P.pv_Rs = 0.0159;         % fitted to the datasheet MPP
P.pv_alpha = 0.0005;  P.pv_beta = -0.0028;  % temperature coefficients (1/degC)
P.pv_Vf = 0.6;                              % bypass diode drop (V)
P.Ta = 30;  P.NOCT = 45;                    % air temperature, NOCT (degC)
% --- MPPT (Perturb & Observe) ---
P.Vref0 = 150;  P.dV = 1;  P.Vmin = 20;  P.Vmax = 200;
% --- charge controller, battery, inverter ---
P.eta_cc = 0.97;
P.bat_Wh = 10240;  P.bat_R = 0.02;  P.eta_bat = 0.97;
P.bat_socTab = [0 0.10 0.20 0.50 0.90 1.00];
P.bat_ocvTab = [44.8 49.6 51.2 52.2 53.6 54.4];
P.Pbat_max = 5000;
P.SOC_max = 0.95;  P.SOC_min = 0.20;  P.SOC_reconnect = 0.30;
P.SOC0 = [0.50 0.50 0.85 0.50];             % start SOC for scenarios 1, 2, 3, 4
P.S_inv = 3000;  P.Vac = 230;  P.inv_P0 = 25;  P.inv_k = 2e-5;
% --- sunlight ---
P.G_peak = 850;  P.shade = 0.25;  P.shade_start = 12;  P.shade_end = 17;
% --- house load: hourly base load (W) and heavy appliances [start min, end min, W] ---
P.base_load = [90 90 90 90 90 150 200 170 150 120 120 150 180 150 120 120 150 200 320 350 290 230 150 110];
P.events = [390 408 1000;     % iron 06:30-06:48
            420 450  750;     % water pump 07:00-07:30
            540 570  500;     % washing machine 09:00-09:30
            690 735  700;     % rice cooker 11:30-12:15
           1020 1050 750;     % water pump 17:00-17:30
           1140 1158 1000];   % iron 19:00-19:18
% --- SPWM inverter model ---
P.inv_Ts = 1e-6;  P.Vdc = 400;  P.fc = 10e3;
P.Lf = 3e-3;  P.rLf = 0.1;  P.Cf = 10e-6;  P.Pload_test = 2200;
