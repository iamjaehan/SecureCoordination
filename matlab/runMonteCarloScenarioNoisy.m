%RUNMONTECARLOSCENARIONOISY Same experiment as runMonteCarloScenario.m
%   (same coordinators, behaviors, rule = solveSchedule.m / Eq. 10, same
%   tau / eps / random-delta draws), with ONE change: the surveillance
%   center is no longer the truth.
%
%       tauTilde_i = tau_i + xi_i,   xi_i ~ N(0, sigma_i^2),
%       sigma_i = eps_i / 2.5758     (eps_i is the 99% interval)
%
%   Previously tauTilde = tau, so a coordinator that distrusts a vehicle
%   (lambda_i = 0) was in effect scheduling it on its true arrival time.
%
%   Pairing with the original run: the main RNG stream (seed 42) draws
%   tau, eps and the random delta in exactly the same order as
%   runMonteCarloScenario.m; xi comes from a SEPARATE stream, so trial k
%   here has the same scenario as trial k there.
%
%   The malicious delta is searched against the same noisy tauTilde the
%   coordinator sees (worstCaseOrderedDeltaNoisy.m). Attackers still lie
%   within |delta_i| <= eps_i.
%
%   Exception handling: a report with |tauHat_i - tauTilde_i| > eps_i is
%   flagged as inconsistent with surveillance and switched off (the vehicle
%   is ordered and scheduled on tauTilde_i, lambda_i = 0). Liars know
%   tauTilde (hence xi) but ignore the check, so a lie within
%   |delta_i| <= eps_i can still be caught; with
%   Gaussian xi a truthful report is flagged ~1% of the time. The liars'
%   choices themselves are unchanged (computed without the check). Not
%   applied to the non-robust coordinator (detectNonRobust = false).
%
%   Behaviors: malicious (max system cost), self-interested (myopic best
%   response: each liar minimizes its own cost assuming the others are
%   truthful, selfInterestedMyopic.m),
%   random, honest. ownCost records the misreporting vehicles' own outcome.
%
%   Outputs (in for_paper/nrWithoutRadar or nrWithRadar, by detectNonRobust):
%   noisyBoxplot.{png,pdf}, noisyScatter.{png,pdf}; results in
%   monteCarloScenarioNoisyResults.mat or monteCarloScenarioNoisyNRscreenResults.mat. The original files are untouched.
%
%   orderMode: 'sorted' (landing order = sorted reports, separation between
%   consecutive vehicles; the original experiment) or 'optimal' (order is
%   optimized too, separation between ALL pairs; optimalOrderSchedule.m).
%   'optimal' writes to *OrderOpt* result files / figure folders.
%   orderMode and nTrials can be set in the workspace before running, e.g.
%       orderMode = 'optimal'; nTrials = 200; runMonteCarloScenarioNoisy
%   (trial k uses the same draws for any nTrials >= k).
%
%   screenAware: false (default; liars ignore the screening check) or true:
%   malicious and self-interested liars only choose lies that pass the
%   check, delta_i in [xi_i - eps_i, xi_i + eps_i] intersected with |delta_i| <= eps_i
%   (reportBounds.m), against every coordinator that screens. Random and
%   honest reports are unchanged. true writes to *ScreenAware* files/folders.

clearvars -except orderMode nTrials screenAware; clc;
if ~exist('orderMode', 'var'), orderMode = 'sorted'; end
if ~exist('nTrials', 'var'),   nTrials = 1000; end
if ~exist('screenAware', 'var'), screenAware = false; end
here   = fileparts(mfilename('fullpath'));
outDir = fullfile(here, 'for_paper');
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
behaviorNames = {'malicious', 'self-interested', 'random', 'honest'};
nBeh = numel(behaviorNames);

tauLow = 0; tauHigh = 10;
epsLow = 0.25; epsHigh = 1.25;
nGrid  = 15;
z99 = 2.5758;                          % eps = 99% interval -> sigma = eps / z99
detectNonRobust = false;               % false: non-robust uses no radar screening; true: radar screening for every coordinator
if detectNonRobust
    figSub = 'nrWithRadar';    resultsName = 'monteCarloScenarioNoisyNRscreenResults.mat';
else
    figSub = 'nrWithoutRadar'; resultsName = 'monteCarloScenarioNoisyResults.mat';
end
if strcmp(orderMode, 'optimal'), resultsName = strrep(resultsName, 'Results.mat', 'OrderOptResults.mat'); end
if screenAware, resultsName = strrep(resultsName, 'Results.mat', 'ScreenAwareResults.mat'); end
figSub = figFolder(detectNonRobust, orderMode, screenAware);
if ~exist(fullfile(outDir, figSub), 'dir'), mkdir(fullfile(outDir, figSub)); end

