
function out = controllers_and_utils(action, varargin)
% CONTROLLERS_AND_UTILS
% Dispatcher file to stay within the 3-file project limit.

switch upper(string(action))
    case "DEFAULT_PARAMS"
        out = default_params();

    case "ENSURE_FOLDERS"
        ensure_folders(varargin{1});
        out = [];

    case "BUILD_EVAL_SCENARIO"
        out = build_eval_scenario(varargin{1}, varargin{2});

    case "BUILD_TRAINING_WINDOW"
        out = build_training_window(varargin{1}, varargin{2});

    case "SIMULATE_CASE"
        out = simulate_case(varargin{1}, varargin{2}, varargin{3}, varargin{4}, varargin{5});

    case "SAVE_RUN_OUTPUTS"
        save_run_outputs(varargin{1}, varargin{2}, varargin{3}, varargin{4}, varargin{5});
        out = [];

    case "METRICS_ROW"
        out = metrics_row(varargin{1}, varargin{2}, varargin{3});

    case "FINALIZE_SUMMARY"
        finalize_summary(varargin{1}, varargin{2});
        out = [];

    case "GENERATE_TEACHER_DATASET"
        out = generate_teacher_dataset(varargin{1}, varargin{2});

    case "MAKE_OBSERVATION"
        out = make_observation(varargin{1}, varargin{2}, varargin{3});

    case "INIT_STATE"
        out = init_state(varargin{1}, varargin{2});

    case "PLANT_STEP"
        out = plant_step(varargin{1}, varargin{2}, varargin{3}, varargin{4}, varargin{5});

    case "TEACHER_POLICY"
        out = teacher_policy(varargin{1}, varargin{2});

    otherwise
        error('controllers_and_utils:UnknownAction', 'Unknown action "%s".', string(action));
end

end

% -------------------------------------------------------------------------
function params = default_params()

params.masterSeed = 1234;
params.caseNames  = {'ELC','SMART','NN'};

% Time
params.dt              = 5;            % seconds
params.eval.nRuns      = 10;
params.eval.hours      = 24;
params.eval.steps      = round(params.eval.hours*3600/params.dt) + 1;
params.train.windowHrs = 2;
params.train.steps     = round(params.train.windowHrs*3600/params.dt) + 1;

% Base operating point
params.f0     = 50;                    % Hz
params.VdcRef = 600;                   % V

% Hydro / plant
params.power.rated = 30e3;             % W
params.hydro.rho   = 1000;             % kg/m^3
params.hydro.g     = 9.81;             % m/s^2
params.hydro.head  = 80;               % m
params.hydro.eta   = 0.78;
params.hydro.Qmin  = 0.05;             % m^3/s
params.hydro.Qmax  = 0.30;             % m^3/s
params.hydro.QbaseNormal = 0.18;
params.hydro.QbaseHigh   = 0.21;
params.hydro.QbaseLow    = 0.12;

% Converters / bus
params.etaRect = 0.97;
params.etaInv  = 0.97;
params.dc.C    = 8e-3;                 % F
params.dc.Rloss = 5e3;                 % Ohm
params.dc.Vmin = 0.80*params.VdcRef;
params.dc.Vmax = 1.20*params.VdcRef;
params.dc.VtripLow  = 0.72*params.VdcRef;
params.dc.VtripHigh = 1.28*params.VdcRef;

% Governor / frequency model
params.gov.minPower = 0.10 * params.power.rated;
params.gov.kFreq    = 4500;            % W/Hz
params.gov.rate     = 900;             % W/s
params.freq.kPower  = 1.6e-5;          % Hz/(W*s)
params.freq.damping = 0.22;            % 1/s
params.freq.maxDevAllowed = 1.2;       % Hz trip threshold

% Useful motor
params.motor.maxPower = 20e3;          % W
params.motor.rate     = 1300;          % W/s

% Ballast
params.ballast.maxPower = 20e3;        % W
params.ballast.rate     = 5000;        % W/s

% Battery
params.battery.energy_kWh        = 8;    % kWh
params.battery.maxChargePower    = 8e3;  % W
params.battery.maxDischargePower = 8e3;  % W
params.battery.etaCharge         = 0.95;
params.battery.etaDischarge      = 0.95;
params.battery.SOCmin            = 0.20;
params.battery.SOCmax            = 0.90;
params.battery.SOCsoftLow        = 0.30;
params.battery.SOCsoftHigh       = 0.80;   % align soft upper zone to your preference
params.battery.SOCchargeStop     = 0.80;   % battery must not charge above this
params.battery.SOCtripLow        = 0.15;
params.battery.SOCtripHigh       = 0.95;
params.battery.initLow           = 0.45;
params.battery.initHigh          = 0.80;

