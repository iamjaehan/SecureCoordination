%MAKECONCEPTTIMELINE Concept figure for the paper: one hand-picked scenario
%   drawn on a time axis, showing WHY robust coordination helps against a
%   malicious report but costs something when everyone is honest.
%
%   Two columns (behavior of the misreporting set M): malicious | honest.
%   Three lanes per column:
%     reports    : true ETA tau (circle), surveillance band tauTilde +- eps
%                  (gray), reported ETA tauHat (triangle + arrow, M only)
%     non-robust : assigned landing time a (square), lambda = 1 for all
%     robust     : assigned landing time a, lambda_M = 0 (oracle)
%   Horizontal segments tau_i -> a_i show each vehicle's delay/advance;
%   the number above each square is its landing slot (order from sorting
%   tauHat). C on the right is the true system cost sum_i (a_i-tau_i)^2.
%
%   The scenario was picked (random search over tau) so that the worst-case
%   attack actually REORDERS the queue (V2 cuts in front of V1) and the
%   robust/non-robust trade-off is visible in both columns. The malicious
%   delta is the true cost-maximizing one (worstCaseOrderedDelta.m),
%   computed separately for each coordinator. Surveillance is noise-free
%   (tauTilde = tau), same as the Monte Carlo experiments.

clear; clc;
here   = fileparts(mfilename('fullpath'));
outDir = fullfile(here, 'for_paper');
if ~exist(outDir, 'dir'), mkdir(outDir); end

tau      = [10.3; 11.0; 13.7; 17.1; 19.2];
N        = numel(tau);
M        = [2; 4];
sMin     = 2;
epsVec   = 0.75 * ones(N,1);
tauTilde = tau;

lamNR = ones(N,1);
lamR  = ones(N,1); lamR(M) = 0;
nGrid = 41;

dNR = worstCaseOrderedDelta(tau, epsVec, sMin, lamNR, M, nGrid);
dR  = worstCaseOrderedDelta(tau, epsVec, sMin, lamR,  M, nGrid);

behaviors = {'malicious', 'honest'};
deltas    = {{dNR, dR}, {zeros(numel(M),1), zeros(numel(M),1)}};
coordLam  = {lamNR, lamR};
laneY     = [2, 1];            % non-robust lane, robust lane
reportY   = 3;

isM    = false(N,1); isM(M) = true;
cHon   = [0.30 0.45 0.70];
cMal   = [0.80 0.15 0.15];
cBand  = [0.85 0.85 0.85];
vColor = @(i) cHon * ~isM(i) + cMal * isM(i);

% precompute schedules for shared x-limits
res = struct();
allX = [tau - epsVec; tau + epsVec];
for bi = 1:2
    for ci = 1:2
        d = deltas{bi}{ci};
        tauHat = tau; tauHat(M) = tau(M) + d;
        [a, order] = reorderedSchedule(tauHat, tauTilde, epsVec, coordLam{ci}, sMin);
        slot = zeros(N,1); slot(order) = 1:N;
        res(bi,ci).tauHat = tauHat;
        res(bi,ci).a      = a;
        res(bi,ci).slot   = slot;
        res(bi,ci).C      = trueCost(a, tau);
        allX = [allX; a; tauHat]; %#ok<AGROW>
        fprintf('%-9s %-10s delta_M=[%s]  order=[%s]  C=%.3f\n', behaviors{bi}, ...
            ternary(ci==1,'non-robust','robust'), num2str(d', '%.2f '), num2str(order'), res(bi,ci).C);
    end
end
xl = [min(allX) - 0.8, max(allX) + 2.6];

