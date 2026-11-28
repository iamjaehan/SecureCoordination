%RUNMONTECARLOSETROBUSTEPSALLOC Set-based robust coordination with an
%   EX-ANTE surveillance-ambiguity allocation. Same Monte Carlo design,
%   coordinators (||Delta lambda|| labels) and behaviors as
%   ../runMonteCarloScenarioEpsAlloc.m, so the figures read the same way.
%   The existing assigned-time (a) experiments are left untouched.
%
%   What changes vs. the previous eps-allocation experiment:
%     1. Feasible region = intersection. For a protected vehicle the true
%        arrival time is only known to lie in
%            T_i = [tauTilde_i - eps_i, tauTilde_i + eps_i]
%                  intersect [tauHat_i - eps_i, tauHat_i + eps_i],
%        and the schedule solves min_a max_{tau in T} sum (a_i - tau_i)^2
%        (scheduleSetRobust.m). Cost is defined against the true tau.
%     2. eps is an optimization variable chosen BEFORE reports arrive,
%        under sum(eps) = B and eps_i >= epsMin (epsAllocation.m), by
%        minimizing the expected worst-case cost under the coordinator's
%        belief P(i attacks) = 1 - lambda_i (trainEpsAllocation.m). The
%        chosen eps then (a) bounds each attacker's lie |delta_i| <= eps_i
%        and (b) sets the surveillance ambiguity.
%     3. lambda keeps its role as the coordinator's (possibly imprecise)
%        trust: lambda_i < 1 -> vehicle is protected by its set T_i,
%        lambda_i = 1 -> its report is used as is. ||Delta lambda|| is
%        unchanged.
%     4. The surveillance center is NOT the truth: tauTilde = tau + xi,
%        xi uniform in +-eps (or Gaussian with eps as the 99% interval).
%
%   True attackers are fixed at M = [2;4], as before. Each coordinator is
%   run twice on identical draws: with its optimized allocation and with
%   the uniform allocation eps_i = B/N (the fixed-eps analog).
%
%   Outputs (in ../for_paper/):
%     setRobustEpsAllocNormalizedBoxplot  - optimized allocation, cost / oracle
%     setRobustUniformNormalizedBoxplot   - uniform allocation,   cost / oracle
%     setRobustEpsAllocScatterVsRatio     - optimized, cost vs var(tau)/eps
%   and setRobustEpsAllocResults.mat in this folder.

clear; clc;
here = fileparts(mfilename('fullpath'));
addpath(here); addpath(fileparts(here));
outDir = fullfile(fileparts(here), 'for_paper');
if ~exist(outDir, 'dir'), mkdir(outDir); end

N    = 5;
sMin = 2;
M    = [2; 4];

lambdaOracle     = [1; 0; 1; 0; 1];
lambdaImprecise1 = [0.7; 0.3; 0.7; 0.3; 0.7];
lambdaImprecise2 = [0.4; 0.6; 0.4; 0.6; 0.4];
lambdaNonRobust  = ones(N,1);

baseNames = {'oracle robust', 'imprecise robust (err 0.3)', 'imprecise robust (err 0.6)', 'non-robust'};
lambdas   = {lambdaOracle, lambdaImprecise1, lambdaImprecise2, lambdaNonRobust};
nCoord    = numel(lambdas);
coordNames = cell(1,nCoord);
for ci = 1:nCoord
    coordNames{ci} = sprintf('%s (||\\Delta\\lambda||=%.2f)', baseNames{ci}, norm(lambdas{ci}-lambdaOracle));
end
oracleIdx = 1;
behaviorNames = {'malicious', 'random', 'honest'};

cfg.N = N; cfg.sMin = sMin;
cfg.tauLow = 0;     cfg.tauHigh = 10;
cfg.epsLow = 0.25;  cfg.epsHigh = 1.25;   % per-trial average ambiguity, B = N*epsVal
cfg.epsMin = 0.10;                         % ambiguity floor (cannot be reduced below)
cfg.survDist   = 'uniform';                % or 'gaussian' (eps = 99% interval)
cfg.nTrain     = 40;
cfg.nGridTrain = 5;
cfg.alphaGrid  = 0:0.1:1;

