function tauTilde = drawSurveillance(tau, epsVec, dist)
%DRAWSURVEILLANCE Surveillance center tauTilde = tau + xi. The center is
%   NOT the truth: the coordinator only knows tau_i lies (roughly) within
%   tauTilde_i +- eps_i.
%     dist = 'uniform'  : xi_i ~ U(-eps_i, eps_i)            (default)
%     dist = 'gaussian' : xi_i ~ N(0, sigma_i^2), with eps_i taken as the
%                         99% interval, sigma_i = eps_i / 2.5758. About 1%
%                         of draws fall outside +-eps_i.
if nargin < 3, dist = 'uniform'; end
tau = tau(:); epsVec = epsVec(:);
switch lower(dist)
    case 'uniform',  xi = (2*rand(size(tau)) - 1) .* epsVec;
    case 'gaussian', xi = randn(size(tau)) .* epsVec / norminv(0.995);
    otherwise, error('dist must be ''uniform'' or ''gaussian''');
end
tauTilde = tau + xi;
end
