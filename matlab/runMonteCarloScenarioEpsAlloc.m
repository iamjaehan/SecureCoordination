%RUNMONTECARLOSCENARIOEPSALLOC Same Monte Carlo design as
%   runMonteCarloScenario.m, but the coordinator now jointly optimizes
%   (a, eps) under a fixed total surveillance budget (solveScheduleAllocateEps.m
%   via reorderedScheduleAllocateEps.m) instead of using a fixed uniform
%   eps for every vehicle:
%
%     tau_i     ~ Uniform(tauLow, tauHigh), iid per vehicle, NOT sorted
%     epsVal    ~ Uniform(epsLow, epsHigh), ONE shared draw per trial --
%                 used as (a) the ATTACKER's nominal delta bound (same
%                 role as before, so the attack model is unchanged) and
%                 (b) to size the coordinator's total budget
%                 epsTotal = N*epsVal (so the "average" resolution matches
%                 the fixed-eps experiment's eps exactly, but the
%                 coordinator may now redistribute it across vehicles)
%     sMin      fixed at 2
%
%   Same 4 coordinators (oracle/imprecise0.3/imprecise0.6/non-robust) and
%   3 behaviors (malicious/random/honest) as runMonteCarloScenario.m --
%   malicious now searches for the worst delta_M against the eps-allocating
%   coordinator via worstCaseOrderedDeltaEpsAlloc.m.
%
%   NOTE ON SCALE: solveScheduleAllocateEps.m solves 2^N=32 QPs per call
%   (vs. 1 for solveSchedule.m), making the malicious-behavior worst-case
%   search roughly an order of magnitude slower. nTrials and nGrid are
%   reduced from the fixed-eps MC run (1000/15) to keep total runtime
%   reasonable; see the printed timing.
%
%   Output (to match the fixed-eps run's key figures):
%     epsAllocBoxplot.{png,pdf} -- cost normalized by
%       oracle-robust's cost in the SAME trial & behavior (log y-axis,
%       ylim [0.6 10], same convention as replotMonteCarloNormalized.m)
%     epsAllocScatter.{png,pdf} -- cost vs. var(tau)/epsVal,
%       one subplot per behavior, coordinators overlaid by color

clear; clc;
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

tauLow = 0; tauHigh = 10;
epsLow = 0.25; epsHigh = 1.25;
nGrid   = 9;
nTrials = 300;

rng(42);

sysCost = nan(nTrials, nCoord, 3);
ratio   = nan(nTrials, 1);

t0 = tic;
for trial = 1:nTrials
    tau    = tauLow + (tauHigh-tauLow)*rand(N,1);
    epsVal = epsLow + (epsHigh-epsLow)*rand();
    epsVec = epsVal * ones(N,1);      % attacker's nominal delta bound
    epsTotal = N * epsVal;            % coordinator's total allocation budget
    ratio(trial) = var(tau) / epsVal;

    randDelta = (2*rand(numel(M),1)-1) .* epsVec(M);

    for ci = 1:nCoord
        lambda = lambdas{ci};
        deltaWorst = worstCaseOrderedDeltaEpsAlloc(tau, epsVec, sMin, lambda, M, nGrid, epsTotal);

        for bi = 1:3
            switch behaviorNames{bi}
                case 'malicious', deltaM = deltaWorst;
                case 'random',    deltaM = randDelta;
                case 'honest',    deltaM = zeros(numel(M),1);
            end
            tauHat = tau; tauHat(M) = tau(M) + deltaM;
            a = reorderedScheduleAllocateEps(tauHat, tau, lambda, sMin, epsTotal);
            sysCost(trial, ci, bi) = trueCost(a, tau);
        end
    end

    if mod(trial, 25) == 0
        fprintf('trial %d/%d done (%.1f sec elapsed)\n', trial, nTrials, toc(t0));
    end
end
fprintf('Total time: %.1f sec\n', toc(t0));

here = fileparts(mfilename('fullpath'));
save(fullfile(here, 'monteCarloScenarioEpsAllocResults.mat'), ...
    'sysCost', 'ratio', 'coordNames', 'behaviorNames', 'lambdas', 'M', 'sMin', ...
    'tauLow', 'tauHigh', 'epsLow', 'epsHigh', 'nTrials', 'nGrid');

