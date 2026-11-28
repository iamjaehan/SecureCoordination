function [delta, converged, nIter, gap] = selfInterestedLearning(tau, tauTilde, epsVec, sMin, lambda, M, nGrid, maxIter, alpha0, tol)
%SELFINTERESTEDLEARNING Self-interested misreporting found by a damped
%   best-response learning rule (continuous analog of the score update in
%   the paper's Sec. V, Eq. 19). All vehicles in M update SIMULTANEOUSLY:
%
%     delta_i(k+1) = delta_i(k) + alpha_k * ( BR_i(delta_{-i}(k)) - delta_i(k) )
%     BR_i(delta_{-i}) = argmin_{|d| <= eps_i} (a_i(d, delta_{-i}) - tau_i)^2
%     alpha_k = alpha0 / sqrt(k)        (decreasing step)
%
%   starting from truthful reporting (delta = 0), until
%   max_i |delta_i(k+1) - delta_i(k)| < tol or maxIter is reached.
%
%   Because the landing order is the sort of the reports, BR_i can jump
%   discontinuously where two reports swap order, and a pure-strategy
%   equilibrium need not exist. A fixed point of the update satisfies
%   delta = BR(delta), i.e. is a Nash equilibrium, but the damped iterates
%   can also settle at such a jump without being one. Therefore the
%   equilibrium gap is returned and should be reported:
%
%     gap = max_i [ J_i(delta) - min_{|d|<=eps_i} J_i(d, delta_{-i}) ] >= 0
%
%   gap ~ 0 means delta is a (numerical) Nash equilibrium.
%
%   Best responses: grid search over nGrid points (ties -> smallest |d|),
%   then fminbnd within one grid cell. Vehicles are assumed to know the
%   rule, eps, the surveillance center and each other's reports.

if nargin < 8  || isempty(maxIter), maxIter = 60;   end
if nargin < 9  || isempty(alpha0),  alpha0  = 0.5;  end
if nargin < 10 || isempty(tol),     tol     = 1e-4; end
tau = tau(:); tauTilde = tauTilde(:); epsVec = epsVec(:); M = M(:);
nM = numel(M);
delta = zeros(nM,1);

    function c = ownCost(k, dk, deltaAll)
        d = deltaAll; d(k) = dk;
        tauHat = tau; tauHat(M) = tau(M) + d;
        a = reorderedSchedule(tauHat, tauTilde, epsVec, lambda, sMin);
        c = (a(M(k)) - tau(M(k)))^2;
    end

    function [dBest, cBest] = bestResponse(k, deltaAll)
        e = epsVec(M(k));
        grid = linspace(-e, e, nGrid);
        [~, ord] = sort(abs(grid));
        grid = grid(ord);
        cBest = inf; dBest = 0;
        for g = grid
            c = ownCost(k, g, deltaAll);
            if c < cBest - 1e-12, cBest = c; dBest = g; end
        end
        h = 2*e/(nGrid-1);
        lo = max(-e, dBest - h); hi = min(e, dBest + h);
        if hi > lo
            [dP, cP] = fminbnd(@(x) ownCost(k, x, deltaAll), lo, hi, optimset('Display', 'off'));
            if cP < cBest - 1e-12, dBest = dP; cBest = cP; end
        end
    end

converged = false;
for nIter = 1:maxIter
    br = zeros(nM,1);
    for k = 1:nM
        br(k) = bestResponse(k, delta);
    end
    step = (alpha0 / sqrt(nIter)) * (br - delta);
    delta = delta + step;
    if max(abs(step)) < tol
        converged = true;
        break
    end
end

gap = 0;
for k = 1:nM
    [~, cBR] = bestResponse(k, delta);
    gap = max(gap, ownCost(k, delta(k), delta) - cBR);
end

end
