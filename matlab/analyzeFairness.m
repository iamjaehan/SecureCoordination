%ANALYZEFAIRNESS Fairness of the cost allocation in the main experiment.
%   Per trial, coordinator and behavior, with C_i = (a_i - tau_i)^2:
%     C_avg = (1/n) sum_i C_i,
%     G     = sum_i sum_j |C_i - C_j| / (2 n^2 C_avg)   (Gini index; G = 0 if C_avg = 0)
%   Also prints the mean cost of truthful vehicles vs. the misreporting set M.
%   Reads vehCost from monteCarloScenarioNoisyResults.mat
%   (written by runMonteCarloScenarioNoisy.m).
here = fileparts(mfilename('fullpath'));
S = load(fullfile(here, 'monteCarloScenarioNoisyResults.mat'));
C=S.vehCost; [N,nT,nC,nB]=size(C);
G=nan(nT,nC,nB);
for t=1:nT, for c=1:nC, for b=1:nB
  x=C(:,t,c,b); m=mean(x);
  if m>1e-12, G(t,c,b)=sum(abs(x-x'),'all')/(2*N^2*m); else, G(t,c,b)=0; end
end, end, end
cn={'Oracle','Imp-0.3','Imp-0.6','NonRob'}; bn=S.behaviorNames;
fprintf('\nGini: mean (median) | paired diff vs NonRob mean [frac trials lower]\n');
for b=1:nB
  fprintf('%s\n',bn{b});
  for c=1:nC
    d=G(:,c,b)-G(:,4,b);
    fprintf('  %-8s %.3f (%.3f) | %+.3f [%.0f%% lower, %.0f%% higher]\n',cn{c},mean(G(:,c,b)),median(G(:,c,b)),mean(d),100*mean(d<-1e-9),100*mean(d>1e-9));
  end
end
% worst over behaviors
Gw=max(G,[],3); fprintf('worst over behaviors: %.3f %.3f %.3f %.3f\n', mean(Gw));
% where does cost go: share of cost borne by M vs truthful
fprintf('\nshare of total cost borne by M (mean over trials)\n');
for b=1:nB, fprintf('%-16s',bn{b}); for c=1:nC, sh=squeeze(sum(C(S.M,:,c,b),1))./max(squeeze(sum(C(:,:,c,b),1)),1e-12); fprintf(' %s %.2f',cn{c},mean(sh)); end; fprintf('\n'); end
T=setdiff(1:N,S.M);
fprintf('\nmean cost per vehicle: truthful (T) | misreporting (M)\n');
for b=1:nB, fprintf('%-16s',bn{b}); for c=1:nC, fprintf(' %s %.2f|%.2f',cn{c},mean(C(T,:,c,b),'all'),mean(C(S.M,:,c,b),'all')); end; fprintf('\n'); end