% Teacher policy tuning
params.teacher.vGain             = 0.05 * params.motor.maxPower;
params.teacher.fGain             = 2200;      % W/Hz
params.teacher.ballastGain       = 0.0;       % normal ballast disabled in proposed cases
params.teacher.chargeFrac        = 1.00;      % battery gets full first preference
params.teacher.surplusDeadband   = 300;       % W
params.teacher.emergencyVMargin  = 25;        % V above VdcRef for emergency ballast consideration
params.teacher.emergencyFreqDev  = 0.35;      % Hz
params.teacher.emergencySlackW   = 200;       % W leftover slack before ballast backup

% NN settings
params.nn.forceRetrain   = true;

% RL settings
params.rl.forceRetrain      = false;
params.rl.maxEpisodes       = 300;
params.rl.maxStepsPerEpisode = params.train.steps - 1;
params.rl.stopAverageReward = 250;
params.rl.plotTraining      = true;

% Paths
rootDir = pwd;
params.paths.root    = rootDir;
params.paths.results = fullfile(rootDir, 'results');
params.paths.models  = fullfile(rootDir, 'models');
params.paths.summary = fullfile(params.paths.results, 'summary');
params.paths.nnModel = fullfile(params.paths.models, 'nn_controller.mat');
params.paths.rlModel = fullfile(params.paths.models, 'rl_agent.mat');

end

% -------------------------------------------------------------------------
function ensure_folders(params)

pathsToMake = { ...
    params.paths.results, ...
    params.paths.models, ...
    params.paths.summary};

for i = 1:numel(pathsToMake)
    p = pathsToMake{i};
    if ~exist(p, 'dir')
        mkdir(p);
    end
end

for runIdx = 1:params.eval.nRuns
    runFolder = fullfile(params.paths.results, sprintf('run_%02d', runIdx));
    if ~exist(runFolder, 'dir')
        mkdir(runFolder);
    end
end

end

% -------------------------------------------------------------------------
function scenario = build_eval_scenario(params, runIdx)
rng(params.masterSeed + 100*runIdx, 'twister');

N  = params.eval.steps;
dt = params.dt;
t  = (0:N-1)' * dt;
h  = t / 3600;

scenario = struct();
scenario.runIdx = runIdx;
scenario.t = t;
scenario.h = h;
scenario.dt = dt;

% --- Day type by run bucket
if runIdx <= 3
    dayType = "normal";
    Qbase = params.hydro.QbaseNormal;
elseif runIdx <= 6
    dayType = "high_surplus";
    Qbase = params.hydro.QbaseHigh;
elseif runIdx <= 8
    dayType = "stressed";
    Qbase = params.hydro.QbaseNormal;
else
    dayType = "low_flow";
    Qbase = params.hydro.QbaseLow;
end
scenario.dayType = dayType;

% --- Flow profile
hourMarks = (0:23)';
diurnalAmp = 0.14 + 0.04*rand;
noiseAmp   = 0.06 + 0.02*rand;
peakHour   = 13 + 2*randn;
Qhour = Qbase * (1 + diurnalAmp*sin(2*pi*(hourMarks - peakHour)/24) ...
                   + noiseAmp*(2*rand(size(hourMarks))-1));

if dayType == "stressed"
    dipHour = 14 + 2*rand;
    dipWidth = 0.7 + 0.5*rand;
    dipDepth = 0.15 + 0.10*rand;
else
    dipHour = 0;
    dipWidth = 0;
    dipDepth = 0;
end

Qhour = max(params.hydro.Qmin, min(params.hydro.Qmax, Qhour));
Q = interp1(hourMarks, Qhour, h, 'linear', 'extrap');

if dipWidth > 0
    dipShape = 1 - dipDepth * exp(-0.5*((h-dipHour)/dipWidth).^2);
    Q = Q .* dipShape;
end

Q = max(params.hydro.Qmin, min(params.hydro.Qmax, Q));
scenario.Q = Q;

Pavail = params.hydro.eta * params.hydro.rho * params.hydro.g * params.hydro.head .* Q;
Pavail = min(Pavail, params.power.rated);
scenario.Pavail = Pavail;

% --- Main load profile (priority AC load)
resBase = 10 + 1.5*randn;
comBase = 5 + 1.0*randn;
agrBase = 4 + 1.0*randn;

res = resBase + 6*max(0, sin(2*pi*(h-17)/24)).^1.3;
com = comBase + 4*max(0, sin(2*pi*(h-9)/24)).^1.6;
agr = agrBase + 6*max(0, sin(2*pi*(h-11)/24)).^2.0;

nightValley = 1 - 0.35*exp(-0.5*((h-3.5)/1.2).^2);
dayValley   = 1 - 0.22*exp(-0.5*((h-13.8)/1.0).^2);

Pmain_kW = (res + com + agr) .* nightValley .* dayValley;

% Scale into approximately 3..28 kW
Pmain_kW = Pmain_kW - min(Pmain_kW);
Pmain_kW = 3 + 25 * (Pmain_kW ./ max(max(Pmain_kW), 1e-6));

