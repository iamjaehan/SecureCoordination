function [deltaNE, converged, nRounds] = selfInterestedNash(tau, tauTilde, epsVec, sMin, lambda, M, nGrid, maxRounds)
%SELFINTERESTEDNASH Self-interested misreporting (paper Sec. IV.A): each
%   vehicle i in M chooses its own deviation delta_i in [-eps_i, eps_i] to
%   minimize ITS OWN adjustment cost (a_i - tau_i)^2, not the system cost.
%   Since each vehicle's outcome depends on the other liars' reports, the
%   joint behavior is a Nash equilibrium, found by iterated best response:
%
%     start from delta = 0 (everyone honest)
%     repeat: for each i in M, given the others' current delta_{-i},
%             delta_i <- argmin_{|d|<=eps_i} (a_i(d, delta_{-i}) - tau_i)^2
%             (grid search over nGrid points, then fminbnd polish)
%     until no delta_i changes by more than 1e-6, or maxRounds is reached.
%
%   Assumptions: vehicles know the coordination rule, the surveillance
%   center tauTilde, eps, and each other's reports (full information), and
%   schedules follow reorderedSchedule.m (order = sort of reports, then
%   solveSchedule.m with the coordinator's lambda).
%
%   A tie in own cost is broken toward the smaller |delta| (the least lie
%   that achieves it), so a vehicle with nothing to gain stays honest.
%
%   converged = false means best responses cycled; the last iterate is
%   returned and the caller can count how often this happens.

if nargin < 8, maxRounds = 30; end
tau = tau(:); tauTilde = tauTilde(:); epsVec = epsVec(:); M = M(:);
nM = numel(M);
deltaNE = zeros(nM,1);

    function c = ownCost(k, dk, deltaAll)
        d = deltaAll; d(k) = dk;
        tauHat = tau; tauHat(M) = tau(M) + d;
        a = reorderedSchedule(tauHat, tauTilde, epsVec, lambda, sMin);
        c = (a(M(k)) - tau(M(k)))^2;
    end

converged = false;
for nRounds = 1:maxRounds
    maxChange = 0;
    for k = 1:nM
        e = epsVec(M(k));
        grid = linspace(-e, e, nGrid);
        [~, ord] = sort(abs(grid));          % evaluate least lie first: ties -> smallest |delta|
        grid = grid(ord);
        best = inf; dBest = 0;
        for g = grid
            c = ownCost(k, g, deltaNE);
            if c < best - 1e-12, best = c; dBest = g; end
        end
        % polish within one grid cell of the best point
        h = 2*e/(nGrid-1);
        lo = max(-e, dBest - h); hi = min(e, dBest + h);
        if hi > lo
            [dP, cP] = fminbnd(@(x) ownCost(k, x, deltaNE), lo, hi, optimset('Display', 'off'));
            if cP < best - 1e-12, dBest = dP; end
        end
        maxChange = max(maxChange, abs(dBest - deltaNE(k)));
        deltaNE(k) = dBest;
    end
    if maxChange < 1e-6
        converged = true;
        break
    end
end

end
