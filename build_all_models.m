%% build_all_models.m  -  RUN ONCE to create three self-contained Simulink models
%   Solar_OffGrid_24h.slx       whole system for one day + design calculations + daily energy meter
%   Inverter_SPWM_Check.slx     switching inverter waveform and THD
%   PV_Shading_Analysis.slx     P-V curves under partial shading
% After this, the .slx files need NO .m files: parameters, block code and plotting
% are all stored inside each model. You can delete this folder's .m files.
here = fileparts(mfilename('fullpath'));  cd(here);
bd = fullfile(here, 'blocks');  cb = fullfile(here, 'callbacks');
paramCode = fileread(fullfile(here, 'model_params.m'));

%% =============== MODEL 1: 24-hour off-grid solar system ===============
mdl = 'Solar_OffGrid_24h';
newModel(mdl, here, paramCode, fileread(fullfile(cb, 'stop_24h.m')));
set_param(mdl, 'SolverType', 'Fixed-step', 'Solver', 'FixedStepDiscrete', ...
          'FixedStep', '10/3600', 'StopTime', '24');          % model time unit = hours

% ---- inputs ----
add_block('simulink/Sources/Digital Clock', [mdl '/Time of day (h)'], 'SampleTime', '10/3600', 'Position', [40 150 100 180]);
add_block('simulink/Sources/Constant', [mdl '/Scenario (1-4)'], 'Value', '1', 'Position', [40 60 100 90]);
add_block('simulink/Sources/Constant', [mdl '/Monthly bills (kWh)'], 'Value', '[168 175 182 171 190 184]', 'Position', [40 760 220 790]);
add_block('simulink/Sources/Constant', [mdl '/Appliances [W, qty, h per day, on at peak]'], 'Value', ...
    '[9 8 5 1; 60 3 8 1; 150 1 9.6 1; 100 1 4 1; 700 1 0.75 0; 1000 1 0.3 1; 750 1 0.5 1; 500 1 0.5 0; 100 1 5 0; 15 1 24 1]', ...
    'Position', [40 840 220 870]);
addMF(mdl, 'Sunlight profile', fullfile(bd, 'sun_profile.m'),   [190 50 310 130]);
addMF(mdl, 'House load demand', fullfile(bd, 'load_profile.m'), [190 280 310 330]);
w(mdl, 'Time of day (h)/1', 'Sunlight profile/1', 'hour');
w(mdl, 'Scenario (1-4)/1', 'Sunlight profile/2', 'scenario');
w(mdl, 'Time of day (h)/1', 'House load demand/1', '');

% ---- the solar system ----
addMF(mdl, 'MPPT (P&O)',                fullfile(bd, 'mppt_po.m'),           [380 160 480 210]);
addMF(mdl, 'Solar PV Array 1.8 kWp',    fullfile(bd, 'pv_array.m'),          [540 40 660 160]);
addMF(mdl, 'Inverter 3 kVA',            fullfile(bd, 'inverter.m'),          [540 270 660 360]);
addMF(mdl, 'MPPT Charge Controller',    fullfile(bd, 'charge_controller.m'), [760 100 900 220]);
addMF(mdl, 'Battery 48V 200Ah LiFePO4', fullfile(bd, 'battery.m'),           [980 120 1100 220]);
add_block('simulink/Discrete/Unit Delay', [mdl '/Ppv measured'], 'InitialCondition', '0',   'Position', [720 10 750 40], 'Orientation', 'left');
add_block('simulink/Discrete/Unit Delay', [mdl '/SOC measured'], 'InitialCondition', '0.5', 'Position', [1140 400 1170 430], 'Orientation', 'left');

