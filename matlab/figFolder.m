function sub = figFolder(detectNonRobust, orderMode, screenAware)
%FIGFOLDER Subfolder of for_paper/ for a run of runMonteCarloScenarioNoisy.m.
%   Original rule (order = sorted reports, liars ignore screening):
%       nrWithoutRadar  (non-robust does not screen)  /  nrWithRadar (it does)
%   Variants, named by what changed:
%       orderOpt             landing order optimized (all-pairs separation)
%       screenAware          liars stay inside the screening band
%       orderOptScreenAware  both
%   A variant with non-robust screening as well gets the prefix nrWithRadar_.
tag = '';
if strcmp(orderMode, 'optimal'), tag = 'orderOpt'; end
if screenAware
    if isempty(tag), tag = 'screenAware'; else, tag = [tag 'ScreenAware']; end
end
if isempty(tag)
    if detectNonRobust, sub = 'nrWithRadar'; else, sub = 'nrWithoutRadar'; end
elseif detectNonRobust
    sub = ['nrWithRadar_' tag];
else
    sub = tag;
end
end
