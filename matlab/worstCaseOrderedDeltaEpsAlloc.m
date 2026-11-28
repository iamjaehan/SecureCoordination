function [deltaBest, CBest] = worstCaseOrderedDeltaEpsAlloc(tau, epsVecAttack, sMin, lambda, M, nGrid, epsTotal)
%WORSTCASEORDEREDDELTAEPSALLOC Like worstCaseOrderedDelta.m, but the
%   coordinator computes its schedule via the eps-ALLOCATING solver
%   (reorderedScheduleAllocateEps.m, budget epsTotal) instead of a fixed
%   uniform eps.
%
%   epsVecAttack still bounds the attacker's own delta_i in [-eps_i,eps_i]
%   -- this is the scenario's nominal/ambient surveillance-consistency
%   bound (the same per-trial value used to size epsTotal = N*epsVal),
%   independent of how the coordinator later chooses to REDISTRIBUTE its
%   total budget across vehicles. Tying the attacker's bound instead to
%   the coordinator's own realized (reallocated) eps_i would create a
%   circular fixed-point problem (the coordinator's allocation depends on
%   the attack, which would depend on the allocation); using the fixed
%   nominal bound avoids that and keeps this directly comparable to the
%   fixed-eps experiments.

tau          = tau(:);
epsVecAttack = epsVecAttack(:);
M            = M(:);
nM           = numel(M);

    function C = negObjective(deltaM)
        tauHat = tau; tauHat(M) = tau(M) + deltaM(:);
        a = reorderedScheduleAllocateEps(tauHat, tau, lambda, sMin, epsTotal);
        C = -trueCost(a, tau);
    end

grids = cell(nM,1);
for k = 1:nM
    grids{k} = linspace(-epsVecAttack(M(k)), epsVecAttack(M(k)), nGrid);
end
nCombo = nGrid^nM;
comboIdx = zeros(nCombo, nM);
remaining = (0:nCombo-1)';
for k = 1:nM
    comboIdx(:,k) = mod(remaining, nGrid) + 1;
    remaining     = floor(remaining / nGrid);
end

CBestNeg  = inf;
deltaBest = zeros(nM,1);
for c = 1:nCombo
    deltaM = zeros(nM,1);
    for k = 1:nM
        deltaM(k) = grids{k}(comboIdx(c,k));
    end
    Cneg = negObjective(deltaM);
    if Cneg < CBestNeg
        CBestNeg  = Cneg;
        deltaBest = deltaM;
    end
end

opts = optimoptions('fmincon', 'Display', 'off');
lb = -epsVecAttack(M);
ub =  epsVecAttack(M);
try
    [deltaPolished, CnegPolished] = fmincon(@negObjective, deltaBest, [], [], [], [], lb, ub, [], opts);
    if CnegPolished <= CBestNeg
        deltaBest = deltaPolished;
        CBestNeg  = CnegPolished;
    end
catch
end

CBest = -CBestNeg;

end