w(mdl, 'Sunlight profile/1', 'Solar PV Array 1.8 kWp/1', 'G1');
w(mdl, 'Sunlight profile/2', 'Solar PV Array 1.8 kWp/2', 'G2');
w(mdl, 'MPPT (P&O)/1', 'Solar PV Array 1.8 kWp/3', 'Vpv_ref');
w(mdl, 'Solar PV Array 1.8 kWp/2', 'Ppv measured/1', 'Ppv');
w(mdl, 'Ppv measured/1', 'MPPT (P&O)/1', '');
w(mdl, 'House load demand/1', 'Inverter 3 kVA/1', 'P_load');
w(mdl, 'SOC measured/1', 'Inverter 3 kVA/2', 'SOC');
w(mdl, 'Solar PV Array 1.8 kWp/2', 'MPPT Charge Controller/1', '');
w(mdl, 'Inverter 3 kVA/2', 'MPPT Charge Controller/2', 'P_inv_dc');
w(mdl, 'SOC measured/1', 'MPPT Charge Controller/3', '');
w(mdl, 'MPPT Charge Controller/1', 'Battery 48V 200Ah LiFePO4/1', 'P_bat');
w(mdl, 'Scenario (1-4)/1', 'Battery 48V 200Ah LiFePO4/2', '');
w(mdl, 'Battery 48V 200Ah LiFePO4/1', 'SOC measured/1', '');

% ---- results scope: 4 graphs ----
add_block('simulink/Signal Routing/Mux', [mdl '/Mux sun'],   'Inputs', '2', 'Position', [1260 40 1265 90]);
add_block('simulink/Signal Routing/Mux', [mdl '/Mux power'], 'Inputs', '4', 'Position', [1260 110 1265 200]);
add_block('simulink/Signal Routing/Mux', [mdl '/Mux SOC'],   'Inputs', '2', 'Position', [1260 290 1265 340]);
add_block('simulink/Math Operations/Gain', [mdl '/SOC %'],     'Gain', '100', 'Position', [1200 285 1230 305]);
add_block('simulink/Math Operations/Gain', [mdl '/Load on x100'], 'Gain', '100', 'Position', [1200 320 1230 340]);
w(mdl, 'Sunlight profile/1', 'Mux sun/1', '');  w(mdl, 'Sunlight profile/2', 'Mux sun/2', '');
w(mdl, 'Solar PV Array 1.8 kWp/2', 'Mux power/1', '');
w(mdl, 'MPPT Charge Controller/2', 'Mux power/2', 'Ppv_used');
w(mdl, 'House load demand/1', 'Mux power/3', '');
w(mdl, 'Inverter 3 kVA/1', 'Mux power/4', 'P_ac');
w(mdl, 'Battery 48V 200Ah LiFePO4/1', 'SOC %/1', '');  w(mdl, 'Inverter 3 kVA/4', 'Load on x100/1', 'load_on');
w(mdl, 'SOC %/1', 'Mux SOC/1', '');  w(mdl, 'Load on x100/1', 'Mux SOC/2', '');
addScope(mdl, 'Scope - Results', 4, [1320 100 1370 280], ...
    {'Sunlight G1, G2 (W/m^2)', 'PV available, PV used, load demand, load supplied (W)', 'Battery power (W): + charging, - discharging', 'Battery SOC and load connected (%)'});
w(mdl, 'Mux sun/1', 'Scope - Results/1', '');  w(mdl, 'Mux power/1', 'Scope - Results/2', '');
w(mdl, 'MPPT Charge Controller/1', 'Scope - Results/3', '');  w(mdl, 'Mux SOC/1', 'Scope - Results/4', '');
addScope(mdl, 'Scope - PV and Battery details', 3, [1320 380 1370 470], ...
    {'PV voltage set by MPPT (V)', 'PV current (A)', 'Battery voltage (V)'});
w(mdl, 'MPPT (P&O)/1', 'Scope - PV and Battery details/1', '');
w(mdl, 'Solar PV Array 1.8 kWp/1', 'Scope - PV and Battery details/2', 'Ipv');
w(mdl, 'Battery 48V 200Ah LiFePO4/2', 'Scope - PV and Battery details/3', 'V_bat');
add_block('simulink/Sinks/Terminator', [mdl '/T1'], 'Position', [1140 210 1155 225]);
add_block('simulink/Sinks/Terminator', [mdl '/T2'], 'Position', [920 230 935 245]);
add_block('simulink/Sinks/Terminator', [mdl '/T3'], 'Position', [700 330 715 345]);
w(mdl, 'Battery 48V 200Ah LiFePO4/3', 'T1/1', 'I_bat');
w(mdl, 'MPPT Charge Controller/3', 'T2/1', 'curtail');
w(mdl, 'Inverter 3 kVA/3', 'T3/1', 'I_ac');

