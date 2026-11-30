%PLOTPAPERFIGURES Redraw every figure in for_paper/ from the saved results
%   (no experiment is rerun), in the paper's figure style:
%     - LaTeX interpreter everywhere (serif), method names in \texttt
%     - figure built at its printed size for a ONE-column paper (6.5 in
%       wide) with font sizes in points, so text-to-figure ratio is final
%     - boxes + jittered dots, white diamond = mean, dotted separators
%       between groups, log-y with minor grid, legend on top inside
%     - y-limits from the data, so no point is clipped
%
%   Sources -> outputs (for_paper/):
%     monteCarloScenarioNoisyResults.mat         -> nrWithoutRadar/noisy{Boxplot,Scatter,Gini}
%     monteCarloScenarioNoisyNRscreenResults.mat -> nrWithRadar/noisy{Boxplot,Scatter,Gini}
%     monteCarloScenarioNoisyOrderOpt*Results.mat -> orderOpt*/noisy{Boxplot,DiffBoxplot,Scatter,Gini}
%     (every noisy run also gets noisyDiffBoxplot: paired cost difference vs non-robust)
%     monteCarloScenarioResults.mat         -> exactBoxplot
%     monteCarloScenarioEpsAllocResults.mat -> epsAllocBoxplot, epsAllocScatter
%
%   Scatter plots: raw system cost (not normalized) against the relative
%   surveillance resolution std(tau)/eps: spread of arrivals (inverse
%   congestion) measured in units of the surveillance error band. Larger
%   = finer surveillance relative to congestion. Log x-axis.
%   (plotScatterNormalized is kept below for the normalized variant.)
%
%   Style knobs are collected in the struct `st` below.
%
%   To redraw only some result files, set jobFilter first, e.g.
%       jobFilter = 'OrderOpt'; plotPaperFigures

clearvars -except jobFilter jitterMode outRoot; clc;
here   = fileparts(mfilename('fullpath'));
outDir = fullfile(here, 'for_paper');
if exist('outRoot', 'var'), outDir = outRoot; end   % e.g. a preview folder
if ~exist(outDir, 'dir'), mkdir(outDir); end

st.width     = 6.5;         % in, one-column text width
st.hBox      = 3.8;         % in (includes the legend below the axes)
st.hScat     = 3.4;         % in
st.tick      = 10;          % pt
st.label     = 11;          % pt
st.title     = 11;          % pt
st.legend    = 9;           % pt
st.boxWidth  = 0.15;
st.dotSize   = 1.2;         % box-plot jitter dots
st.medianColor = [0.85 0 0]; % median line inside each box
st.baseIdx   = 4;           % normalize by this coordinator: 4 = Non-robust (effect of robustness), 1 = Oracle (cost of imprecise lambda)
st.dotScat   = 2;           % scatter-plot dots
st.dotAlpha  = 0.25;
st.boxAlpha  = 0.55;        % box face, drawn above the dots
st.jitter    = 'density';   % per-trial spread in the difference and Gini plots: 'uniform' (strip of dots),
                            % 'density' (dots spread by local density, violin-shaped), 'violin' (density outline, no dots)

set(groot, 'defaultTextInterpreter', 'latex');
set(groot, 'defaultAxesTickLabelInterpreter', 'latex');
set(groot, 'defaultLegendInterpreter', 'latex');

jobs = {
    'monteCarloScenarioNoisyResults.mat',         'nrWithoutRadar/noisyBoxplot', 'nrWithoutRadar/noisyScatter'   % non-robust uses no radar screening
    'monteCarloScenarioNoisyNRscreenResults.mat', 'nrWithRadar/noisyBoxplot',    'nrWithRadar/noisyScatter'      % radar screening for every coordinator
    'monteCarloScenarioNoisyOrderOptResults.mat', 'orderOpt/noisyBoxplot', 'orderOpt/noisyScatter'   % landing order optimized, all-pairs separation
    'monteCarloScenarioNoisyOrderOptScreenAwareResults.mat', 'orderOptScreenAware/noisyBoxplot', 'orderOptScreenAware/noisyScatter'   % + liars stay inside the screening band
    'monteCarloScenarioResults.mat',         'exactBoxplot',    ''
    'monteCarloScenarioEpsAllocResults.mat', 'epsAllocBoxplot', 'epsAllocScatter'
    };