% Inject events
events = struct();
events.stepUpHour   = 8 + 8*rand;
events.stepDownHour = 12 + 8*rand;
events.dcStressHour = 10 + 10*rand;

stepUpMag_kW   = 2 + 4*rand;
stepDownMag_kW = 2 + 5*rand;

Pmain_kW = Pmain_kW + stepUpMag_kW  * (h >= events.stepUpHour);
Pmain_kW = Pmain_kW - stepDownMag_kW * (h >= events.stepDownHour);

% Additional stressed-day step
if dayType == "stressed"
    extraHour = 18 + rand;
    extraMag  = 3 + 3*rand;
    Pmain_kW = Pmain_kW + extraMag * (h >= extraHour);
    events.extraStressHour = extraHour;
else
    events.extraStressHour = NaN;
end

Pmain_kW = max(2.5, min(28.0, Pmain_kW));
scenario.Pmain_ac = 1e3 * Pmain_kW;
scenario.events   = events;
scenario.dcStress = 0.04 + 0.02*rand;   % fractional temporary stress
scenario.initSOC  = params.battery.initLow + ...
    rand * (params.battery.initHigh - params.battery.initLow);

end

% -------------------------------------------------------------------------
function window = build_training_window(params, seedOffset)
% Build a randomized 2 h training window from a longer synthetic day.
fullSc = build_eval_scenario(params, 1000 + seedOffset);

len = params.train.steps;
maxStart = numel(fullSc.t) - len + 1;
rng(params.masterSeed + 5000 + seedOffset, 'twister');
i0 = randi([1 maxStart], 1, 1);
idx = i0:(i0+len-1);

window = fullSc;
window.t       = fullSc.t(idx) - fullSc.t(idx(1));
window.h       = fullSc.h(idx) - fullSc.h(idx(1));
window.Q       = fullSc.Q(idx);
window.Pavail  = fullSc.Pavail(idx);
window.Pmain_ac = fullSc.Pmain_ac(idx);
window.windowSeed = seedOffset;
end

% -------------------------------------------------------------------------
function simOut = simulate_case(caseName, params, scenario, nnModel, rlAgent)

N = numel(scenario.t);

% Preallocate
f           = zeros(N,1);
Pgen        = zeros(N,1);
Vdc         = zeros(N,1);
SOC         = zeros(N,1);
Pmot        = zeros(N,1);
Pball       = zeros(N,1);
Pbatt       = zeros(N,1);
Prect       = zeros(N,1);
PmainServed = zeros(N,1);  % AC W served
Pshed       = zeros(N,1);  % AC W shed
Ploss       = zeros(N,1);
PmotorAct   = zeros(N,1);
PballAct    = zeros(N,1);
PbattChg    = zeros(N,1);
PbattDis    = zeros(N,1);
obsHist     = zeros(8,N);
rawActHist  = zeros(3,N);

state = init_state(params, scenario);
f(1)    = state.f;
Pgen(1) = state.Pgen;
Vdc(1)  = state.Vdc;
SOC(1)  = state.SOC;
Pmot(1) = state.Pmot;
Pball(1)= state.Pball;
Pbatt(1)= state.Pbatt;

warnedRLFallback = false;

for k = 1:(N-1)
    obs = make_observation(state, scenario, k);
    obsHist(:,k) = obs;

    switch upper(string(caseName))
        case "ELC"
            rawAction = [-1; 0; 1];

        case "SMART"
            rawAction = teacher_policy(obs, params);

        case "NN"
            if isempty(nnModel) || ~isfield(nnModel, 'net') || isempty(nnModel.net)
                rawAction = teacher_policy(obs, params);
            else
                rawAction = nnModel.net(obs);
            end

        case "TEACHER"
            rawAction = teacher_policy(obs, params);

        otherwise
            error('Unknown case "%s".', string(caseName));
    end

    rawAction = clip(rawAction(:), -1, 1);
    rawActHist(:,k) = rawAction;

    stepOut = plant_step(state, scenario, k, rawAction, params, caseName);
    state   = stepOut.nextState;

    f(k+1)      = state.f;
    Pgen(k+1)   = state.Pgen;
    Vdc(k+1)    = state.Vdc;
    SOC(k+1)    = state.SOC;
    Pmot(k+1)   = state.Pmot;
    Pball(k+1)  = state.Pball;
    Pbatt(k+1)  = state.Pbatt;

    Prect(k)      = stepOut.log.Prect;
    PmainServed(k)= stepOut.log.PmainServed_ac;
    Pshed(k)      = stepOut.log.Pshed_ac;
    Ploss(k)      = stepOut.log.Ploss;
    PmotorAct(k)  = stepOut.log.Pmotor_actual;
    PballAct(k)   = stepOut.log.Pball_actual;
    PbattChg(k)   = stepOut.log.Pbatt_charge_actual;
    PbattDis(k)   = stepOut.log.Pbatt_discharge_actual;
end

