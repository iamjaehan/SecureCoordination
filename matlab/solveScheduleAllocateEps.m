function [aBest, epsBest, CBest, sBest] = solveScheduleAllocateEps(tauHat, tauTilde, lambda, sMin, epsTotal)
%SOLVESCHEDULEALLOCATEEPS Jointly optimize the assigned schedule a AND the
%   surveillance-precision allocation eps, instead of treating eps as a
%   given input the way solveSchedule.m does. This turns the coordinator's
%   problem into a surveillance RESOURCE-ALLOCATION problem: improving one
%   vehicle's measurement precision (smaller eps_i) must come at the exact
%   expense of another vehicle's (larger eps_j elsewhere), under a fixed
%   total budget.
%
%   Starting from Eq. 18 and folding in the closed form for the inner
%   max_delta (as in solveSchedule.m), the joint problem is
%
%     min_{a,eps}  sum_i (1-lambda_i)*(|a_i-tauTilde_i|+eps_i)^2 + lambda_i*(a_i-tauHat_i)^2
%     s.t.  a_i - a_{i-1} >= sMin,  i=2..N   (fixed order, as given -- this
%                                             function does not itself
%                                             reorder; combine with
%                                             reorderedSchedule.m's sort
%                                             step if that's needed)
%           eps_i >= 0,  sum(eps) = epsTotal
%
%   The |a_i-tauTilde_i| term makes the objective non-convex jointly in
%   (a_i,eps_i) in general (a bilinear a_i*eps_i cross term appears once
%   the sign of a_i-tauTilde_i is fixed). We enumerate all 2^N sign
%   patterns s in {-1,+1}^N -- within each fixed sign region the problem
%   is an exact convex QP (solvable via quadprog) -- and return the global
%   optimum across regions. This is exact but scales as 2^N; fine for the
%   N=5 scenario used throughout this repo, but would need smarter
%   branch-and-bound for much larger N.
%
%   NOTE ON TIMING: eps is optimized JOINTLY with a using this round's
%   already-known tauHat/tauTilde -- i.e. this models an adaptive/reactive
%   resource allocation decided together with the schedule for this
%   specific round, not an ex-ante (before reports arrive) sensor-tasking
%   decision made under uncertainty about what will be reported. An
%   ex-ante version would need to optimize eps against a distribution or
%   worst case over tauHat, which is a different (harder) problem.
%
%   Outputs: aBest, epsBest (the optimal schedule and allocation), CBest
%   (the achieved objective value), sBest (the winning sign pattern, for
%   diagnostics).

N = numel(tauHat);
tauHat   = tauHat(:);
tauTilde = tauTilde(:);
lambda   = lambda(:);

sepRows = zeros(N-1, 2*N);
sepRhs  = zeros(N-1, 1);
for i = 2:N
    r = i-1;
    sepRows(r, i-1) = 1;
    sepRows(r, i)   = -1;
    sepRhs(r)       = -sMin;
end

Aeq = [zeros(1,N), ones(1,N)];
beq = epsTotal;
lb  = [-inf(N,1); zeros(N,1)];
ub  = inf(2*N,1);
opts = optimoptions('quadprog', 'Display', 'off');

CBest = inf;
aBest = nan(N,1); epsBest = nan(N,1); sBest = nan(N,1);

nCombo = 2^N;
for k = 0:nCombo-1
    s = 2*double(bitget(k, 1:N)) - 1;   % row vector in {-1,+1}^N
    s = s(:);

    H = zeros(2*N);
    f = zeros(2*N,1);
    for i = 1:N
        H(i,i)     = 2;
        H(N+i,N+i) = 2*(1-lambda(i));
        H(i,N+i)   = 2*s(i)*(1-lambda(i));
        H(N+i,i)   = H(i,N+i);
        f(i)       = -2*((1-lambda(i))*tauTilde(i) + lambda(i)*tauHat(i));
        f(N+i)     = -2*s(i)*(1-lambda(i))*tauTilde(i);
    end

    signRows = zeros(N, 2*N);
    signRhs  = zeros(N,1);
    for i = 1:N
        signRows(i,i) = -s(i);
        signRhs(i)    = -s(i)*tauTilde(i);
    end

    A = [sepRows; signRows];
    b = [sepRhs; signRhs];

    [x, ~, exitflag] = quadprog(H, f, A, b, Aeq, beq, lb, ub, [], opts);
    if exitflag ~= 1
        continue
    end

    a   = x(1:N);
    eps = x(N+1:2*N);
    C = sum((1-lambda).*(abs(a-tauTilde)+eps).^2 + lambda.*(a-tauHat).^2);

    if C < CBest
        CBest   = C;
        aBest   = a;
        epsBest = eps;
        sBest   = s;
    end
end

end
