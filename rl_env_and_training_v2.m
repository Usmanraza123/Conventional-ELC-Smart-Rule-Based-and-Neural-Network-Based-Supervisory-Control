function out = rl_env_and_training(action, varargin)
% RL_ENV_AND_TRAINING
% Now used only for:
%   1) NN training/loading
%   2) NN/RL-style action prediction helper if needed later
%
% RL has been removed from the current stable study version.

switch upper(string(action))
    case "TRAIN_OR_LOAD_NN"
        out = train_or_load_nn(varargin{1});

    case "PREDICT_ACTION"
        out = predict_action(varargin{1}, varargin{2});

    case "TRAIN_OR_LOAD_RL"
        % RL disabled in this stable version
        out = [];

    otherwise
        error('rl_env_and_training:UnknownAction', 'Unknown action "%s".', string(action));
end

end

% -------------------------------------------------------------------------
function nnModel = train_or_load_nn(params)

if exist(params.paths.nnModel, 'file') && ~params.nn.forceRetrain
    S = load(params.paths.nnModel, 'nnModel');
    nnModel = S.nnModel;
    fprintf('   Loaded existing NN model: %s\n', params.paths.nnModel);
    return;
end

fprintf('   Generating teacher dataset for NN...\n');
dataset = controllers_and_utils('generate_teacher_dataset', params, params.nn.nScenarios);

X = dataset.X;
Y = dataset.Y;

fprintf('   NN dataset size: %d samples\n', dataset.nSamples);

net = feedforwardnet(params.nn.hiddenSizes, params.nn.trainFcn);
net.inputs{1}.processFcns = {'mapminmax'};
net.outputs{end}.processFcns = {};
net.layers{end}.transferFcn = 'tansig';

net.divideParam.trainRatio = 0.80;
net.divideParam.valRatio   = 0.10;
net.divideParam.testRatio  = 0.10;
net.trainParam.epochs      = params.nn.epochs;
net.trainParam.showWindow  = true;

net = train(net, X, Y);

nnModel = struct();
nnModel.net = net;
nnModel.datasetInfo = dataset;

save(params.paths.nnModel, 'nnModel');
fprintf('   Saved NN model: %s\n', params.paths.nnModel);

end

% -------------------------------------------------------------------------
function rawAction = predict_action(agentOrNet, obs)

obs = obs(:);

if isstruct(agentOrNet) && isfield(agentOrNet, 'net') && ~isempty(agentOrNet.net)
    rawAction = agentOrNet.net(obs);
else
    rawAction = zeros(3,1);
end

rawAction = normalize_action(rawAction);

end

% -------------------------------------------------------------------------
function action = normalize_action(action)

if isempty(action)
    action = zeros(3,1);
elseif iscell(action)
    action = action{1};
elseif isstruct(action) && isfield(action,'Action')
    action = action.Action;
    if iscell(action)
        action = action{1};
    end
end

action = double(action(:));

if numel(action) < 3
    action = [action; zeros(3-numel(action),1)];
elseif numel(action) > 3
    action = action(1:3);
end

action = clamp(action, -1, 1);

end

% -------------------------------------------------------------------------
function y = clamp(x, lo, hi)
y = min(max(x, lo), hi);
end