%MAKEEDGECASETIMELINE Timeline figure (same style as the paper's Fig. 1) for
%   one Monte Carlo trial of the main noisy experiment, default trial 596
%   (EDGE_CASES.md, Case A: undetected lie, robust rule removes the damage).
%
%   Top lane : true arrival tau (filled diamond), radar estimate tauTilde
%              (cross) with its +-eps band, malicious reports tauHat
%              (open diamonds + arrows) against each coordinator.
%   Lanes    : assigned times a (diamond) with a slot block of width sMin,
%              for each (behavior, coordinator) pair listed in `rows`.
%   All numbers are recomputed from the trial's random draws exactly as in
%   runMonteCarloScenarioNoisy.m (and checked against the saved costs).
%   Output: for_paper/nrWithRadar (or nrWithoutRadar)/edgeCase<trial>_<coordinator>.{png,pdf}. Meant as an exact-number
%   draft to be restyled by hand.

clearvars -except trial robIdx resultsFile; clc;
if ~exist('trial', 'var'), trial = 596; end   % trial used in the paper
if ~exist('robIdx', 'var'), robIdx = 2; end
if ~exist('resultsFile', 'var')   % paper setting: non-robust uses no radar screening
    resultsFile = 'monteCarloScenarioNoisyResults.mat';   % 'monteCarloScenarioNoisyNRscreenResults.mat' = radar screening for every coordinator
end
% robIdx: robust coordinator, 1 = full confidence, 2 = imprecise-0.3, 3 = imprecise-0.6
robNames = {'full confidence', 'imprecise-0.3', 'imprecise-0.6'};
robTags  = {'FC', 'IP3', 'IP6'};
outName  = {sprintf('edgeCase%d_FC', trial), sprintf('edgeCase%d_Imp03', trial), sprintf('edgeCase%d_Imp06', trial)};
rows = {   % behavior, coordinator ('rb' = robust coordinator above, 'nr' = non-robust), lane label
    'malicious', 'nr', 'Malicious reporting, non-robust'
    'malicious', 'rb', ['Malicious reporting, ' robNames{robIdx}]
    'honest',    'rb', ['Truthful reporting, ' robNames{robIdx}]
    'honest',    'nr', 'Truthful reporting, non-robust'
    };

here   = fileparts(mfilename('fullpath'));

S = load(fullfile(here, resultsFile));
if S.detectNonRobust, sub = 'nrWithRadar'; else, sub = 'nrWithoutRadar'; end
if isfield(S, 'orderMode'), om = S.orderMode; else, om = 'sorted'; end   % landing-order rule of the run
if strcmp(om, 'optimal'), sub = [sub 'OrderOpt']; end
outDir = fullfile(here, 'for_paper', sub);
if ~exist(outDir, 'dir'), mkdir(outDir); end
N = 5; M = S.M; sMin = S.sMin; nGrid = S.nGrid;
xs = RandStream('mt19937ar', 'Seed', 2026);
xiU = randn(xs, N, S.nTrials);
tau = S.tauAll(:, trial); ep = S.epsAll(trial); e = ep * ones(N,1);
tt  = tau + xiU(:, trial) * ep / S.z99;
lam.rb = S.lambdas{robIdx}; lam.nr = S.lambdas{4};
col.rb = robIdx; col.nr = 4;

% ---- compute every lane ----
dMal.rb = worstCaseOrderedDeltaNoisy(tau, tt, e, sMin, lam.rb, M, nGrid, om);
dMal.nr = worstCaseOrderedDeltaNoisy(tau, tt, e, sMin, lam.nr, M, nGrid, om);
nR = size(rows,1); A = zeros(N, nR); J = zeros(1, nR);
for r = 1:nR
    c = rows{r,2}; l = lam.(c);
    if strcmp(rows{r,1}, 'malicious'), d = dMal.(c); else, d = zeros(numel(M),1); end
    th = tau; th(M) = tau(M) + d;
    if any(l < 1) || S.detectNonRobust, fl = abs(th - tt) > e; else, fl = false(N,1); end
    thu = th; thu(fl) = tt(fl); lu = l; lu(fl) = 0;
    A(:,r) = reorderedSchedule(thu, tt, e, lu, sMin, om);
    J(r) = sum((A(:,r) - tau).^2);
    saved = S.sysCost(trial, col.(c), strcmp(S.behaviorNames, rows{r,1}));
    assert(abs(J(r) - saved) < 1e-6, 'lane %d does not match the saved cost', r);
    if any(fl), warning('lane %d: vehicles %s flagged by screening', r, mat2str(find(fl)')); end
end

% ---- print the numbers used ----
fprintf('trial %d, eps = %.4f\n', trial, ep);
fprintf('%-34s %s\n', 'tau', sprintf('%8.3f', tau));
fprintf('%-34s %s\n', 'tauTilde', sprintf('%8.3f', tt));
fprintf('%-34s %s\n', 'tauHat (malicious vs non-robust)', sprintf('%8.3f', tau + accumarray(M, dMal.nr, [N 1])));
fprintf('%-34s %s\n', ['tauHat (malicious vs ' robNames{robIdx} ')'], sprintf('%8.3f', tau + accumarray(M, dMal.rb, [N 1])));
for r = 1:nR, fprintf('%-34s %s   J = %.3f\n', ['a: ' rows{r,3}], sprintf('%8.3f', A(:,r)), J(r)); end

% ---- draw ----
set(groot, 'defaultTextInterpreter', 'latex', 'defaultAxesTickLabelInterpreter', 'latex');
vc = [0.47 0.67 0.19; 0.11 0.53 0.62; 0.80 0.25 0.27; 0.93 0.45 0.13; 0.49 0.18 0.56];  % vehicle colors
xL = floor(min([tau; tt - ep; A(:)]) - 1.2); xR = ceil(max([tau; tt + ep; A(:)]) + 1.2);
yTop = 0; ys = -(1:nR) * 1.25 - 0.4;                    % lane heights
fig = figure('Units', 'inches', 'Position', [1 1 9 2.0 + 1.05*(nR+1)], 'Color', 'w');
ax = axes(fig, 'Position', [0.27 0.04 0.70 0.90]); hold(ax, 'on'); axis(ax, 'off');
lanes = [yTop, ys];
labels = [{'Arrival information'}, rows(:,3)'];
for k = 1:numel(lanes)
    plot(ax, [xL xR], lanes(k)*[1 1], ':k', 'LineWidth', 1.1);
    plot(ax, xR, lanes(k), '>k', 'MarkerFaceColor', 'k', 'MarkerSize', 4);
    text(ax, xL - 0.3, lanes(k), labels{k}, 'HorizontalAlignment', 'right', 'FontSize', 11, 'FontWeight', 'bold');
end
text(ax, xR + 0.2, yTop, 'Time', 'FontSize', 10);

% top lane: reporting range tau_i + U (U = [-eps, eps]), tauTilde, tau, malicious reports
for i = 1:N
    patch(ax, tau(i) + ep*[-1 1 1 -1], yTop + [-0.13 -0.13 0.13 0.13], vc(i,:), ...
        'FaceAlpha', 0.18, 'EdgeColor', vc(i,:), 'EdgeAlpha', 0.5, 'LineStyle', '--');
end
for i = 1:N
    plot(ax, tau(i), yTop, 'd', 'MarkerFaceColor', vc(i,:), 'MarkerEdgeColor', vc(i,:), 'MarkerSize', 10);
    text(ax, tau(i), yTop + 0.32, sprintf('$\\tau_%d$', i), 'HorizontalAlignment', 'center', 'FontSize', 12, 'Color', vc(i,:));
    plot(ax, tau(i)*[1 1], [yTop ys(end)], '--', 'Color', [vc(i,:) 0.6], 'LineWidth', 0.8);
end
rep = {dMal.nr, 0.45, '$\\hat\\tau_{%d}^{\\rm NR}$'; dMal.rb, 1.25, ['$\\hat\\tau_{%d}^{\\rm ' robTags{robIdx} '}$']};
for q = 1:2
    for k = 1:numel(M)
        i = M(k); x = tau(i) + rep{q,1}(k); yq = rep{q,2} + (k-1)*0.33;   % stagger so close reports do not overlap
        if abs(rep{q,1}(k)) < 1e-9, continue, end
        plot(ax, x, yTop, 'd', 'MarkerFaceColor', 'w', 'MarkerEdgeColor', vc(i,:), 'MarkerSize', 10, 'LineWidth', 1.3);
        plot(ax, [tau(i) x], yTop + yq*[1 1], '-', 'Color', vc(i,:), 'LineWidth', 1);   % arrow tau -> tauHat
        if x > tau(i), head = '>'; else, head = '<'; end
        plot(ax, x, yTop + yq, head, 'MarkerFaceColor', vc(i,:), 'MarkerEdgeColor', vc(i,:), 'MarkerSize', 4);
        text(ax, x, yTop + yq + 0.18, sprintf(rep{q,3}, i), 'HorizontalAlignment', 'center', 'FontSize', 10, 'Color', vc(i,:));
    end
end
% radar estimates frontmost: white halo under a colored cross
for i = 1:N
    plot(ax, tt(i), yTop, 'x', 'Color', 'w', 'MarkerSize', 11, 'LineWidth', 4.5);
    plot(ax, tt(i), yTop, 'x', 'Color', vc(i,:), 'MarkerSize', 9, 'LineWidth', 1.8);
end
text(ax, xL + 0.1, yTop - 0.42, sprintf('$\\times$: radar estimate $\\tilde\\tau_i$; band: reporting range $\\tau_i + \\mathcal{U}$, $\\mathcal{U} = [-\\varepsilon, \\varepsilon]$ ($\\varepsilon = %.2f$)', ep), 'FontSize', 9);

% assignment lanes
for r = 1:nR
    for i = 1:N
        patch(ax, A(i,r) + sMin/2*[-1 1 1 -1], ys(r) + [-0.14 -0.14 0.14 0.14], vc(i,:), ...
            'FaceAlpha', 0.35, 'EdgeColor', 'none');
        plot(ax, A(i,r), ys(r), 'd', 'MarkerFaceColor', vc(i,:), 'MarkerEdgeColor', vc(i,:), 'MarkerSize', 10);
        text(ax, A(i,r), ys(r) - 0.36, sprintf('$a_%d$', i), 'HorizontalAlignment', 'center', 'FontSize', 11, 'Color', vc(i,:));
    end
    text(ax, xR + 0.2, ys(r), sprintf('$J = %.2f$', J(r)), 'FontSize', 11);
end
% length references (same time scale as the lanes): eps, 2 eps, s_min
refs = {ep, sprintf('$\\varepsilon = %.2f$', ep); 2*ep, sprintf('$2\\varepsilon = %.2f$', 2*ep); sMin, sprintf('$s_{\\min} = %g$', sMin)};
yRef = ys(end) - 0.95;
text(ax, xL - 0.3, yRef - 0.3, 'Length reference', 'HorizontalAlignment', 'right', 'FontSize', 11);
for k = 1:size(refs,1)
    yk = yRef - (k-1)*0.3; L = refs{k,1};
    plot(ax, xL + [0 L], yk*[1 1], '-k', 'LineWidth', 1.6);
    plot(ax, xL*[1 1], yk + [-0.08 0.08], '-k', 'LineWidth', 1.2);
    plot(ax, (xL+L)*[1 1], yk + [-0.08 0.08], '-k', 'LineWidth', 1.2);
    text(ax, xL + L + 0.15, yk, refs{k,2}, 'FontSize', 10);
end
xlim(ax, [xL - 0.1, xR + 1.6]); ylim(ax, [yRef - 0.85, yTop + 2.0]);

exportgraphics(fig, fullfile(outDir, [outName{robIdx} '.png']), 'Resolution', 300);
exportgraphics(fig, fullfile(outDir, [outName{robIdx} '.pdf']), 'ContentType', 'vector');
fprintf('saved %s\n', fullfile(outDir, [outName{robIdx} '.{png,pdf}']));
