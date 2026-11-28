function [a, order] = scheduleSetRobust(tauHat, tauTilde, epsVec, protectedMask, sMin)
%SCHEDULESETROBUST Set-based robust schedule, cost defined against the
%   (unknown) true arrival times:
%       min_a  max_{tau in T(tauHat,tauTilde;eps)}  sum_i (a_i - tau_i)^2
%       s.t.   separation >= sMin
%   With T_i = [m_i - r_i, m_i + r_i] (consistentSet.m), the inner max is
%   (|a_i - m_i| + r_i)^2, which is exactly solveSchedule.m with lambda = 0,
%   tauTilde -> m and eps -> r. No lambda is needed: trust is encoded by
%   the size of each vehicle's set. Landing order = ascending sort of
%   tauHat (same mechanism as reorderedSchedule.m).
%   Requires the parent matlab/ folder on the path (solveSchedule.m);
%   add it once in the calling script, not here (addpath per call is slow).
N = numel(tauHat);
[m, r] = consistentSet(tauHat, tauTilde, epsVec, protectedMask);
[~, order] = sort(tauHat(:));
aOrd = solveSchedule(tauHat(order), m(order), r(order), zeros(N,1), sMin);
a = zeros(N,1);
a(order) = aOrd;
end
