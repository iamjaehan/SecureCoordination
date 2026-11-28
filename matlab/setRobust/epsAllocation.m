function epsVec = epsAllocation(lambda, B, epsMin, alpha)
%EPSALLOCATION Surveillance-ambiguity allocation under
%       sum(eps) = B,   eps_i >= epsMin.
%   Every vehicle first gets the floor epsMin; the EXCESS budget
%   B - N*epsMin is then split between two groups defined only by the
%   coordinator's trust vector lambda (never by the true attacker set):
%     S = most-suspected vehicles (lambda_i == min(lambda))
%     T = everyone else
%   alpha in [0,1] is the share of the excess given to S:
%     alpha = 0 -> S held at the floor epsMin (tightest surveillance)
%     alpha = |S|/N -> uniform eps = B/N
%   If all lambda are equal there is one group and eps is uniform.
lambda = lambda(:); N = numel(lambda);
excess = B - N*epsMin;
assert(excess >= -1e-12, 'budget B is below N*epsMin');
S = abs(lambda - min(lambda)) < 1e-12;
if all(S)
    epsVec = (B/N) * ones(N,1);
    return
end
epsVec = zeros(N,1);
epsVec(S)  = epsMin + alpha     * excess / nnz(S);
epsVec(~S) = epsMin + (1-alpha) * excess / nnz(~S);
end
