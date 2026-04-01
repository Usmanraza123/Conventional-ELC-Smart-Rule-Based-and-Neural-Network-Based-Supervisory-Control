function main_run_all
% MAIN_RUN_ALL
% One-click pipeline for:
%   1) Conventional ELC baseline
%   2) Smart non-AI supervisory controller
%   3) NN supervisory controller

clc; clear; close all;

params = controllers_and_utils('default_params');
controllers_and_utils('ensure_folders', params);

fprintf('\n============================================================\n');
fprintf(' MHPP AI Project | 3-case comparison | %d evaluation runs\n', params.eval.nRuns);
fprintf(' Cases: %s\n', strjoin(params.caseNames, ', '));
fprintf('============================================================\n\n');

rng(params.masterSeed, 'twister');

fprintf('[1/3] Preparing NN supervisor...\n');
nnModel = rl_env_and_training('train_or_load_nn', params);

fprintf('[2/3] Running %d full-day evaluation scenarios...\n', params.eval.nRuns);

allMetrics = table();

for runIdx = 1:params.eval.nRuns
    fprintf('\n--- Evaluation run %02d / %02d ---\n', runIdx, params.eval.nRuns);

    scenario = controllers_and_utils('build_eval_scenario', params, runIdx);

    for c = 1:numel(params.caseNames)
        caseName = params.caseNames{c};
        fprintf('   Simulating case: %s\n', caseName);

        simOut = controllers_and_utils('simulate_case', caseName, params, scenario, nnModel, []);
        controllers_and_utils('save_run_outputs', params, simOut, scenario, runIdx, caseName);
        rowT = controllers_and_utils('metrics_row', simOut, runIdx, caseName);

        if isempty(allMetrics)
            allMetrics = rowT;
        else
            allMetrics = [allMetrics; rowT]; %#ok<AGROW>
        end
    end
end

fprintf('\n[3/3] Creating final summaries...\n');
controllers_and_utils('finalize_summary', params, allMetrics);

fprintf('\nDone.\n');
fprintf('Results folder : %s\n', params.paths.results);
fprintf('Models folder  : %s\n', params.paths.models);
fprintf('Summary files  :\n');
fprintf('  - %s\n', fullfile(params.paths.summary, 'all_run_metrics.csv'));
fprintf('  - %s\n', fullfile(params.paths.summary, 'summary_mean_std.csv'));
fprintf('  - %s\n', fullfile(params.paths.summary, 'summary_improvements.csv'));

end