if exist('jobFilter', 'var'), jobs = jobs(contains(jobs(:,1), jobFilter), :); end
if exist('jitterMode', 'var'), st.jitter = jitterMode; end
rng(0);   % jitter only
for j = 1:size(jobs,1)
    f = fullfile(here, jobs{j,1});
    if ~exist(f, 'file')
        fprintf('skip (missing): %s\n', jobs{j,1});
        continue
    end
    S = load(f);
    for k = 2:3   % subfolder of each output
        if ~isempty(jobs{j,k}), d = fileparts(fullfile(outDir, jobs{j,k})); if ~exist(d, 'dir'), mkdir(d); end, end
    end
    fiveWay = strcmp(jobs{j,1}, 'monteCarloScenarioNoisyNRscreenResults.mat');
    if fiveWay
        % 5 coordinators: the three robust ones (identical in both runs), non-robust
        % WITHOUT radar screening (baseline, from the main run), non-robust WITH it
        O = load(fullfile(here, 'monteCarloScenarioNoisyResults.mat'));
        S.sysCost = cat(2, S.sysCost(:,1:3,:), O.sysCost(:,4,:), S.sysCost(:,4,:));
        S.vehCost = cat(3, S.vehCost(:,:,1:3,:), O.vehCost(:,:,4,:), S.vehCost(:,:,4,:));
        S.lambdas = [S.lambdas(1:4), S.lambdas(4)];
    end
    [names, shortNames] = coordLabels(S.lambdas);
    if fiveWay
        shortNames{4} = '\texttt{Non-robust}~(no radar)';
        shortNames{5} = '\texttt{Non-robust}~(radar)';
        for ci = 4:5
            names{ci} = sprintf('%s, $\\|\\Delta\\lambda\\|_2=%.2f$', shortNames{ci}, norm(S.lambdas{ci} - S.lambdas{1}));
        end
    end
    if startsWith(jobs{j,1}, 'monteCarloScenarioNoisy')   % noisy figures: Oracle -> Full confidence
        names      = strrep(names,      '\texttt{Oracle}', '\texttt{Full confidence}');
        shortNames = strrep(shortNames, '\texttt{Oracle}', '\texttt{Full confidence}');
    end
    if ~isempty(jobs{j,2})
        plotNormalizedBox(S.sysCost, names, S.behaviorNames, st, fullfile(outDir, jobs{j,2}));
    end
    if ~isempty(jobs{j,3})
        [epsAll, tauAll] = scenarioDraws(S);
        if ~isempty(epsAll)
            res = std(tauAll, 0, 1)' ./ epsAll(:);   % std(tau) / eps, per trial
            plotScatterRaw(S.sysCost, res, shortNames, S.behaviorNames, st, fullfile(outDir, jobs{j,3}));
        end
    end
    % fairness (Gini of per-vehicle costs) when per-vehicle costs are saved
    if isfield(S, 'vehCost') && startsWith(jobs{j,1}, 'monteCarloScenarioNoisy')
        plotGiniBox(giniIndex(S.vehCost), names, S.behaviorNames, st, fullfile(outDir, strrep(jobs{j,2}, 'Boxplot', 'Gini')));
    end
    % paired differences vs the baseline coordinator (noisy runs)
    if startsWith(jobs{j,1}, 'monteCarloScenarioNoisy')
        plotDiffBox(S.sysCost, names, S.behaviorNames, st, fullfile(outDir, strrep(jobs{j,2}, 'Boxplot', 'DiffBoxplot')));
    end
    fprintf('done: %s\n', jobs{j,1});
end

% ------------------------------------------------------------------------

function [names, shortNames] = coordLabels(lambdas)
%Method names in \texttt, plus ||Delta lambda|| relative to the oracle (1st).
shortNames = {'\texttt{Oracle}', '\texttt{Imprecise-0.3}', '\texttt{Imprecise-0.6}', '\texttt{Non-robust}', '\texttt{Non-robust}'};
names = cell(1, numel(lambdas));
for ci = 1:numel(lambdas)
    names{ci} = sprintf('%s~($\\|\\Delta\\lambda\\|_2=%.2f$)', shortNames{ci}, norm(lambdas{ci} - lambdas{1}));