% ---- daily energy meter with displays ----
addMF(mdl, 'Daily Energy Meter', fullfile(bd, 'energy_meter.m'), [760 470 900 640]);
w(mdl, 'Solar PV Array 1.8 kWp/2', 'Daily Energy Meter/1', '');
w(mdl, 'MPPT Charge Controller/2', 'Daily Energy Meter/2', '');
w(mdl, 'House load demand/1', 'Daily Energy Meter/3', '');
w(mdl, 'Inverter 3 kVA/1', 'Daily Energy Meter/4', '');
w(mdl, 'Battery 48V 200Ah LiFePO4/1', 'Daily Energy Meter/5', '');
dn = {'PV energy available (kWh)', 'PV energy used (kWh)', 'Load demand (kWh)', 'Load supplied (kWh)', ...
      'Battery SOC min (%)', 'Battery SOC max (%)', 'Battery SOC end (%)'};
for k = 1:7
    y = 460 + (k-1)*30;
    add_block('simulink/Sinks/Display', [mdl '/' dn{k}], 'Position', [980 y 1080 y+22]);
    w(mdl, sprintf('Daily Energy Meter/%d', k), [dn{k} '/1'], '');
end

% ---- design calculations with displays ----
addMF(mdl, 'Design Calculations', fullfile(bd, 'design_calc.m'), [300 740 440 900]);
w(mdl, 'Monthly bills (kWh)/1', 'Design Calculations/1', '');
w(mdl, 'Appliances [W, qty, h per day, on at peak]/1', 'Design Calculations/2', '');
dn = {'Daily energy from bills (kWh)', 'Daily energy from survey (kWh)', 'Peak load (W)', 'PV array (kWp)', ...
      'Number of 450 W modules', 'Battery energy needed (kWh)', 'Battery capacity needed (Ah)', ...
      'Inverter needed (kW)', 'Charge controller current (A)'};
for k = 1:9
    y = 700 + (k-1)*28;
    add_block('simulink/Sinks/Display', [mdl '/' dn{k}], 'Position', [520 y 620 y+22]);
    w(mdl, sprintf('Design Calculations/%d', k), [dn{k} '/1'], '');
end

% ---- data for the result figure (used by the StopFcn callback) ----
add_block('simulink/Signal Routing/Mux', [mdl '/Mux log'], 'Inputs', '10', 'Position', [1260 560 1265 760]);
add_block('simulink/Sinks/To Workspace', [mdl '/To Workspace'], 'VariableName', 'simlog', ...
          'SaveFormat', 'Structure With Time', 'Position', [1310 645 1390 675]);
w(mdl, 'Mux log/1', 'To Workspace/1', '');
src = {'Sunlight profile/1', 'Sunlight profile/2', 'House load demand/1', 'MPPT (P&O)/1', 'Solar PV Array 1.8 kWp/2', ...
       'MPPT Charge Controller/2', 'Inverter 3 kVA/1', 'MPPT Charge Controller/1', 'Battery 48V 200Ah LiFePO4/1', 'Inverter 3 kVA/4'};
for k = 1:numel(src), w(mdl, src{k}, sprintf('Mux log/%d', k), ''); end

note(mdl, [40 960], sprintf(['HOW TO USE: double-click "Scenario (1-4)" and enter 1 = sunny day, 2 = rainy day, 3 = battery nearly full, 4 = partial shading. Press Run.\n' ...
    'Time is in HOURS (0-24). The result figure and the daily energy summary appear automatically when the run ends.\n' ...
    'Parameters: Modeling > Model Explorer > Solar_OffGrid_24h > Model Workspace.']));
save_system(mdl, fullfile(here, [mdl '.slx']));

