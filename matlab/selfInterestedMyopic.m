function delta = selfInterestedMyopic(tau, tauTilde, epsVec, sMin, lambda, M, nGrid, orderMode)
%SELFINTERESTEDMYOPIC Self-interested misreporting as a MYOPIC best
%   response: each vehicle i in M picks
%
%       delta_i = argmin_{|d| <= eps_i} ( a_i(d, delta_{-i} = 0) - tau_i )^2
%
%   i.e. it minimizes its own adjustment cost assuming every other vehicle
%   reports truthfully, and all vehicles in M then report simultaneously.
%   No iteration, so there is no convergence issue; the joint profile is
%   not an equilibrium in general (two vehicles may aim for the same slot).
%   Vehicles only need to know the coordination rule (reorderedSchedule.m
%   with the coordinator's lambda), eps and the surveillance center.
%
%   Best response: grid search over nGrid points (ties -> smallest |d|, so
%   a vehicle with nothing to gain stays truthful), then fminbnd within one
%   grid cell.

if nargin < 8, orderMode = 'sorted'; end   % passed to reorderedSchedule
tau = tau(:); tauTilde = tauTilde(:); epsVec = epsVec(:); M = M(:);
nM = numel(M);
delta = zeros(nM,1);

    function c = ownCost(k, dk)
        tauHat = tau; tauHat(M(k)) = tau(M(k)) + dk;     % others truthful
        a = reorderedSchedule(tauHat, tauTilde, epsVec, lambda, sMin, orderMode);
        c = (a(M(k)) - tau(M(k)))^2;
    end

for k = 1:nM
    e = epsVec(M(k));
    grid = linspace(-e, e, nGrid);
    [~, ord] = sort(abs(grid));
    grid = grid(ord);
    cBest = inf; dBest = 0;
    for g = grid
        c = ownCost(k, g);
        if c < cBest - 1e-12, cBest = c; dBest = g; end
    end
    h = 2*e/(nGrid-1);
    lo = max(-e, dBest - h); hi = min(e, dBest + h);
    if hi > lo
        [dP, cP] = fminbnd(@(x) ownCost(k, x), lo, hi, optimset('Display', 'off'));
        if cP < cBest - 1e-12, dBest = dP; end
    end
    delta(k) = dBest;
end

end
