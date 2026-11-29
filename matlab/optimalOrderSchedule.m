function [a, order, nCand] = optimalOrderSchedule(tauHat, tauTilde, epsVec, lambda, sMin, prune)
%OPTIMALORDERSCHEDULE Robust schedule with the landing ORDER optimized too:
%
%   min_a  sum_i lambda_i (a_i - tauHat_i)^2 + (1-lambda_i) (|a_i - tauTilde_i| + eps_i)^2
%   s.t.   |a_i - a_j| >= sMin   for ALL pairs i ~= j
%
%   The all-pairs constraint is a disjunction over orders, so the problem is
%   solved exactly as min over orders pi of the fixed-order convex QP
%   (solveSchedule.m). Orders are pruned with an exact exchange argument:
%
%   Each vehicle's cost is (a - c_i)^2 + 2 w_i |a - tauTilde_i| + const, with
%       c_i = lambda_i tauHat_i + (1-lambda_i) tauTilde_i,
%       w_i = (1-lambda_i) eps_i,
%   i.e. a unit quadratic around c_i plus a convex term of slope <= 2 w_i.
%   If i lands before j (a_i < a_j) and c_i - c_j > w_i + w_j, swapping the
%   two landing times changes the cost by at most
%       (a_j - a_i) * (2 (c_j - c_i) + 2 w_i + 2 w_j) < 0
%   and keeps every pairwise separation, so such an order is never optimal:
%   j must precede i. Only orders consistent with these forced precedences
%   are solved. For lambda = 1 (non-robust) every w_i = 0, so the unique
%   candidate is the order sorted by tauHat (identical to reorderedSchedule).
%
%   prune = false enumerates all N! orders (for validation).
%   nCand = number of orders actually solved.

if nargin < 6, prune = true; end
N = numel(tauHat);
tauHat = tauHat(:); tauTilde = tauTilde(:); epsVec = epsVec(:); lambda = lambda(:);

persistent Pcache Ncache posCache
if isempty(Ncache) || Ncache ~= N
    Pcache = perms(1:N);
    [~, posCache] = sort(Pcache, 2);   % posCache(k,v) = position of vehicle v in order k
    Ncache = N;
end

c = lambda .* tauHat + (1 - lambda) .* tauTilde;
[~, sortedOrder] = sort(c);

if prune
    w = (1 - lambda) .* epsVec;
    mustAfter = (c - c') > (w + w') + 1e-12;   % (i,j): j must precede i
    [I, J] = find(mustAfter);
    ok = all(posCache(:, J) < posCache(:, I), 2);
    cand = Pcache(ok, :);
else
    cand = Pcache;
end
% evaluate the c-sorted order first so exact ties keep it
isSorted = all(cand == sortedOrder', 2);
cand = [cand(isSorted, :); cand(~isSorted, :)];
nCand = size(cand, 1);

bestJ = inf;
for k = 1:nCand
    o = cand(k, :)';
    aO = solveSchedule(tauHat(o), tauTilde(o), epsVec(o), lambda(o), sMin);
    Jk = sum(lambda(o) .* (aO - tauHat(o)).^2 + (1 - lambda(o)) .* (abs(aO - tauTilde(o)) + epsVec(o)).^2);
    if Jk < bestJ - 1e-9
        bestJ = Jk; order = o; aBest = aO;
    end
end
a = zeros(N, 1);
a(order) = aBest;
end