%% =============== MODEL 2: SPWM inverter ===============
mdl2 = 'Inverter_SPWM_Check';
newModel(mdl2, here, paramCode, fileread(fullfile(cb, 'stop_inverter.m')));
set_param(mdl2, 'SolverType', 'Fixed-step', 'Solver', 'FixedStepDiscrete', 'FixedStep', '1e-6', 'StopTime', '0.1');
add_block('simulink/Sources/Digital Clock', [mdl2 '/Clock'], 'SampleTime', '1e-6', 'Position', [40 70 90 100]);
addMF(mdl2, 'Full-Bridge SPWM Inverter + LC Filter + Load', fullfile(bd, 'spwm_inverter.m'), [160 40 340 140]);
w(mdl2, 'Clock/1', 'Full-Bridge SPWM Inverter + LC Filter + Load/1', 't');
addScope(mdl2, 'Scope - AC output', 2, [450 40 490 140], {'Output voltage V_ac and reference (V)', 'Load current I_ac (A)'});
add_block('simulink/Signal Routing/Mux', [mdl2 '/Mux V'], 'Inputs', '2', 'Position', [400 40 405 90]);
w(mdl2, 'Full-Bridge SPWM Inverter + LC Filter + Load/1', 'Mux V/1', 'V_ac');
w(mdl2, 'Full-Bridge SPWM Inverter + LC Filter + Load/3', 'Mux V/2', 'V_ref');
w(mdl2, 'Mux V/1', 'Scope - AC output/1', '');
w(mdl2, 'Full-Bridge SPWM Inverter + LC Filter + Load/2', 'Scope - AC output/2', 'I_ac');
add_block('simulink/Signal Routing/Mux', [mdl2 '/Mux log'], 'Inputs', '3', 'Position', [450 190 455 250]);
add_block('simulink/Sinks/To Workspace', [mdl2 '/To Workspace'], 'VariableName', 'invlog', ...
          'SaveFormat', 'Structure With Time', 'Position', [510 205 590 235]);
for k = 1:3, w(mdl2, sprintf('Full-Bridge SPWM Inverter + LC Filter + Load/%d', k), sprintf('Mux log/%d', k), ''); end
w(mdl2, 'Mux log/1', 'To Workspace/1', '');
note(mdl2, [40 300], sprintf(['400 V DC -> full bridge, unipolar SPWM 10 kHz -> LC filter 3 mH / 10 uF -> 2.2 kW load. 1 us step, 0.1 s.\n' ...
    'Press Run: the waveform figure and the THD appear automatically.']));
save_system(mdl2, fullfile(here, [mdl2 '.slx']));

%% =============== MODEL 3: PV shading analysis ===============
mdl3 = 'PV_Shading_Analysis';
newModel(mdl3, here, paramCode, fileread(fullfile(cb, 'stop_pv.m')));
set_param(mdl3, 'SolverType', 'Fixed-step', 'Solver', 'FixedStepDiscrete', 'FixedStep', '1e-3', 'StopTime', '1');
add_block('simulink/Sources/Digital Clock', [mdl3 '/Clock'], 'SampleTime', '1e-3', 'Position', [30 200 80 230]);
add_block('simulink/Math Operations/Gain', [mdl3 '/Voltage sweep 0-200 V'], 'Gain', '200', 'Position', [120 200 170 230]);
w(mdl3, 'Clock/1', 'Voltage sweep 0-200 V/1', '');
add_block('simulink/Sources/Constant', [mdl3 '/G1 modules 1-2 (W per m2)'], 'Value', '1000', 'Position', [30 60 90 90]);
G2 = [1000 600 250 100];
add_block('simulink/Signal Routing/Mux', [mdl3 '/Mux P'], 'Inputs', '4', 'Position', [560 60 565 380]);
for k = 1:4
    y = 30 + (k-1)*95;
    cn = sprintf('G2 = %d W per m2', G2(k));  pn = sprintf('PV array, modules 3-4 at %d W per m2', G2(k));
    add_block('simulink/Sources/Constant', [mdl3 '/' cn], 'Value', num2str(G2(k)), 'Position', [230 y+30 290 y+55]);
    addMF(mdl3, pn, fullfile(bd, 'pv_array.m'), [340 y 470 y+80]);
    w(mdl3, 'G1 modules 1-2 (W per m2)/1', [pn '/1'], '');
    w(mdl3, [cn '/1'], [pn '/2'], '');
    w(mdl3, 'Voltage sweep 0-200 V/1', [pn '/3'], '');
    w(mdl3, [pn '/2'], sprintf('Mux P/%d', k), '');
    add_block('simulink/Sinks/Terminator', [mdl3 sprintf('/T%d', k)], 'Position', [500 y+15 515 y+30]);
    w(mdl3, [pn '/1'], sprintf('T%d/1', k), '');
