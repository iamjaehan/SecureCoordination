function replayTrial(trials)
%REPLAYTRIAL Print the full state of given Monte Carlo trials of the main
%   noisy experiment (runMonteCarloScenarioNoisy.m): tau, surveillance
%   error xi and estimate tauTilde, and for Full confidence (oracle lambda)
%   and Non-robust under malicious and honest reporting the misreport,
%   screening result, landing order, assigned times a and per-vehicle cost.
%   The recomputed system cost is checked against the saved result.
%
%   Example: replayTrial([596 413 565])

here = fileparts(mfilename('fullpath'));
S = load(fullfile(here, 'monteCarloScenarioNoisyResults.mat'));
N = 5; M = S.M; sMin = S.sMin; nGrid = S.nGrid;
xs = RandStream('mt19937ar', 'Seed', 2026);
xiU = randn(xs, N, S.nTrials);                 % same stream as the experiment
lams = {S.lambdas{1}, S.lambdas{4}}; cn = {'Full confidence', 'Non-robust'}; ci = [1 4];
f = @(v) sprintf('%9.4f', v);
for t = trials(:)'
    tau = S.tauAll(:,t); ep = S.epsAll(t); e = ep*ones(N,1);
    xi = xiU(:,t) * ep / S.z99; tt = tau + xi;
    fprintf('\n===== trial %d =====\neps = %.4f  sigma = %.4f  std(tau)/eps = %.3f\n', t, ep, ep/S.z99, std(tau)/ep);
    fprintf('tau      %s\nxi       %s\ntauTilde %s\n', f(tau), f(xi), f(tt));
    for c = 1:2
        lam = lams{c};
        for b = {'malicious', 'honest'}
            if strcmp(b{1}, 'malicious')
                d = worstCaseOrderedDeltaNoisy(tau, tt, e, sMin, lam, M, nGrid);
            else
                d = zeros(numel(M),1);
            end
            th = tau; th(M) = tau(M) + d;
            if any(lam < 1), fl = abs(th - tt) > e; else, fl = false(N,1); end
            thu = th; thu(fl) = tt(fl); lu = lam; lu(fl) = 0;
            a = reorderedSchedule(thu, tt, e, lu, sMin); [~, ord] = sort(thu);
            bi = find(strcmp(S.behaviorNames, b{1}));
            fprintf('-- %s / %s: delta_M = %s, flagged = %s\n', cn{c}, b{1}, mat2str(d', 4), mat2str(find(fl)'));
            fprintf('   tauHat %s\n   order  %s\n   a      %s\n   a-tau  %s\n   C_i    %s   J = %.4f (saved %.4f)\n', ...
                f(th), mat2str(ord'), f(a), f(a - tau), f((a - tau).^2), sum((a - tau).^2), S.sysCost(t, ci(c), bi));
        end
    end
end
end