end
shortNames = shortNames(1:numel(lambdas));
end

function s = behaviorLabel(b)
s = [upper(b(1)) b(2:end)];
end

function fig = newFigure(w, h)
fig = figure('Units', 'inches', 'Position', [1 1 w h], 'Color', 'w', ...
    'PaperUnits', 'inches', 'PaperSize', [w h]);
end

function plotNormalizedBox(sysCost, names, behaviorNames, st, outBase)
[nTrials, nCoord, nBeh] = size(sysCost);
normCost = nan(nTrials, nCoord, nBeh);
base = st.baseIdx;
for bi = 1:nBeh
    oc = sysCost(:, base, bi);
    valid = oc > 1e-6;
    for ci = 1:nCoord
        normCost(valid, ci, bi) = sysCost(valid, ci, bi) ./ oc(valid);
    end
end
% y-range from the 0.2/99.8 percentiles of all normalized values, so a
% handful of extreme outliers does not stretch the log axis; the number of
% points left outside is printed.
v = normCost(:); v = v(isfinite(v) & v > 0);
yLo = 10^(floor(10*log10(prctile(v, 0.2)))/10);
yHi = 10^(ceil(10*log10(prctile(v, 99.8)))/10);
fprintf('  %s: y in [%.3g, %.3g], %d of %d points outside\n', outBase, yLo, yHi, ...
    nnz(v < yLo | v > yHi), numel(v));

xC = 1:nBeh; off = linspace(-0.3, 0.3, nCoord);
bw = st.boxWidth * min(1, 4/nCoord);   % narrower boxes when more methods share a group
colors = lines(nCoord);
fig = newFigure(st.width, st.hBox);
ax = axes(fig); hold(ax, 'on'); box(ax, 'on');
ax.FontSize = st.tick; ax.YScale = 'log'; ax.TickLabelInterpreter = 'latex';
ax.YGrid = 'on'; ax.YMinorGrid = 'on'; ax.XGrid = 'off';
ax.GridAlpha = 0.15; ax.MinorGridAlpha = 0.08; ax.LineWidth = 0.8;
for xs = 1.5:1:nBeh-0.5
    xline(ax, xs, ':', 'Color', [0.35 0.35 0.35], 'LineWidth', 0.8, 'HandleVisibility', 'off');