% Copy final values
Prect(end)       = params.etaRect * Pgen(end);
PmainServed(end) = max(scenario.Pmain_ac(end) - Pshed(max(end-1,1)), 0);
Ploss(end)       = Vdc(end)^2 / params.dc.Rloss;
PmotorAct(end)   = Pmot(end);
PballAct(end)    = Pball(end);

simOut = struct();
simOut.caseName = caseName;
simOut.scenario = scenario;
simOut.t        = scenario.t;
simOut.h        = scenario.h;
simOut.f        = f;
simOut.Pgen     = Pgen;
simOut.Prect    = Prect;
simOut.Vdc      = Vdc;
simOut.SOC      = SOC;
simOut.Pmot     = Pmot;
simOut.Pball    = Pball;
simOut.Pbatt    = Pbatt;
simOut.Pmain_ac = scenario.Pmain_ac;
simOut.PmainServed_ac = PmainServed;
simOut.Pshed_ac = Pshed;
simOut.Ploss    = Ploss;
simOut.Pmotor_actual = PmotorAct;
simOut.Pball_actual  = PballAct;
simOut.Pbatt_charge_actual    = PbattChg;
simOut.Pbatt_discharge_actual = PbattDis;
simOut.obsHist   = obsHist;
simOut.rawActHist= rawActHist;
simOut.metrics   = compute_metrics(simOut, params);

end

% -------------------------------------------------------------------------
function save_run_outputs(params, simOut, scenario, runIdx, caseName)

caseDir = fullfile(params.paths.results, sprintf('run_%02d', runIdx), caseName);
mkif(caseDir);

save(fullfile(caseDir, 'timeseries.mat'), 'simOut', 'scenario');

writetable(struct2table(simOut.metrics), fullfile(caseDir, 'metrics.csv'));

% Figure 1: Load / generation
fig1 = figure('Visible','off','Color','w');
plot(simOut.h, simOut.Pmain_ac/1e3, 'k', 'LineWidth', 1.2); hold on; grid on;
plot(simOut.h, scenario.Pavail/1e3, 'b', 'LineWidth', 1.2);
plot(simOut.h, simOut.Pgen/1e3, 'r', 'LineWidth', 1.2);
legend('Main load demand', 'Available hydro power', 'Generated power', 'Location', 'best');
xlabel('Time (h)'); ylabel('Power (kW)');
title(sprintf('Run %02d | %s | Load and generation', runIdx, caseName));
saveas(fig1, fullfile(caseDir, 'load_generation.png'));
close(fig1);

% Figure 2: Frequency and DC bus
fig2 = figure('Visible','off','Color','w');
subplot(2,1,1);
plot(simOut.h, simOut.f, 'LineWidth', 1.2); hold on; grid on;
yline(params.f0, '--r');
ylabel('Frequency (Hz)');
title(sprintf('Run %02d | %s | Frequency response', runIdx, caseName));
subplot(2,1,2);
plot(simOut.h, simOut.Vdc, 'LineWidth', 1.2); hold on; grid on;
yline(params.VdcRef, '--r');
ylabel('V_{DC} (V)');
xlabel('Time (h)');
title('DC-link voltage');
saveas(fig2, fullfile(caseDir, 'frequency_dc_bus.png'));
close(fig2);

% Figure 3: Motor / ballast / battery
fig3 = figure('Visible','off','Color','w');
plot(simOut.h, simOut.Pmotor_actual/1e3, 'm', 'LineWidth', 1.2); hold on; grid on;
plot(simOut.h, simOut.Pball_actual/1e3, 'g', 'LineWidth', 1.2);
plot(simOut.h, simOut.Pbatt/1e3, 'c', 'LineWidth', 1.2);
legend('Useful motor', 'Emergency ballast', 'Battery (+discharge, -charge)', 'Location', 'best');
xlabel('Time (h)'); ylabel('Power (kW)');
title(sprintf('Run %02d | %s | Secondary paths', runIdx, caseName));
saveas(fig3, fullfile(caseDir, 'motor_ballast_battery.png'));
close(fig3);

% Figure 4: SOC and unserved load
fig4 = figure('Visible','off','Color','w');
subplot(2,1,1);
plot(simOut.h, 100*simOut.SOC, 'LineWidth', 1.2); hold on; grid on;
yline(100*params.battery.SOCmin, '--r');
yline(100*params.battery.SOCmax, '--r');
ylabel('SOC (%)');
title(sprintf('Run %02d | %s | Battery SOC', runIdx, caseName));
subplot(2,1,2);
plot(simOut.h, simOut.Pshed_ac/1e3, 'r', 'LineWidth', 1.2); grid on;
ylabel('Shed load (kW)');
xlabel('Time (h)');
title('Unserved main load');
saveas(fig4, fullfile(caseDir, 'soc_and_shed.png'));
close(fig4);

end