outDir = fullfile(here, 'for_paper');   % paper figures live here, overwritten on rerun
if ~exist(outDir, 'dir'), mkdir(outDir); end

% ---- normalized boxplot: cost / oracle-robust cost, same trial & behavior ----
zeroTol = 1e-6;
normCost = nan(nTrials, nCoord, 3);
nDropped = zeros(1,3);
for bi = 1:3
    oracleCost = sysCost(:, oracleIdx, bi);
    valid = oracleCost > zeroTol;
    nDropped(bi) = nTrials - nnz(valid);
    for ci = 1:nCoord
        normCost(valid, ci, bi) = sysCost(valid, ci, bi) ./ oracleCost(valid);
    end
end
fprintf('Trials dropped per behavior (oracle cost ~0): malicious=%d, random=%d, honest=%d (of %d)\n', ...
    nDropped(1), nDropped(2), nDropped(3), nTrials);

xCenters     = 1:3;
groupOffsets = linspace(-0.3, 0.3, nCoord);
boxWidth     = 0.16;
jitterHalf   = 0.06;
colors = lines(nCoord);

fig3 = figure; hold on; grid on;
set(gca, 'YScale', 'log');
yline(1, '--k', 'oracle = 1', 'LabelHorizontalAlignment', 'left', 'HandleVisibility', 'off');
boxHandles = gobjects(nCoord,1);
for ci = 1:nCoord
    for bi = 1:3
        x = xCenters(bi) + groupOffsets(ci);
        v = normCost(:,ci,bi);
        v = v(~isnan(v));
        h = boxchart(repmat(x, numel(v), 1), v, ...
            'BoxFaceColor', colors(ci,:), 'BoxWidth', boxWidth, 'MarkerStyle', 'none');
        if bi == 1
            boxHandles(ci) = h;
        end
        jitterX = x + (rand(numel(v),1)-0.5)*2*jitterHalf;
        scatter(jitterX, v, 6, colors(ci,:), 'filled', 'MarkerFaceAlpha', 0.25, 'MarkerEdgeAlpha', 0.25);
    end
end
set(gca, 'XTick', xCenters, 'XTickLabel', behaviorNames);
xlim([1-0.5, 3+0.5]);
ylim([0.6 10]);
legend(boxHandles, coordNames, 'Location', 'northeast', 'Interpreter', 'tex');
ylabel('system cost / oracle-robust cost  (same trial & behavior)');
title(sprintf('Eps-allocation MC (%d trials): cost normalized by oracle-robust', nTrials));

exportgraphics(fig3, fullfile(outDir, 'epsAllocBoxplot.png'));
exportgraphics(fig3, fullfile(outDir, 'epsAllocBoxplot.pdf'), 'ContentType', 'vector');

% ---- scatter vs. ratio=var(tau)/eps, one subplot per behavior ----
shortNames = regexprep(coordNames, '\s*\(\|\|\\Delta\\lambda\|\|=[0-9.]+\)', '');
fig4 = figure;
yMax = max(sysCost(:), [], 'omitnan') * 1.05;
axHandles = gobjects(1,3);
for bi = 1:3
    axHandles(bi) = subplot(1,3,bi); hold on; grid on;
    for ci = 1:nCoord
        scatter(ratio, sysCost(:,ci,bi), 8, colors(ci,:), 'filled', 'MarkerFaceAlpha', 0.35);
    end
    ylim([0 yMax]);
    xlabel('var(\tau) / \epsilon');
    ylabel('True system cost');
    title(behaviorNames{bi});
end
linkaxes(axHandles, 'xy');
subplot(1,3,1);
legend(shortNames, 'Location', 'northeast');
sgtitle(sprintf('Eps-allocation MC: system cost vs. arrival spread / surveillance resolution (%d trials)', nTrials));

exportgraphics(fig4, fullfile(outDir, 'epsAllocScatter.png'));
exportgraphics(fig4, fullfile(outDir, 'epsAllocScatter.pdf'), 'ContentType', 'vector');