fig = figure('Position', [100 100 1200 420]);
tl = tiledlayout(1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

for bi = 1:2
    ax = nexttile; hold(ax, 'on');

    for i = 1:N
        xline(ax, tau(i), ':', 'Color', [0.75 0.75 0.75], 'HandleVisibility', 'off');
    end

    % ---- reports lane ----
    for i = 1:N   % bands first so overlapping bands never hide a circle
        patch(ax, tau(i) + epsVec(i)*[-1 1 1 -1], reportY + 0.13*[-1 -1 1 1], cBand, ...
            'EdgeColor', 'none', 'FaceAlpha', 0.6, 'HandleVisibility', 'off');
    end
    for i = 1:N
        plot(ax, tau(i), reportY, 'o', 'MarkerSize', 7, 'MarkerFaceColor', 'w', ...
            'MarkerEdgeColor', vColor(i), 'LineWidth', 1.5, 'HandleVisibility', 'off');
        text(ax, tau(i), reportY + 0.32, sprintf('V%d', i), 'HorizontalAlignment', 'center', ...
            'Color', vColor(i), 'FontWeight', 'bold');
    end
    th = res(bi,1).tauHat;
    for i = M'
        if abs(th(i) - tau(i)) > 1e-9
            plot(ax, [tau(i) th(i)], [reportY reportY] - 0.22, '-', 'Color', cMal, ...
                'LineWidth', 1.2, 'HandleVisibility', 'off');
        end
        plot(ax, th(i), reportY - 0.22, 'v', 'MarkerSize', 7, 'MarkerFaceColor', cMal, ...
            'MarkerEdgeColor', cMal, 'HandleVisibility', 'off');
    end
    if any(abs(res(bi,2).tauHat - th) > 1e-9)
        % robust coordinator faces a different worst-case report
        for i = M'
            plot(ax, res(bi,2).tauHat(i), reportY - 0.22, 'v', 'MarkerSize', 7, ...
                'MarkerEdgeColor', cMal, 'HandleVisibility', 'off');
        end
    end

    % ---- assigned-time lanes ----
    for ci = 1:2
        y = laneY(ci);
        a = res(bi,ci).a;
        for i = 1:N
            plot(ax, [tau(i) a(i)], [y y], '-', 'Color', vColor(i), 'LineWidth', 2.5, ...
                'HandleVisibility', 'off');
            plot(ax, a(i), y, 's', 'MarkerSize', 8, 'MarkerFaceColor', vColor(i), ...
                'MarkerEdgeColor', 'k', 'HandleVisibility', 'off');
            text(ax, a(i), y + 0.25, sprintf('%d', res(bi,ci).slot(i)), ...
                'HorizontalAlignment', 'center', 'FontSize', 9);
        end
        text(ax, xl(2) - 0.15, y, sprintf('C = %.2f', res(bi,ci).C), ...
            'HorizontalAlignment', 'right', 'FontWeight', 'bold');
    end

    xlim(ax, xl); ylim(ax, [0.4 3.7]);
    set(ax, 'YTick', [1 2 3], 'YTickLabel', ...
        {'robust (\lambda_M=0)', 'non-robust (\lambda=1)', 'reports'}, 'YGrid', 'off');
    xlabel(ax, 'time');
    dShow = deltas{bi}{1};
    title(ax, sprintf('%s:  \\delta_{M} = [%s]', behaviors{bi}, strjoin(compose('%+.2f', dShow'), ', ')));
    box(ax, 'on');
end

% legend with proxy handles
ax = nexttile(1);
h = gobjects(5,1);
h(1) = plot(ax, nan, nan, 'o', 'MarkerFaceColor', 'w', 'MarkerEdgeColor', [0.3 0.3 0.3], 'LineWidth', 1.5);
h(2) = patch(ax, nan, nan, cBand, 'EdgeColor', 'none');
h(3) = plot(ax, nan, nan, 'v', 'MarkerFaceColor', cMal, 'MarkerEdgeColor', cMal);
h(4) = plot(ax, nan, nan, 's', 'MarkerFaceColor', [0.5 0.5 0.5], 'MarkerEdgeColor', 'k');
h(5) = plot(ax, nan, nan, '-', 'Color', cMal, 'LineWidth', 2.5);
lg = legend(h, {'true ETA \tau', 'surveillance \tau \pm \epsilon', 'reported ETA \tau+\delta', ...
    'assigned time a (number = slot)', 'misreporting vehicle (M)'}, ...
    'Orientation', 'horizontal', 'Interpreter', 'tex');
lg.Layout.Tile = 'south';

exportgraphics(fig, fullfile(outDir, 'conceptTimeline.png'), 'Resolution', 300);
exportgraphics(fig, fullfile(outDir, 'conceptTimeline.pdf'), 'ContentType', 'vector');

function out = ternary(c, a, b)
if c, out = a; else, out = b; end
end