% -------------------------------------------------------------------------
function rowT = metrics_row(simOut, runIdx, caseName)
m = simOut.metrics;
rowT = table( ...
    runIdx, string(caseName), ...
    m.MaxFreqDev_Hz, m.RMSFreqDev_Hz, ...
    m.MaxVdcDev_V, m.RMSVdcDev_V, ...
    m.MainServed_kWh, m.MainShed_kWh, ...
    m.UsefulMotor_kWh, m.Ballast_kWh, ...
    m.BattCharge_kWh, m.BattDischarge_kWh, ...
    m.HydroAvailable_kWh, m.Generation_kWh, ...
    m.SurplusUtilization_pct, m.DeliveryUtilization_pct, ...
    m.WithinFreqBand_pct, m.WithinVdcBand_pct, ...
    'VariableNames', {'Run','Case','MaxFreqDev_Hz','RMSFreqDev_Hz', ...
    'MaxVdcDev_V','RMSVdcDev_V','MainServed_kWh','MainShed_kWh', ...
    'UsefulMotor_kWh','Ballast_kWh','BattCharge_kWh','BattDischarge_kWh', ...
    'HydroAvailable_kWh','Generation_kWh','SurplusUtilization_pct', ...
    'DeliveryUtilization_pct','WithinFreqBand_pct','WithinVdcBand_pct'});
end

% -------------------------------------------------------------------------
function finalize_summary(params, allMetrics)

writetable(allMetrics, fullfile(params.paths.summary, 'all_run_metrics.csv'));

cases = unique(allMetrics.Case);
numericVars = allMetrics.Properties.VariableNames(3:end);

summaryRows = table();
for i = 1:numel(cases)
    caseMask = allMetrics.Case == cases(i);
    Ti = allMetrics(caseMask,:);
    means = varfun(@mean, Ti, 'InputVariables', numericVars);
    stds  = varfun(@std,  Ti, 'InputVariables', numericVars);

    row = table(cases(i), 'VariableNames', {'Case'});
    for j = 1:numel(numericVars)
        row.([numericVars{j} '_Mean']) = means{1, j};
        row.([numericVars{j} '_Std'])  = stds{1, j};
    end
    summaryRows = [summaryRows; row]; %#ok<AGROW>
end

writetable(summaryRows, fullfile(params.paths.summary, 'summary_mean_std.csv'));

% Improvement table relative to ELC means
improveRows = table();
if any(summaryRows.Case == "ELC")
    baseRow = summaryRows(summaryRows.Case == "ELC", :);
    for i = 1:numel(cases)
        cName = cases(i);
        rowi  = summaryRows(summaryRows.Case == cName, :);
        imp = table(cName, 'VariableNames', {'Case'});

        imp.FreqRMS_Improvement_pct = pct_improve(baseRow.RMSFreqDev_Hz_Mean, rowi.RMSFreqDev_Hz_Mean);
        imp.VdcRMS_Improvement_pct  = pct_improve(baseRow.RMSVdcDev_V_Mean, rowi.RMSVdcDev_V_Mean);
        imp.BallastReduction_pct    = pct_improve(baseRow.Ballast_kWh_Mean,  rowi.Ballast_kWh_Mean);
        imp.MainShedReduction_pct   = pct_improve(baseRow.MainShed_kWh_Mean,  rowi.MainShed_kWh_Mean);
        imp.UsefulMotorIncrease_pct = pct_increase(baseRow.UsefulMotor_kWh_Mean, rowi.UsefulMotor_kWh_Mean);
        imp.UtilizationIncrease_pct = pct_increase(baseRow.DeliveryUtilization_pct_Mean, rowi.DeliveryUtilization_pct_Mean);

        improveRows = [improveRows; imp]; %#ok<AGROW>
    end
end

writetable(improveRows, fullfile(params.paths.summary, 'summary_improvements.csv'));

% Summary figure
fig = figure('Visible','off','Color','w');
subplot(2,2,1);
bar(categorical(summaryRows.Case), summaryRows.RMSFreqDev_Hz_Mean); grid on;
ylabel('Hz'); title('RMS frequency deviation');

subplot(2,2,2);
bar(categorical(summaryRows.Case), summaryRows.RMSVdcDev_V_Mean); grid on;
ylabel('V'); title('RMS DC-link deviation');

subplot(2,2,3);
bar(categorical(summaryRows.Case), summaryRows.Ballast_kWh_Mean); grid on;
ylabel('kWh'); title('Ballast energy');

subplot(2,2,4);
bar(categorical(summaryRows.Case), summaryRows.UsefulMotor_kWh_Mean); grid on;
ylabel('kWh'); title('Useful motor energy');

saveas(fig, fullfile(params.paths.summary, 'summary_barplots.png'));
close(fig);

end

% -------------------------------------------------------------------------
function dataset = generate_teacher_dataset(params, nScenarios)

X = [];
Y = [];