end
addMF(mdl3, 'Maximum Power Finder', fullfile(bd, 'mpp_finder.m'), [640 150 760 240]);
w(mdl3, 'Voltage sweep 0-200 V/1', 'Maximum Power Finder/1', 'V');
w(mdl3, 'Mux P/1', 'Maximum Power Finder/2', 'P');
add_block('simulink/Sinks/Display', [mdl3 '/Maximum power (W)'], 'Position', [820 140 920 200]);
add_block('simulink/Sinks/Display', [mdl3 '/Voltage at maximum power (V)'], 'Position', [820 230 920 290]);
w(mdl3, 'Maximum Power Finder/1', 'Maximum power (W)/1', '');
w(mdl3, 'Maximum Power Finder/2', 'Voltage at maximum power (V)/1', '');
addScope(mdl3, 'Scope - Power vs time (V = 200 x time)', 1, [640 300 690 350], {'PV power (W)'});
w(mdl3, 'Mux P/1', 'Scope - Power vs time (V = 200 x time)/1', '');
add_block('simulink/Signal Routing/Mux', [mdl3 '/Mux log'], 'Inputs', '2', 'Position', [640 400 645 450]);
add_block('simulink/Sinks/To Workspace', [mdl3 '/To Workspace'], 'VariableName', 'pvlog', ...
          'SaveFormat', 'Structure With Time', 'Position', [700 410 780 440]);
w(mdl3, 'Voltage sweep 0-200 V/1', 'Mux log/1', '');
w(mdl3, 'Mux P/1', 'Mux log/2', '');
w(mdl3, 'Mux log/1', 'To Workspace/1', '');
note(mdl3, [30 470], sprintf(['The array voltage is swept from 0 to 200 V. Modules 1-2 get 1000 W/m2, modules 3-4 are shaded (1000, 600, 250, 100 W/m2).\n' ...
    'The displays show the maximum power of each case; the P-V figure appears automatically when the run ends.']));
save_system(mdl3, fullfile(here, [mdl3 '.slx']));

fprintf('\nDone. Three self-contained models created:\n  Solar_OffGrid_24h.slx\n  Inverter_SPWM_Check.slx\n  PV_Shading_Analysis.slx\nOpen one and press Run.\n');

%% ---------------- helper functions ----------------
function newModel(mdl, here, paramCode, stopCode)
if bdIsLoaded(mdl), close_system(mdl, 0); end
f = fullfile(here, [mdl '.slx']);
if exist(f, 'file'), delete(f); end
new_system(mdl);  open_system(mdl);
mws = get_param(mdl, 'ModelWorkspace');           % parameters stored INSIDE the model
try
    mws.DataSource = 'MATLAB Code';
    mws.MATLABCode = paramCode;
    mws.reload;
catch
    eval(paramCode);  mws.assignin('P', P);        % older MATLAB: store the values
end
set_param(mdl, 'StopFcn', stopCode);              % plotting code stored INSIDE the model
try set_param(mdl, 'ReturnWorkspaceOutputs', 'off'); catch, end
end

function addMF(mdl, name, file, pos)
blk = [mdl '/' name];
add_block('simulink/User-Defined Functions/MATLAB Function', blk, 'Position', pos);
rt = sfroot;
m  = rt.find('-isa', 'Simulink.BlockDiagram', 'Name', mdl);
ch = m.find('-isa', 'Stateflow.EMChart', 'Path', blk);
ch.Script = fileread(file);
d = ch.find('-isa', 'Stateflow.Data', 'Name', 'P');   % P = parameter, not a port
d.Scope = 'Parameter';
end

function addScope(mdl, name, n, pos, titles)
blk = [mdl '/' name];
add_block('simulink/Sinks/Scope', blk, 'Position', pos);
set_param(blk, 'NumInputPorts', num2str(n));
try set_param(blk, 'LimitDataPoints', 'off'); catch, end
try
    cfg = get_param(blk, 'ScopeConfiguration');
    cfg.LayoutDimensions = [n 1];                   % one graph per input
    for k = 1:n
        cfg.ActiveDisplay = k;
        cfg.Title = titles{k};
        cfg.ShowLegend = true;
    end
catch
end
end

function note(mdl, xy, txt)
try
    a = Simulink.Annotation([mdl '/' 'Note']);
    a.Text = txt;
    a.Position = [xy(1) xy(2) xy(1)+900 xy(2)+60];
catch
end
end

function w(mdl, src, dst, label)
try
    h = add_line(mdl, src, dst, 'autorouting', 'on');
catch
    h = add_line(mdl, src, dst);
end
if ~isempty(label), set_param(h, 'Name', label); end
end