xiStream = RandStream('mt19937ar', 'Seed', 2026);
xiUnit   = randn(xiStream, N, nTrials); % standard normal, scaled by sigma per trial

rng(42);
sysCost = nan(nTrials, nCoord, nBeh);
ownCost = nan(nTrials, nCoord, nBeh);   % mean (a_i - tau_i)^2 over the misreporting set M
vehCost = nan(N, nTrials, nCoord, nBeh); % per-vehicle cost C_i = (a_i - tau_i)^2 (for fairness / Gini)
nCaught      = zeros(nTrials, nCoord, nBeh);   % lying vehicles (delta ~= 0) flagged by the check
nLied        = zeros(nTrials, nCoord, nBeh);   % lying vehicles in total
nFalseAlarm  = zeros(nTrials, nCoord, nBeh);   % truthful vehicles flagged (Gaussian tail)
ratio   = nan(nTrials, 1);
epsAll  = nan(nTrials, 1);             % per-trial eps (for eps/std(tau) plots)
tauAll  = nan(N, nTrials);             % per-trial true arrival times
outside = 0;                           % how many xi fell outside +-eps

t0 = tic;
for trial = 1:nTrials
    tau    = tauLow + (tauHigh-tauLow)*rand(N,1);
    epsVal = epsLow + (epsHigh-epsLow)*rand();
    epsVec = epsVal * ones(N,1);
    ratio(trial) = var(tau) / epsVal;
    epsAll(trial) = epsVal;
    tauAll(:,trial) = tau;

    randDelta = (2*rand(numel(M),1)-1) .* epsVec(M);

    xi = xiUnit(:,trial) .* epsVec / z99;
    tauTilde = tau + xi;
    outside = outside + nnz(abs(xi) > epsVec);

    for ci = 1:nCoord
        lambda = lambdas{ci};
        screens = any(lambda < 1) || detectNonRobust;   % does this coordinator screen?
        dB = reportBounds(tau, tauTilde, epsVec, M, screenAware && screens);
        deltaWorst = worstCaseOrderedDeltaNoisy(tau, tauTilde, epsVec, sMin, lambda, M, nGrid, orderMode, dB);
        deltaSelf = selfInterestedMyopic(tau, tauTilde, epsVec, sMin, lambda, M, nGrid, orderMode, dB);

        for bi = 1:nBeh
            switch behaviorNames{bi}
                case 'malicious', deltaM = deltaWorst;
                case 'self-interested', deltaM = deltaSelf;
                case 'random',    deltaM = randDelta;
                case 'honest',    deltaM = zeros(numel(M),1);
            end
            tauHat = tau; tauHat(M) = tau(M) + deltaM;
            % ---- exception handling: surveillance consistency check ----
            % A report with |tauHat_i - tauTilde_i| > eps_i contradicts
            % surveillance. Its report is switched off: the vehicle is
            % ordered and scheduled on tauTilde_i alone (lambda_i = 0).
            lied = false(N,1); lied(M) = abs(deltaM) > 1e-9;
            if any(lambda < 1) || detectNonRobust
                flagged = abs(tauHat - tauTilde) > epsVec;
            else
                flagged = false(N,1);
            end
            nCaught(trial, ci, bi)     = nnz(flagged & lied);
            nLied(trial, ci, bi)       = nnz(lied);
            nFalseAlarm(trial, ci, bi) = nnz(flagged & ~lied);
            tauHatUsed = tauHat;  tauHatUsed(flagged) = tauTilde(flagged);
            lambdaUsed = lambda;  lambdaUsed(flagged) = 0;
            a = reorderedSchedule(tauHatUsed, tauTilde, epsVec, lambdaUsed, sMin, orderMode);
            sysCost(trial, ci, bi) = trueCost(a, tau);
            ownCost(trial, ci, bi) = mean((a(M) - tau(M)).^2);
            vehCost(:, trial, ci, bi) = (a - tau).^2;
        end
    end

    if mod(trial, 100) == 0
        fprintf('trial %d/%d done (%.1f sec elapsed)\n', trial, nTrials, toc(t0));
    end
end
fprintf('Total time: %.1f sec\n', toc(t0));
fprintf('xi outside +-eps: %d of %d draws (%.2f%%, expected ~1%%)\n', outside, N*nTrials, 100*outside/(N*nTrials));

save(fullfile(here, resultsName), ...
    'sysCost', 'ownCost', 'vehCost', 'nCaught', 'nLied', 'nFalseAlarm', 'detectNonRobust', 'orderMode', 'screenAware', 'ratio', 'epsAll', 'tauAll', 'coordNames', 'behaviorNames', 'lambdas', 'M', 'sMin', ...
    'tauLow', 'tauHigh', 'epsLow', 'epsHigh', 'nTrials', 'nGrid', 'z99');

