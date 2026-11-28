function [m, r, rejected] = consistentSet(tauHat, tauTilde, epsVec, protectedMask)
%CONSISTENTSET Interval of true arrival times consistent with what the
%   coordinator observes, returned as center m and half-width r.
%     protected (suspected) vehicle: |tau-tauTilde|<=eps AND |tau-tauHat|<=eps
%         -> T = [max(tauHat,tauTilde)-eps, min(tauHat,tauTilde)+eps]
%     unprotected (trusted) vehicle: T = {tauHat}  (r = 0)
%   If the intersection is empty (only possible with Gaussian surveillance,
%   when |xi| > eps), the report is treated as inconsistent and rejected:
%   T falls back to the surveillance interval tauTilde +- eps.
tauHat = tauHat(:); tauTilde = tauTilde(:); epsVec = epsVec(:);
p = protectedMask(:);
L = max(tauHat, tauTilde) - epsVec;
U = min(tauHat, tauTilde) + epsVec;
rejected = p & (L > U);
L(rejected) = tauTilde(rejected) - epsVec(rejected);
U(rejected) = tauTilde(rejected) + epsVec(rejected);
L(~p) = tauHat(~p); U(~p) = tauHat(~p);
m = (L + U) / 2;
r = (U - L) / 2;
end
