function [deltaBest, CBest] = worstCaseDelta(tau, deltaBound, A, nGrid, schedFn, polish)
%WORSTCASEDELTA Generic malicious attacker: choose delta_i in
%   [-deltaBound_i, deltaBound_i] for the attacking vehicles A to MAXIMIZE
%   the true system cost sum (a - tau)^2, where a = schedFn(tauHat).
%   Grid search over the box, then fmincon polish (same scheme as
%   ../worstCaseOrderedDelta.m, but the coordinator is any function handle).
%   polish (default true): set false to skip fmincon (faster, grid only).
%   Empty A returns the honest cost.
if nargin < 6, polish = true; end
tau = tau(:); A = A(:); nA = numel(A); deltaBound = deltaBound(:);
    function C = negObj(d)
        tauHat = tau; tauHat(A) = tau(A) + d(:);
        C = -sum((schedFn(tauHat) - tau).^2);
    end
if nA == 0
    deltaBest = zeros(0,1); CBest = sum((schedFn(tau) - tau).^2); return
end
grids = arrayfun(@(k) linspace(-deltaBound(A(k)), deltaBound(A(k)), nGrid), 1:nA, 'UniformOutput', false);
best = inf; deltaBest = zeros(nA,1);
for c = 0:nGrid^nA - 1
    idx = mod(floor(c ./ nGrid.^(0:nA-1)), nGrid) + 1;
    d = arrayfun(@(k) grids{k}(idx(k)), 1:nA)';
    v = negObj(d);
    if v < best, best = v; deltaBest = d; end
end
if ~polish, CBest = -best; return, end
try
    opts = optimoptions('fmincon', 'Display', 'off');
    [dP, vP] = fmincon(@negObj, deltaBest, [], [], [], [], -deltaBound(A), deltaBound(A), [], opts);
    if vP <= best, deltaBest = dP; best = vP; end
catch
end
CBest = -best;
end