for i = 1:nScenarios
    sc = build_training_window(params, i);
    simTeacher = simulate_case('TEACHER', params, sc, [], []);
    idx = 1:params.nn.sampleStride:(numel(sc.t)-1);

    X = [X, simTeacher.obsHist(:, idx)]; %#ok<AGROW>
    Y = [Y, simTeacher.rawActHist(:, idx)]; %#ok<AGROW>
end

dataset = struct();
dataset.X = X;
dataset.Y = Y;
dataset.nSamples = size(X,2);

end

% -------------------------------------------------------------------------
function obs = make_observation(state, scenario, k)

Pmain_ac = scenario.Pmain_ac(k);
Pavail   = scenario.Pavail(k);

obs = [
    state.f - 50;
    state.Vdc - 600;
    Pavail;
    Pmain_ac;
    state.SOC;
    state.Pmot;
    state.Pball;
    state.Pgen
    ];

end

% -------------------------------------------------------------------------
function state = init_state(params, scenario)

state = struct();
state.f    = params.f0 + 0.03*randn;
state.Pgen = 0.88 * scenario.Pavail(1);
state.Vdc  = params.VdcRef * (1 + 0.01*randn);
state.SOC  = scenario.initSOC;
state.Pmot = 0;
state.Pball = 0;
state.Pbatt = 0;
state.lastAction = [0;0;0];

end

% -------------------------------------------------------------------------
function stepOut = plant_step(state, scenario, k, rawAction, params, caseName)

dt      = params.dt;
Pavail  = scenario.Pavail(k);
PmainAC = scenario.Pmain_ac(k);
PmainDCreq = PmainAC / max(params.etaInv, 1e-6);

V = max(state.Vdc, 0.1*params.VdcRef);
Ploss = V^2 / params.dc.Rloss;

isELC = strcmpi(caseName, 'ELC');

if isELC
    % Conventional ballast-based operation
    PmotTarget = 0;
    PbattCmd   = 0;
    PrectEst   = params.etaRect * state.Pgen;
    Pelc = max(PrectEst - PmainDCreq, 0);
    PballTarget = min(Pelc, params.ballast.maxPower);
    rawActionUsed = [-1; 0; 2*(PballTarget/params.ballast.maxPower)-1];
else
    % Proposed cases: SMART / NN
    % Main load first, battery first under surplus, motor second,
    % ballast only as emergency backup.
    [PmotTarget, PbattCmd, ~] = action_to_commands(rawAction, params);
    PballTarget = 0;
    rawActionUsed = clip(rawAction(:), -1, 1);
end

% Battery SOC hard limits
if state.SOC <= params.battery.SOCmin && PbattCmd > 0
    PbattCmd = 0;
end
if state.SOC >= params.battery.SOCmax && PbattCmd < 0
    PbattCmd = 0;
end

% Battery charging stop rule at 80%
if state.SOC >= params.battery.SOCchargeStop && PbattCmd < 0
    PbattCmd = 0;
end

% Rate limits
PmotCmd  = rate_limit(state.Pmot,  PmotTarget,  params.motor.rate*dt);
PballCmd = rate_limit(state.Pball, PballTarget, params.ballast.rate*dt);

% Battery desired directions
PbattDisDes = max(PbattCmd, 0);
PbattChgDes = max(-PbattCmd, 0);

% Soft-zone adjustments
if state.SOC <= params.battery.SOCsoftLow
    PbattDisDes = min(PbattDisDes, 0.4*params.battery.maxDischargePower);
end
if state.SOC >= params.battery.SOCsoftHigh
    PbattChgDes = 0;  % above 0.80, stop charging
end

Prect = params.etaRect * state.Pgen;
PdcSupply = Prect + PbattDisDes;
mandatory = PmainDCreq + Ploss;

if PdcSupply >= mandatory
    % Main load fully served
    PmainServedDC = PmainDCreq;
    PshedAC = 0;

    surplus = PdcSupply - mandatory;

    if isELC
        % ELC: ballast is the normal surplus sink
        PbattChargeAct = 0;
        PmotorAct = 0;
        PballAct = min(PballCmd, surplus);
        surplus = surplus - PballAct;
    else
        % Proposed cases:
        % 1) battery charging first if SOC < 0.80
        % 2) useful motor second
        % 3) ballast only as emergency backup
        if state.SOC < params.battery.SOCchargeStop
            PbattChargeAct = min(PbattChgDes, surplus);
        else
            PbattChargeAct = 0;
        end
        surplus = surplus - PbattChargeAct;

        PmotorAct = min(PmotCmd, surplus);
        surplus = surplus - PmotorAct;

        emergencyBallast = ...
            (state.Vdc > params.VdcRef + params.teacher.emergencyVMargin) || ...
            (abs(state.f - params.f0) > params.teacher.emergencyFreqDev) || ...
            (surplus > params.teacher.emergencySlackW && ...
             state.SOC >= params.battery.SOCchargeStop && ...
             PmotorAct >= 0.98*params.motor.maxPower);

        if emergencyBallast
            PballAct = min(surplus, params.ballast.maxPower);
        else
            PballAct = 0;
        end
        surplus = surplus - PballAct;
    end