end
yline(ax, 1, '--k', 'LineWidth', 0.6, 'HandleVisibility', 'off');
% Draw in four passes so every box sits on top of ALL dots (including the
% neighboring methods' jitter), mean markers on top of all boxes, and the
% red median line frontmost.
% The baseline normalized by itself is exactly 1: a flat box would render
% outside the axes, so it gets a short reference tick instead of a box.
for pass = 1:4
    for ci = 1:nCoord
        for bi = 1:nBeh
            x = xC(bi) + off(ci);
            vv = normCost(:,ci,bi); vv = vv(~isnan(vv));
            switch pass
                case 1  % dots
                    if ci == base, continue, end
                    scatter(ax, x + (rand(numel(vv),1)-0.5)*0.10, vv, st.dotSize, colors(ci,:), 'filled', ...
                        'MarkerFaceAlpha', st.dotAlpha, 'MarkerEdgeAlpha', st.dotAlpha, 'HandleVisibility', 'off');
                case 2  % boxes
                    if ci == base || iqr(vv) < 1e-9   % a flat box renders outside the axes: draw a tick at the median instead
                        plot(ax, x + [-1 1]*bw/2, median(vv)*[1 1], '-', 'Color', colors(ci,:), ...
                            'LineWidth', 2, 'HandleVisibility', 'off');
                        continue
                    end
                    boxchart(ax, repmat(x, numel(vv), 1), vv, 'BoxFaceColor', colors(ci,:), ...
                        'BoxEdgeColor', colors(ci,:), 'WhiskerLineColor', colors(ci,:), ...
                        'BoxWidth', bw, 'MarkerStyle', 'none', 'LineWidth', 1.2, ...
                        'BoxFaceAlpha', st.boxAlpha, 'HandleVisibility', 'off');
                case 3  % ratio of mean costs, mean(J_c)/mean(J_base); a mean of
                        % per-trial ratios is dominated by the few trials whose
                        % baseline cost is near zero
                    rm = mean(sysCost(:,ci,bi), 'omitnan') / mean(sysCost(:,base,bi), 'omitnan');
                    plot(ax, x, rm, 'd', 'MarkerSize', 3.8, 'MarkerFaceColor', 'w', ...
                        'MarkerEdgeColor', 'k', 'LineWidth', 0.7, 'HandleVisibility', 'off');
                case 4  % median line, red, frontmost (the baseline keeps its colored tick)
                    if ci == base, continue, end
                    plot(ax, x + [-1 1]*bw/2, median(vv)*[1 1], '-', 'Color', st.medianColor, ...
                        'LineWidth', 1.2, 'HandleVisibility', 'off');
            end
        end
    end
end
set(ax, 'XTick', xC, 'XTickLabel', cellfun(@behaviorLabel, behaviorNames, 'UniformOutput', false));
xlim(ax, [0.5 nBeh+0.5]); ylim(ax, [yLo yHi]);
cand = [0.1 0.2 0.5 1 2 5 10 20 50];
yt = cand(cand >= yLo & cand <= yHi);
set(ax, 'YTick', yt, 'YTickLabel', arrayfun(@(t) sprintf('$%g$', t), yt, 'UniformOutput', false));
baseLabel = {'oracle-robust', 'imprecise-0.3', 'imprecise-0.6', 'non-robust'};
ylabel(ax, sprintf('System cost / %s cost', baseLabel{base}), 'FontSize', st.label);
title(ax, 'Normalized System Cost', 'FontSize', st.title);
h = gobjects(nCoord,1);    % legend proxies (same look for every method)
for ci = 1:nCoord
    h(ci) = patch(ax, nan, nan, colors(ci,:), 'FaceAlpha', st.boxAlpha, 'EdgeColor', colors(ci,:), 'LineWidth', 1.2);
end
lg = legend(ax, h, names, 'Location', 'southoutside', 'NumColumns', 2, 'FontSize', st.legend);  % right below the x tick labels
lg.ItemTokenSize = [12 8];
exportgraphics(fig, [outBase '.png'], 'Resolution', 300);
exportgraphics(fig, [outBase '.pdf'], 'ContentType', 'vector');
close(fig);
end

function plotDiffBox(sysCost, names, behaviorNames, st, outBase)
%Paired difference J_sys(coordinator) - J_sys(baseline) per trial, same
%scenario and behavior (linear y, 0 = baseline). The baseline is identically
%0 and is drawn as a short colored tick. Diamond = mean difference
%(= difference of means), red line = median. y-range from the 0.5/99.5
%percentiles; points outside are counted. st.jitter = 'density' spreads the
%dots by their local density (violin-shaped) instead of uniformly.
[~, nCoord, nBeh] = size(sysCost);
base = st.baseIdx;
D = sysCost - sysCost(:, base, :);
others = setdiff(1:nCoord, base);
v = D(:, others, :); v = v(isfinite(v));
yLo = floor(prctile(v, 0.5)); yHi = ceil(prctile(v, 99.5));
fprintf('  %s: y in [%g, %g], %d of %d points outside\n', outBase, yLo, yHi, nnz(v < yLo | v > yHi), numel(v));
xC = 1:nBeh; off = linspace(-0.3, 0.3, nCoord);
bw = st.boxWidth * min(1, 4/nCoord);
colors = lines(nCoord);
fig = newFigure(st.width, st.hBox);
ax = axes(fig); hold(ax, 'on'); box(ax, 'on');
ax.FontSize = st.tick; ax.TickLabelInterpreter = 'latex';
ax.YGrid = 'on'; ax.YMinorGrid = 'on'; ax.XGrid = 'off';
ax.GridAlpha = 0.15; ax.MinorGridAlpha = 0.08; ax.LineWidth = 0.8;
for xs = 1.5:1:nBeh-0.5
    xline(ax, xs, ':', 'Color', [0.35 0.35 0.35], 'LineWidth', 0.8, 'HandleVisibility', 'off');
end
yline(ax, 0, '--k', 'LineWidth', 0.6, 'HandleVisibility', 'off');
for pass = 1:4
    for ci = 1:nCoord
        for bi = 1:nBeh
            x = xC(bi) + off(ci); vv = D(:, ci, bi); vv = vv(isfinite(vv));
            switch pass
                case 1  % dots
                    if ci == base, continue, end
                    drawSpread(ax, x, vv, colors(ci,:), st);
                case 2  % boxes; the baseline (all zeros) gets a tick
                    if ci == base
                        plot(ax, x + [-1 1]*bw/2, [0 0], '-', 'Color', colors(ci,:), 'LineWidth', 2, 'HandleVisibility', 'off');
                        continue
                    end
                    boxchart(ax, repmat(x, numel(vv), 1), vv, 'BoxFaceColor', colors(ci,:), ...
                        'BoxEdgeColor', colors(ci,:), 'WhiskerLineColor', colors(ci,:), ...
                        'BoxWidth', bw, 'MarkerStyle', 'none', 'LineWidth', 1.2, ...
                        'BoxFaceAlpha', st.boxAlpha, 'HandleVisibility', 'off');
                case 3  % mean difference
                    plot(ax, x, mean(vv), 'd', 'MarkerSize', 3.8, 'MarkerFaceColor', 'w', ...
                        'MarkerEdgeColor', 'k', 'LineWidth', 0.7, 'HandleVisibility', 'off');
                case 4  % median
                    if ci == base, continue, end
                    plot(ax, x + [-1 1]*bw/2, median(vv)*[1 1], '-', 'Color', st.medianColor, ...
                        'LineWidth', 1.2, 'HandleVisibility', 'off');
            end
        end
    end
end
set(ax, 'XTick', xC, 'XTickLabel', cellfun(@behaviorLabel, behaviorNames, 'UniformOutput', false));
xlim(ax, [0.5 nBeh+0.5]); ylim(ax, [yLo yHi]);
baseSup = {'FC', 'IP3', 'IP6', 'NR'};
ylabel(ax, sprintf('$J_{\\rm sys} - J_{\\rm sys}^{\\rm %s}$', baseSup{min(base, 4)}), 'FontSize', st.label);
title(ax, 'System Cost Difference', 'FontSize', st.title);
h = gobjects(nCoord, 1);
for ci = 1:nCoord
    h(ci) = patch(ax, nan, nan, colors(ci,:), 'FaceAlpha', st.boxAlpha, 'EdgeColor', colors(ci,:), 'LineWidth', 1.2);
end
lg = legend(ax, h, names, 'Location', 'southoutside', 'NumColumns', 2, 'FontSize', st.legend);
lg.ItemTokenSize = [12 8];
exportgraphics(fig, [outBase '.png'], 'Resolution', 300);
exportgraphics(fig, [outBase '.pdf'], 'ContentType', 'vector');
close(fig);
end

function G = giniIndex(vehCost)
%Gini index of the per-vehicle costs C_i = (a_i - tau_i)^2, per trial,
%coordinator and behavior:
%   G = sum_i sum_j |C_i - C_j| / (2 n^2 C_avg),  C_avg = mean_i C_i
%(G = 0 when every C_i = 0). vehCost is N x nTrials x nCoord x nBeh.
[n, nT, nC, nB] = size(vehCost);
G = nan(nT, nC, nB);
for t = 1:nT
    for c = 1:nC
        for b = 1:nB
            x = vehCost(:, t, c, b); m = mean(x);
            if m > 1e-12
                G(t, c, b) = sum(abs(x - x'), 'all') / (2 * n^2 * m);
            else
                G(t, c, b) = 0;
            end
        end
    end
end
end

function drawSpread(ax, x, vv, c, st)
%Per-trial values behind a box at position x, by st.jitter (see top).
switch st.jitter
    case 'density'
        swarmchart(ax, repmat(x, numel(vv), 1), vv, st.dotSize, c, 'filled', ...
            'XJitter', 'density', 'XJitterWidth', 0.18, ...
            'MarkerFaceAlpha', st.dotAlpha, 'MarkerEdgeAlpha', st.dotAlpha, 'HandleVisibility', 'off');
    case 'violin'
        if numel(unique(vv)) < 3, return, end
        yy = linspace(min(vv), max(vv), 200);
        f = ksdensity(vv, yy);
        hw = 0.09 * f / max(f);                       % half-width, widest point = 0.09
        patch(ax, [x - hw, fliplr(x + hw)], [yy, fliplr(yy)], c, 'FaceAlpha', 0.25, ...
            'EdgeColor', c, 'LineWidth', 0.6, 'HandleVisibility', 'off');
    otherwise
        scatter(ax, x + (rand(numel(vv),1)-0.5)*0.10, vv, st.dotSize, c, 'filled', ...
            'MarkerFaceAlpha', st.dotAlpha, 'MarkerEdgeAlpha', st.dotAlpha, 'HandleVisibility', 'off');
end
end

function plotGiniBox(G, names, behaviorNames, st, outBase)
%Raw Gini index per trial (linear axis, all methods as boxes). Diamond =
%mean Gini; red line = median. For n vehicles G lies in [0, (n-1)/n].
[~, nCoord, nBeh] = size(G);
xC = 1:nBeh; off = linspace(-0.3, 0.3, nCoord);
bw = st.boxWidth * min(1, 4/nCoord);   % narrower boxes when more methods share a group
colors = lines(nCoord);
fig = newFigure(st.width, st.hBox);
ax = axes(fig); hold(ax, 'on'); box(ax, 'on');
ax.FontSize = st.tick; ax.TickLabelInterpreter = 'latex';
ax.YGrid = 'on'; ax.XGrid = 'off'; ax.GridAlpha = 0.15; ax.LineWidth = 0.8;
for xs = 1.5:1:nBeh-0.5
    xline(ax, xs, ':', 'Color', [0.35 0.35 0.35], 'LineWidth', 0.8, 'HandleVisibility', 'off');
end
for pass = 1:4
    for ci = 1:nCoord
        for bi = 1:nBeh
            x = xC(bi) + off(ci);
            vv = G(:,ci,bi); vv = vv(~isnan(vv));
            switch pass
                case 1
                    drawSpread(ax, x, vv, colors(ci,:), st);
                case 2
                    boxchart(ax, repmat(x, numel(vv), 1), vv, 'BoxFaceColor', colors(ci,:), ...
                        'BoxEdgeColor', colors(ci,:), 'WhiskerLineColor', colors(ci,:), ...
                        'BoxWidth', bw, 'MarkerStyle', 'none', 'LineWidth', 1.2, ...
                        'BoxFaceAlpha', st.boxAlpha, 'HandleVisibility', 'off');
                case 3
                    plot(ax, x, mean(vv), 'd', 'MarkerSize', 3.8, 'MarkerFaceColor', 'w', ...
                        'MarkerEdgeColor', 'k', 'LineWidth', 0.7, 'HandleVisibility', 'off');
                case 4
                    plot(ax, x + [-1 1]*bw/2, median(vv)*[1 1], '-', 'Color', st.medianColor, ...
                        'LineWidth', 1.2, 'HandleVisibility', 'off');
            end
        end
    end
end
set(ax, 'XTick', xC, 'XTickLabel', cellfun(@behaviorLabel, behaviorNames, 'UniformOutput', false));
xlim(ax, [0.5 nBeh+0.5]); ylim(ax, [0 0.8]);
set(ax, 'YTick', 0:0.2:0.8, 'YTickLabel', arrayfun(@(t) sprintf('$%.1f$', t), 0:0.2:0.8, 'UniformOutput', false));
ylabel(ax, 'Gini index', 'FontSize', st.label);
title(ax, 'Fairness of Cost Allocation', 'FontSize', st.title);
h = gobjects(nCoord,1);
for ci = 1:nCoord
    h(ci) = patch(ax, nan, nan, colors(ci,:), 'FaceAlpha', st.boxAlpha, 'EdgeColor', colors(ci,:), 'LineWidth', 1.2);
end
lg = legend(ax, h, names, 'Location', 'southoutside', 'NumColumns', 2, 'FontSize', st.legend);
lg.ItemTokenSize = [12 8];
exportgraphics(fig, [outBase '.png'], 'Resolution', 300);
exportgraphics(fig, [outBase '.pdf'], 'ContentType', 'vector');
close(fig);
end

function [epsAll, tauAll] = scenarioDraws(S)
%Per-trial eps and tau. Newer result files store them; older ones are
%reconstructed by replaying the run's main random stream (seed 42, per
%trial: tau (N values), eps (1), random delta (|M| values)) and checked
%against the saved var(tau)/eps.
if isfield(S, 'epsAll') && isfield(S, 'tauAll')
    epsAll = S.epsAll; tauAll = S.tauAll; return
end
N = 5; nT = S.nTrials; nM = numel(S.M);
rs = RandStream('mt19937ar', 'Seed', 42);
epsAll = zeros(nT,1); tauAll = zeros(N, nT);
for t = 1:nT
    tauAll(:,t) = S.tauLow + (S.tauHigh - S.tauLow) * rand(rs, N, 1);
    epsAll(t)   = S.epsLow + (S.epsHigh - S.epsLow) * rand(rs);
    rand(rs, nM, 1);                                   % random-behavior delta
end
err = max(abs(var(tauAll, 0, 1)' ./ epsAll - S.ratio(:)));
if err > 1e-9
    warning('scenario reconstruction does not match saved ratio (err %g); scatter skipped', err);
    epsAll = []; tauAll = [];
end
end

function plotScatterRaw(sysCost, res, shortNames, behaviorNames, st, outBase)
[~, nCoord, nBeh] = size(sysCost);
colors = lines(nCoord);
yMax = max(sysCost(:), [], 'omitnan') * 1.05;
fig = newFigure(st.width, st.hScat);
tl = tiledlayout(fig, 1, nBeh, 'TileSpacing', 'compact', 'Padding', 'compact');
ax = gobjects(1, nBeh);
for bi = 1:nBeh
    ax(bi) = nexttile(tl); hold(ax(bi), 'on'); box(ax(bi), 'on');
    ax(bi).FontSize = st.tick; ax(bi).TickLabelInterpreter = 'latex'; ax(bi).XScale = 'log';
    ax(bi).YGrid = 'on'; ax(bi).XGrid = 'on'; ax(bi).GridAlpha = 0.15; ax(bi).LineWidth = 0.8;
    for ci = 1:nCoord
        scatter(ax(bi), res, sysCost(:,ci,bi), st.dotScat, colors(ci,:), 'filled', 'MarkerFaceAlpha', 0.35);
    end
    ylim(ax(bi), [0 yMax]);
    xlim(ax(bi), [10^(floor(10*log10(min(res)))/10), 10^(ceil(10*log10(max(res)))/10)]);
    xc = [0.5 1 2 5 10 20];
    xt = xc(xc >= min(res) & xc <= max(res));
    set(ax(bi), 'XTick', xt, 'XTickLabel', arrayfun(@(t) sprintf('$%g$', t), xt, 'UniformOutput', false));
    title(ax(bi), behaviorLabel(behaviorNames{bi}), 'FontSize', st.label);
    if bi == 1, ylabel(ax(bi), 'System cost', 'FontSize', st.label); end
end
linkaxes(ax, 'xy');
xlabel(tl, '$\mathrm{std}(\tau)/\varepsilon$', 'Interpreter', 'latex', 'FontSize', st.label);
lg = legend(ax(1), shortNames, 'FontSize', st.legend, 'Orientation', 'horizontal');
if nCoord > 4, lg.NumColumns = 3; end
lg.Layout.Tile = 'north';
lg.ItemTokenSize = [12 8];
exportgraphics(fig, [outBase '.png'], 'Resolution', 300);
exportgraphics(fig, [outBase '.pdf'], 'ContentType', 'vector');
close(fig);
end

function plotScatterNormalized(sysCost, res, shortNames, behaviorNames, st, outBase)
[~, nCoord, nBeh] = size(sysCost);
base = st.baseIdx;
others = setdiff(1:nCoord, base);
colors = lines(nCoord);
R = sysCost(:, others, :) ./ sysCost(:, base, :);          % per-trial ratio to the baseline
v = R(:); v = v(isfinite(v) & v > 0);
yLo = 10^(floor(10*log10(prctile(v, 0.5)))/10);
yHi = 10^(ceil(10*log10(prctile(v, 99.5)))/10);
edges = prctile(res, linspace(0, 100, 9));                 % 8 equal-count bins for the trend
fig = newFigure(st.width, st.hScat);
tl = tiledlayout(fig, 1, nBeh, 'TileSpacing', 'compact', 'Padding', 'compact');
ax = gobjects(1, nBeh); hTrend = gobjects(1, numel(others));
baseLabel = {'oracle-robust', 'imprecise-0.3', 'imprecise-0.6', 'non-robust'};
fprintf('  %s: Spearman rho(ratio to %s, eps/std(tau))\n', outBase, baseLabel{base});
for bi = 1:nBeh
    ax(bi) = nexttile(tl); hold(ax(bi), 'on'); box(ax(bi), 'on');
    ax(bi).FontSize = st.tick; ax(bi).TickLabelInterpreter = 'latex'; ax(bi).YScale = 'log'; ax(bi).XScale = 'log';
    ax(bi).YGrid = 'on'; ax(bi).XGrid = 'on'; ax(bi).GridAlpha = 0.15; ax(bi).LineWidth = 0.8;
    yline(ax(bi), 1, '--k', 'LineWidth', 0.6, 'HandleVisibility', 'off');
    for k = 1:numel(others)
        ci = others(k); r = R(:,k,bi);
        scatter(ax(bi), res, r, st.dotScat, colors(ci,:), 'filled', 'MarkerFaceAlpha', 0.25, 'HandleVisibility', 'off');
    end
    for k = 1:numel(others)
        ci = others(k); r = R(:,k,bi);
        xm = nan(1, numel(edges)-1); ym = xm;
        for e = 1:numel(edges)-1
            in = res >= edges(e) & res <= edges(e+1) & isfinite(r);
            xm(e) = median(res(in)); ym(e) = median(r(in));
        end
        hTrend(k) = plot(ax(bi), xm, ym, '-o', 'Color', colors(ci,:), 'LineWidth', 1.4, ...
            'MarkerSize', 3, 'MarkerFaceColor', colors(ci,:));
        ok = isfinite(r);
        fprintf('    %-16s %-24s rho = %+.2f\n', behaviorNames{bi}, regexprep(shortNames{ci}, '\\texttt\{(.*)\}', '$1'), ...
            corr(res(ok), r(ok), 'type', 'Spearman'));
    end
    ylim(ax(bi), [yLo yHi]);
    xlim(ax(bi), [10^(floor(10*log10(min(res)))/10), 10^(ceil(10*log10(max(res)))/10)]);
    xc = [0.05 0.1 0.2 0.5 1 2];
    xt = xc(xc >= min(res) & xc <= max(res));
    set(ax(bi), 'XTick', xt, 'XTickLabel', arrayfun(@(t) sprintf('$%g$', t), xt, 'UniformOutput', false));
    cand = [0.1 0.2 0.5 1 2 5 10];
    yt = cand(cand >= yLo & cand <= yHi);
    set(ax(bi), 'YTick', yt, 'YTickLabel', arrayfun(@(t) sprintf('$%g$', t), yt, 'UniformOutput', false));
    title(ax(bi), behaviorLabel(behaviorNames{bi}), 'FontSize', st.label);
    if bi == 1, ylabel(ax(bi), sprintf('System cost / %s cost', baseLabel{base}), 'FontSize', st.label); end
end
linkaxes(ax, 'xy');
xlabel(tl, '$\varepsilon/\mathrm{std}(\tau)$', 'Interpreter', 'latex', 'FontSize', st.label);
lg = legend(ax(1), hTrend, shortNames(others), 'FontSize', st.legend, 'Orientation', 'horizontal');
lg.Layout.Tile = 'north';
lg.ItemTokenSize = [14 8];
exportgraphics(fig, [outBase '.png'], 'Resolution', 300);
exportgraphics(fig, [outBase '.pdf'], 'ContentType', 'vector');
close(fig);
end