% ---- paired table: noisy surveillance vs. the original (tauTilde = tau) ----
orig = load(fullfile(here, 'monteCarloScenarioResults.mat'));
fprintf('\n%-28s %-16s %10s %10s %10s | %-24s\n', 'coordinator', 'behavior', 'sys noisy', 'sys orig', 'own(M)', 'noisy: oracle vs non-robust');
for bi = 1:nBeh
    bOrig = find(strcmp(orig.behaviorNames, behaviorNames{bi}));
    o = sysCost(:,oracleIdx,bi); n = sysCost(:,4,bi);
    for ci = 1:nCoord
        extra = '';
        if ci == oracleIdx
            extra = sprintf('oracle better %d, worse %d', sum(o < n - 1e-6), sum(o > n + 1e-6));
        end
        if isempty(bOrig), so = NaN; else, so = mean(orig.sysCost(1:nTrials,ci,bOrig)); end
        fprintf('%-28s %-16s %10.3f %10.3f %10.3f | %s\n', baseNames{ci}, behaviorNames{bi}, ...
            mean(sysCost(:,ci,bi)), so, mean(ownCost(:,ci,bi)), extra);
    end
end

% ---- detection statistics ----
fprintf('\n%-28s %-16s %22s %22s\n', 'coordinator', 'behavior', 'lies caught', 'false alarms (truthful)');
for bi = 1:nBeh
    for ci = 1:nCoord
        c = sum(nCaught(:,ci,bi)); l = sum(nLied(:,ci,bi)); f = sum(nFalseAlarm(:,ci,bi));
        nTruthful = N*nTrials - l;
        fprintf('%-28s %-16s %10d / %-6d (%4.1f%%) %8d / %-6d (%4.2f%%)\n', baseNames{ci}, behaviorNames{bi}, ...
            c, l, 100*c/max(l,1), f, nTruthful, 100*f/max(nTruthful,1));
    end
end

% ---- normalized boxplot (same layout as replotMonteCarloNormalized.m) ----
zeroTol = 1e-6;
normCost = nan(nTrials, nCoord, nBeh);
for bi = 1:nBeh
    oc = sysCost(:, oracleIdx, bi);
    valid = oc > zeroTol;
    fprintf('%s: dropped %d/%d trials (oracle cost ~0)\n', behaviorNames{bi}, nTrials - nnz(valid), nTrials);
    for ci = 1:nCoord
        normCost(valid, ci, bi) = sysCost(valid, ci, bi) ./ oc(valid);
    end
end
xCenters = 1:nBeh; groupOffsets = linspace(-0.3, 0.3, nCoord);
colors = lines(nCoord);
fig1 = figure; hold on; grid on;
set(gca, 'YScale', 'log');
yline(1, '--k', 'oracle = 1', 'LabelHorizontalAlignment', 'left', 'HandleVisibility', 'off');
boxHandles = gobjects(nCoord,1);
for ci = 1:nCoord
    for bi = 1:nBeh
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
xlim([0.5 nBeh+0.5]); ylim([0.6 10]);
legend(boxHandles, coordNames, 'Location', 'northeast', 'Interpreter', 'tex');
ylabel('system cost / oracle-robust cost  (same trial & behavior)');
title(sprintf('Monte Carlo, noisy surveillance (%d trials): cost normalized by oracle-robust', nTrials));
exportgraphics(fig1, fullfile(outDir, figSub, 'noisyBoxplot.png'));
exportgraphics(fig1, fullfile(outDir, figSub, 'noisyBoxplot.pdf'), 'ContentType', 'vector');

% ---- scatter vs. ratio (same layout as runMonteCarloScenario.m Figure 2) ----
shortNames = regexprep(coordNames, '\s*\(\|\|\\Delta\\lambda\|\|=[0-9.]+\)', '');
fig2 = figure;
yMax = max(sysCost(:), [], 'omitnan') * 1.05;
ax = gobjects(1,nBeh);
for bi = 1:nBeh
    ax(bi) = subplot(1,nBeh,bi); hold on; grid on;
    for ci = 1:nCoord
        scatter(ratio, sysCost(:,ci,bi), 8, colors(ci,:), 'filled', 'MarkerFaceAlpha', 0.35);
    end
    ylim([0 yMax]); xlabel('var(\tau) / \epsilon'); ylabel('True system cost');
    title(behaviorNames{bi});
end
linkaxes(ax, 'xy');
legend(ax(1), shortNames, 'Location', 'northeast');
sgtitle(sprintf('Noisy surveillance: system cost vs. arrival spread / surveillance resolution (%d trials)', nTrials));
exportgraphics(fig2, fullfile(outDir, figSub, 'noisyScatter.png'));
exportgraphics(fig2, fullfile(outDir, figSub, 'noisyScatter.pdf'), 'ContentType', 'vector');