else
    % Not enough supply: main load remains priority, secondary paths off
    PbattChargeAct = 0;
    PmotorAct = 0;
    PballAct = 0;

    PmainServedDC = max(PdcSupply - Ploss, 0);
    PmainServedDC = min(PmainServedDC, PmainDCreq);
    PshedAC = max(PmainDCreq - PmainServedDC, 0) * params.etaInv;
end

PbattActual = PbattDisDes - PbattChargeAct;

PdcNet = Prect + PbattDisDes - PmainServedDC - PbattChargeAct - PmotorAct - PballAct - Ploss;

Vnext = state.Vdc + dt * (PdcNet / (params.dc.C * max(V, 0.1*params.VdcRef)));
Vnext = min(max(Vnext, params.dc.VtripLow), params.dc.VtripHigh);

PacEquivalent = (PmainServedDC + PbattChargeAct + PmotorAct + PballAct + Ploss - PbattDisDes) ...
                 / max(params.etaRect, 1e-6);

dPac = state.Pgen - PacEquivalent;
fnext = state.f + dt * (params.freq.kPower * dPac - params.freq.damping * (state.f - params.f0));

% Governor
Ptarget = Pavail + params.gov.kFreq * (params.f0 - state.f);
Ptarget = min(Pavail, max(params.gov.minPower, Ptarget));
PgenNext = rate_limit(state.Pgen, Ptarget, params.gov.rate*dt);

% SOC update
Ewh = params.battery.energy_kWh * 1000;
dE_Wh = (PbattChargeAct * params.battery.etaCharge - PbattDisDes / max(params.battery.etaDischarge,1e-6)) * dt / 3600;
SOCnext = state.SOC + dE_Wh / Ewh;
SOCnext = min(max(SOCnext, params.battery.SOCtripLow), params.battery.SOCtripHigh);

nextState = struct();
nextState.f    = fnext;
nextState.Pgen = PgenNext;
nextState.Vdc  = Vnext;
nextState.SOC  = SOCnext;
nextState.Pmot = PmotorAct;
nextState.Pball= PballAct;
nextState.Pbatt= PbattActual;
nextState.lastAction = rawActionUsed;

log = struct();
log.Prect = Prect;
log.Ploss = Ploss;
log.PmainServed_ac = PmainServedDC * params.etaInv;
log.Pshed_ac = PshedAC;
log.Pmotor_actual = PmotorAct;
log.Pball_actual  = PballAct;
log.Pbatt_charge_actual = PbattChargeAct;
log.Pbatt_discharge_actual = PbattDisDes;
log.rawActionUsed = rawActionUsed;

stepOut = struct();
stepOut.nextState = nextState;
stepOut.log       = log;

end

% -------------------------------------------------------------------------
function rawAction = teacher_policy(obs, params)

fErr   = obs(1);
vErr   = obs(2);
Pavail = obs(3); %#ok<NASGU>
Pmain  = obs(4);
SOC    = obs(5);
PmotPrev = obs(6); %#ok<NASGU>
PballPrev = obs(7); %#ok<NASGU>
Pgen   = obs(8);

PrectEst   = params.etaRect * Pgen;
PmainDCreq = Pmain / max(params.etaInv, 1e-6);
surplus    = PrectEst - PmainDCreq;

Pmotor = 0;
Pbatt  = 0;
Pball  = 0;

if surplus >= params.teacher.surplusDeadband
    % Proposed priority:
    % 1) battery first (only if SOC < 0.80)
    % 2) useful motor second
    % 3) ballast only emergency backup

    if SOC < params.battery.SOCchargeStop
        Pcharge = min(surplus, params.battery.maxChargePower);
        Pbatt = -Pcharge;   % negative = charging
    else
        Pbatt = 0;
    end

    residual = max(surplus - max(-Pbatt,0), 0);

    % Motor absorbs remaining useful surplus
    motorAssist = params.teacher.vGain * max(vErr, 0) + 0.4*params.teacher.fGain * max(fErr, 0);
    Pmotor = min(max(residual + motorAssist, 0), params.motor.maxPower);

    residual2 = max(residual - Pmotor, 0);

    emergencyBallast = ...
        (vErr > params.teacher.emergencyVMargin) || ...
        (abs(fErr) > params.teacher.emergencyFreqDev && residual2 > params.teacher.emergencySlackW) || ...
        (SOC >= params.battery.SOCchargeStop && Pmotor >= 0.98*params.motor.maxPower && residual2 > params.teacher.emergencySlackW);

    if emergencyBallast
        Pball = min(residual2, params.ballast.maxPower);
    else
        Pball = 0;
    end

