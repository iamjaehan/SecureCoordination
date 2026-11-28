function [a, epsAlloc, order] = reorderedScheduleAllocateEps(tauHat, tauTilde, lambda, sMin, epsTotal)
%REORDEREDSCHEDULEALLOCATEEPS Like reorderedSchedule.m (landing order from
%   ascending sort of tauHat), but the schedule is computed by jointly
%   optimizing (a, eps) under a fixed total surveillance budget via
%   solveScheduleAllocateEps.m instead of solveSchedule.m.
%
%   epsAlloc is returned in ORIGINAL vehicle-index order (already mapped
%   back), matching how a is returned.

N = numel(tauHat);
tauHat   = tauHat(:);
tauTilde = tauTilde(:);
lambda   = lambda(:);

[~, order] = sort(tauHat);

[aOrdered, epsOrdered] = solveScheduleAllocateEps(tauHat(order), tauTilde(order), lambda(order), sMin, epsTotal);

a = zeros(N,1);
a(order) = aOrdered;
epsAlloc = zeros(N,1);
epsAlloc(order) = epsOrdered;

end