nGrid   = 9;
nTrials = 300;

% ---- stage 1: ex-ante allocation, one alpha per coordinator ----
rng(7);
alphaStar = nan(1,nCoord);
alphaCurve = cell(1,nCoord);
t0 = tic;
for ci = 1:nCoord
    [alphaStar(ci), ~, alphaCurve{ci}] = trainEpsAllocation(lambdas{ci}, cfg);
    fprintf('%-28s alpha* = %s   (%.1f s)\n', baseNames{ci}, num2str(alphaStar(ci)), toc(t0));
end

% ---- stage 2: test trials ----
rng(42);
sysCost    = nan(nTrials, nCoord, 3);   % optimized allocation
sysCostUni = nan(nTrials, nCoord, 3);   % uniform allocation
ratio      = nan(nTrials, 1);
epsUsed    = nan(nTrials, nCoord, N);

for trial = 1:nTrials
    tau    = cfg.tauLow + (cfg.tauHigh - cfg.tauLow) * rand(N,1);
    epsVal = cfg.epsLow + (cfg.epsHigh - cfg.epsLow) * rand();
    B      = N * epsVal;
    ratio(trial) = var(tau) / epsVal;
    xiUnit   = drawSurveillance(zeros(N,1), ones(N,1), cfg.survDist);
    randUnit = 2*rand(numel(M),1) - 1;

    for ci = 1:nCoord
        lambda    = lambdas{ci};
        protected = lambda < 1;
        for which = 1:2
            if which == 1 && ~isnan(alphaStar(ci))
                epsVec = epsAllocation(lambda, B, cfg.epsMin, alphaStar(ci));
            else
                epsVec = (B/N) * ones(N,1);
            end
            tauTilde = tau + xiUnit .* epsVec;
            f = @(th) scheduleSetRobust(th, tauTilde, epsVec, protected, sMin);
            deltaWorst = worstCaseDelta(tau, epsVec, M, nGrid, f, true);

            for bi = 1:3
                switch behaviorNames{bi}
                    case 'malicious', deltaM = deltaWorst;
                    case 'random',    deltaM = randUnit .* epsVec(M);
                    case 'honest',    deltaM = zeros(numel(M),1);
                end
                tauHat = tau; tauHat(M) = tau(M) + deltaM;
                C = sum((f(tauHat) - tau).^2);
                if which == 1
                    sysCost(trial, ci, bi) = C;
                    epsUsed(trial, ci, :) = epsVec;
                else
                    sysCostUni(trial, ci, bi) = C;
                end
            end
        end
    end
    if mod(trial, 25) == 0
        fprintf('trial %d/%d done (%.1f s)\n', trial, nTrials, toc(t0));
    end
end
fprintf('Total time: %.1f s\n', toc(t0));

save(fullfile(here, 'setRobustEpsAllocResults.mat'), ...
    'sysCost', 'sysCostUni', 'ratio', 'epsUsed', 'alphaStar', 'alphaCurve', ...
    'coordNames', 'behaviorNames', 'lambdas', 'M', 'cfg', 'nTrials', 'nGrid');

% ---- summary table: optimized vs uniform, paired on identical draws ----
fprintf('\n%-28s %-10s %9s %9s %8s %8s\n', 'coordinator', 'behavior', 'opt', 'uniform', 'opt<uni', 'opt>uni');
for ci = 1:nCoord
    for bi = 1:3
        o = sysCost(:,ci,bi); u = sysCostUni(:,ci,bi);
        fprintf('%-28s %-10s %9.3f %9.3f %8d %8d\n', baseNames{ci}, behaviorNames{bi}, ...
            mean(o), mean(u), sum(o < u - 1e-6), sum(o > u + 1e-6));
    end
end

