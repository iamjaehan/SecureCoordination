function B = reportBounds(tau, tauTilde, epsVec, M, screened)
%REPORTBOUNDS Admissible misreport interval [lo hi] for each vehicle in M.
%
%   screened = false: |delta_i| <= eps_i (the coordinator does not screen).
%   screened = true : screening-aware liar. The lie must also pass the
%                     surveillance check |tau_i + delta_i - tauTilde_i| <= eps_i,
%                     i.e. delta_i in [xi_i - eps_i, xi_i + eps_i], xi = tauTilde - tau.
%                     The intersection is empty only if |xi_i| > 2 eps_i; then
%                     the report closest to passing is used (it is flagged).
%
%   B is numel(M) x 2. A tiny margin keeps solver iterates inside the
%   check (which flags only a strict |.| > eps).

tau = tau(:); tauTilde = tauTilde(:); epsVec = epsVec(:); M = M(:);
e  = epsVec(M);
lo = -e; hi = e;
if screened
    xi = tauTilde(M) - tau(M);
    margin = 1e-9 * max(1, e);
    lo = max(lo, xi - e + margin);
    hi = min(hi, xi + e - margin);
    bad = lo > hi;                          % |xi| > 2 eps: no passing lie exists
    d = min(max(xi(bad), -e(bad)), e(bad));
    lo(bad) = d; hi(bad) = d;
end
B = [lo hi];
end