else
    % Deficit case:
    % battery supports stability/smoothing if allowed,
    % motor and ballast remain off
    deficit = max(-surplus, 0);

    if SOC > params.battery.SOCsoftLow
        Pbatt = min( ...
            deficit + ...
            params.teacher.fGain * max(-fErr, 0) + ...
            0.5 * params.teacher.vGain * max(-vErr, 0), ...
            params.battery.maxDischargePower);
    else
        Pbatt = 0;
    end

    Pmotor = 0;
    Pball  = 0;
end

a1 = 2*(Pmotor/params.motor.maxPower) - 1;

if Pbatt >= 0
    a2 = Pbatt / params.battery.maxDischargePower;
else
    a2 = Pbatt / params.battery.maxChargePower;
end

a3 = 2*(Pball/params.ballast.maxPower) - 1;

rawAction = clip([a1; a2; a3], -1, 1);

end

% -------------------------------------------------------------------------
function metrics = compute_metrics(simOut, params)

dt_h = params.dt / 3600;

freqDev = simOut.f - params.f0;
vDev    = simOut.Vdc - params.VdcRef;

hydroAvailable_kWh = sum(simOut.scenario.Pavail) * dt_h / 1000;
generation_kWh     = sum(simOut.Pgen) * dt_h / 1000;
mainServed_kWh     = sum(simOut.PmainServed_ac) * dt_h / 1000;
mainShed_kWh       = sum(simOut.Pshed_ac) * dt_h / 1000;
motor_kWh          = sum(simOut.Pmotor_actual) * dt_h / 1000;
ballast_kWh        = sum(simOut.Pball_actual) * dt_h / 1000;
battCharge_kWh     = sum(simOut.Pbatt_charge_actual) * dt_h / 1000;
battDischarge_kWh  = sum(simOut.Pbatt_discharge_actual) * dt_h / 1000;

surplusEnergy_kWh  = sum(max(simOut.Prect - simOut.Pmain_ac/max(params.etaInv,1e-6), 0)) * dt_h / 1000;
surplusUtil_pct    = 100 * motor_kWh / max(surplusEnergy_kWh, 1e-6);
deliveryUtil_pct   = 100 * (mainServed_kWh + motor_kWh) / max(hydroAvailable_kWh, 1e-6);

withinFreqBand_pct = 100 * mean(abs(freqDev) <= 0.5);
withinVdcBand_pct  = 100 * mean(abs(vDev) <= 30);

metrics = struct();
metrics.MaxFreqDev_Hz        = max(abs(freqDev));
metrics.RMSFreqDev_Hz        = sqrt(mean(freqDev.^2));
metrics.MaxVdcDev_V          = max(abs(vDev));
metrics.RMSVdcDev_V          = sqrt(mean(vDev.^2));
metrics.MainServed_kWh       = mainServed_kWh;
metrics.MainShed_kWh         = mainShed_kWh;
metrics.UsefulMotor_kWh      = motor_kWh;
metrics.Ballast_kWh          = ballast_kWh;
metrics.BattCharge_kWh       = battCharge_kWh;
metrics.BattDischarge_kWh    = battDischarge_kWh;
metrics.HydroAvailable_kWh   = hydroAvailable_kWh;
metrics.Generation_kWh       = generation_kWh;
metrics.SurplusUtilization_pct = surplusUtil_pct;
metrics.DeliveryUtilization_pct = deliveryUtil_pct;
metrics.WithinFreqBand_pct   = withinFreqBand_pct;
metrics.WithinVdcBand_pct    = withinVdcBand_pct;

end

% -------------------------------------------------------------------------
function [PmotTarget, PbattCmd, PballTarget] = action_to_commands(rawAction, params)

rawAction = clip(rawAction(:), -1, 1);

PmotTarget  = ((rawAction(1) + 1) / 2) * params.motor.maxPower;
PballTarget = ((rawAction(3) + 1) / 2) * params.ballast.maxPower;

if rawAction(2) >= 0
    PbattCmd = rawAction(2) * params.battery.maxDischargePower;
else
    PbattCmd = rawAction(2) * params.battery.maxChargePower;
end

PmotTarget  = min(max(PmotTarget, 0), params.motor.maxPower);
PballTarget = min(max(PballTarget,0), params.ballast.maxPower);

end

% -------------------------------------------------------------------------
function y = rate_limit(currentValue, targetValue, maxDelta)
delta = targetValue - currentValue;
delta = min(max(delta, -maxDelta), maxDelta);
y = currentValue + delta;
end

% -------------------------------------------------------------------------
function y = clip(x, lo, hi)
y = min(max(x, lo), hi);
end

% -------------------------------------------------------------------------
function mkif(folderPath)
if ~exist(folderPath, 'dir')
    mkdir(folderPath);
end
end

% -------------------------------------------------------------------------
function v = pct_improve(baseVal, newVal)
v = 100 * (baseVal - newVal) / max(abs(baseVal), 1e-9);
end

% -------------------------------------------------------------------------
function v = pct_increase(baseVal, newVal)
v = 100 * (newVal - baseVal) / max(abs(baseVal), 1e-9);
end
