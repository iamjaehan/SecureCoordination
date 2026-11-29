function [a, order] = reorderedSchedule(tauHat, tauTilde, epsVec, lambda, sMin, orderMode)
%REORDEREDSCHEDULE Determine the landing order by sorting the reported
%   arrival times (tauHat) ascending, solve the fixed-order robust QP
%   (solveSchedule.m) in that order, then map the result back to the
%   original vehicle indices.
%
%   This is the mechanism by which a vehicle that under-reports its ETA
%   (delta < 0) can try to move earlier in the queue: the order itself is
%   always taken from the raw report (nobody else has any way to order
%   vehicles), for both the robust and non-robust coordinator. What
%   differs is the lambda used inside solveSchedule, which controls how
%   much the resulting assigned time actually reflects that report.
%
%   orderMode (optional): 'sorted' (default, the behavior above) or
%   'optimal': the order is optimized as well, with the separation imposed
%   between ALL pairs (optimalOrderSchedule.m).

if nargin < 6, orderMode = 'sorted'; end
if strcmp(orderMode, 'optimal')
    [a, order] = optimalOrderSchedule(tauHat, tauTilde, epsVec, lambda, sMin);
    return
end

N = numel(tauHat);
tauHat   = tauHat(:);
tauTilde = tauTilde(:);
epsVec   = epsVec(:);
lambda   = lambda(:);

[~, order] = sort(tauHat);

aOrdered = solveSchedule(tauHat(order), tauTilde(order), epsVec(order), lambda(order), sMin);

a = zeros(N,1);
a(order) = aOrdered;

end
