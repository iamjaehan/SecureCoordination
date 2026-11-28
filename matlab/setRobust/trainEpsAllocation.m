function [alphaStar, alphaGrid, Jgrid] = trainEpsAllocation(lambda, cfg)
%TRAINEPSALLOCATION Ex-ante (before any report) choice of the allocation
%   share alpha (epsAllocation.m) for a coordinator with trust vector
%   lambda. Solves, by sample average over cfg.nTrain training scenarios,
%
%     min_alpha  E_{tau, eps-level, xi, A} [ max_{|delta_i|<=eps_i, i in A}
%                                            sum_i (a_i - tau_i)^2 ]
%
%   where the coordinator's BELIEF about who attacks is
%   P(i in A) = 1 - lambda_i (independent), i.e. lambda is read as a
%   suspicion level. The true attacker set is never used here. Training
%   draws are independent of the test trials. Common random numbers are
%   used across alpha (same tau, eps-level, A, and normalized xi), so the
%   alpha comparison is paired.
%
%   cfg fields: N, sMin, tauLow, tauHigh, epsLow, epsHigh, epsMin, nTrain,
%               nGridTrain, alphaGrid, survDist

lambda = lambda(:);
N = cfg.N;
protected = lambda < 1;
alphaGrid = cfg.alphaGrid(:)';

% one allocation group only -> alpha has no effect
if all(abs(lambda - lambda(1)) < 1e-12)
    alphaStar = NaN; Jgrid = nan(size(alphaGrid));
    return
end

Jgrid = zeros(size(alphaGrid));
for t = 1:cfg.nTrain
    tau    = cfg.tauLow + (cfg.tauHigh - cfg.tauLow) * rand(N,1);
    epsVal = cfg.epsLow + (cfg.epsHigh - cfg.epsLow) * rand();
    B      = N * epsVal;
    A      = find(rand(N,1) < 1 - lambda);
    xiUnit = drawSurveillance(zeros(N,1), ones(N,1), cfg.survDist);  % xi / eps
    for k = 1:numel(alphaGrid)
        epsVec   = epsAllocation(lambda, B, cfg.epsMin, alphaGrid(k));
        tauTilde = tau + xiUnit .* epsVec;
        f = @(th) scheduleSetRobust(th, tauTilde, epsVec, protected, cfg.sMin);
        [~, C] = worstCaseDelta(tau, epsVec, A, cfg.nGridTrain, f, false);
        Jgrid(k) = Jgrid(k) + C / cfg.nTrain;
    end
end
[~, kBest] = min(Jgrid);
alphaStar = alphaGrid(kBest);
end