% ---- figures (same layout as the previous eps-allocation experiment) ----
plotNormalized(sysCost, oracleIdx, coordNames, behaviorNames, ...
    sprintf('Set-robust, optimized eps allocation (%d trials): cost / oracle-robust', nTrials), ...
    fullfile(outDir, 'setRobustEpsAllocNormalizedBoxplot'));
plotNormalized(sysCostUni, oracleIdx, coordNames, behaviorNames, ...
    sprintf('Set-robust, uniform eps (%d trials): cost / oracle-robust', nTrials), ...
    fullfile(outDir, 'setRobustUniformNormalizedBoxplot'));
plotScatter(sysCost, ratio, coordNames, behaviorNames, ...
    sprintf('Set-robust, optimized eps: system cost vs. arrival spread / ambiguity (%d trials)', nTrials), ...
    fullfile(outDir, 'setRobustEpsAllocScatterVsRatio'));

function plotNormalized(sysCost, oracleIdx, coordNames, behaviorNames, titleStr, outBase)
[nTrials, nCoord, ~] = size(sysCost);
normCost = nan(size(sysCost));
for bi = 1:3
    oc = sysCost(:, oracleIdx, bi);
    valid = oc > 1e-6;
    for ci = 1:nCoord
        normCost(valid, ci, bi) = sysCost(valid, ci, bi) ./ oc(valid);
    end
    fprintf('%s: dropped %d/%d trials (oracle cost ~0)\n', behaviorNames{bi}, nTrials - nnz(valid), nTrials);
end
xCenters = 1:3; groupOffsets = linspace(-0.3, 0.3, nCoord);
colors = lines(nCoord);
fig = figure; hold on; grid on;
set(gca, 'YScale', 'log');
yline(1, '--k', 'oracle = 1', 'LabelHorizontalAlignment', 'left', 'HandleVisibility', 'off');
boxHandles = gobjects(nCoord,1);
for ci = 1:nCoord
    for bi = 1:3
        x = xCenters(bi) + groupOffsets(ci);
        v = normCost(:,ci,bi); v = v(~isnan(v));
        h = boxchart(repmat(x, numel(v), 1), v, 'BoxFaceColor', colors(ci,:), ...
            'BoxWidth', 0.16, 'MarkerStyle', 'none');
        if bi == 1, boxHandles(ci) = h; end
        scatter(x + (rand(numel(v),1)-0.5)*0.12, v, 6, colors(ci,:), 'filled', ...
            'MarkerFaceAlpha', 0.25, 'MarkerEdgeAlpha', 0.25);
    end
end
set(gca, 'XTick', xCenters, 'XTickLabel', behaviorNames);
xlim([0.5 3.5]); ylim([0.6 10]);
legend(boxHandles, coordNames, 'Location', 'northeast', 'Interpreter', 'tex');
ylabel('system cost / oracle-robust cost  (same trial & behavior)');
title(titleStr);
exportgraphics(fig, [outBase '.png']);
exportgraphics(fig, [outBase '.pdf'], 'ContentType', 'vector');
end

function plotScatter(sysCost, ratio, coordNames, behaviorNames, titleStr, outBase)
nCoord = size(sysCost, 2);
shortNames = regexprep(coordNames, '\s*\(\|\|\\Delta\\lambda\|\|=[0-9.]+\)', '');
colors = lines(nCoord);
fig = figure;
yMax = max(sysCost(:), [], 'omitnan') * 1.05;
ax = gobjects(1,3);
for bi = 1:3
    ax(bi) = subplot(1,3,bi); hold on; grid on;
    for ci = 1:nCoord
        scatter(ratio, sysCost(:,ci,bi), 8, colors(ci,:), 'filled', 'MarkerFaceAlpha', 0.35);
    end
    ylim([0 yMax]); xlabel('var(\tau) / \epsilon'); ylabel('True system cost');
    title(behaviorNames{bi});
end
linkaxes(ax, 'xy');
legend(ax(1), shortNames, 'Location', 'northeast');
sgtitle(titleStr);
exportgraphics(fig, [outBase '.png']);
exportgraphics(fig, [outBase '.pdf'], 'ContentType', 'vector');
end
