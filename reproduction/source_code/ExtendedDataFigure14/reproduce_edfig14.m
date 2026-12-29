function reproduce_edfig14(pcs)
if nargin<1,pcs=1:2;end
assert(all(ismember(pcs,[1 2])));
here=fileparts(mfilename('fullpath'));package=fileparts(fileparts(here));
addpath(fullfile(here,'..','Figure2','functions'),'-end');
addpath(fullfile(here,'..','ExtendedDataFigure1','functions'));
addpath(fullfile(here,'functions'));set(groot,'defaultFigureVisible','off');
out=fullfile(package,'validation','reproduced','ExtendedDataFigure14');if ~exist(out,'dir'),mkdir(out);end
G=load(fullfile(here,'plot_geometry.mat'));lhidx=logical(G.lhidx(:));
labels={'S-A Axis','Eigenmode 2','Developmental Exp.','Evolutionary Exp.','Intersubject Var.','Cognitive PC1'};
for pc=pcs
 D=load(fullfile(package,'source_data','ExtendedDataFigure14',sprintf('EDFig14_PC%d.mat',pc)));
 C=load(fullfile(package,'source_data','ExtendedDataFigure14',sprintf('EDFig14_PC%d_Webb_CI.mat',pc)));
 D.p_province=permutation_p_absolute(D.province_null,D.partial_beta);D.p_spin=permutation_p_absolute(D.spin_null,D.spin_beta);
 idx=double(D.primary_index)+1;
 f=figure('Color','white','Position',.8*[100 200 550 300]);
 txt=sprintf('\\it{partial \\beta} = %.3f, \\it{p}_{perm} = %.3f',D.partial_beta(idx),D.p_province(idx));
 splot_hemis_bound(G.gradients(:,idx),D.effect,{'#F5CBE5','#BDE5DE'},'none',[153 112 171]/255,[153 112 171]/255,lhidx,[],10000,[],txt);
 title(sprintf('Culture PC%d effect',pc),'FontSize',11);xlabel(labels{idx});ylabel(sprintf('Culture PC%d coefficients',pc));axis square;
 lim=ylim;ylim([lim(1),lim(2)+0.26*diff(lim)]);
 if pc==1
  pts=findobj(gca,'Type','scatter');
  legend(flip(pts),{'left hemisphere','right hemisphere'},'Location','southwest','FontSize',6,'Box','off');
 end
 text(.5,.90,sprintf('95%% CI [%.3f, %.3f]',C.beta_ci95(1,idx),C.beta_ci95(2,idx)),'Units','normalized','FontSize',8,'HorizontalAlignment','center');
 save_panel(f,out,sprintf('EDFig14_PC%d_scatter',pc));
 f=figure('Color','white','Position',[100 200 420 330]);
 [~,check_p]=plot_perm_validation(D.province_null(:,idx),D.partial_beta(idx),'Province shuffling',['Partial beta with ' labels{idx}]);
 assert(abs(check_p-D.p_province(idx))<1e-10);
 save_panel(f,out,sprintf('EDFig14_PC%d_permutation',pc));
 T=load(fullfile(package,'source_data','ExtendedDataFigure14','EDFig14_surface_t.mat'));
 assert(isequal(sign(T.t_values(:,pc)),sign(D.effect(:))));
 for h=1:2
  if h==1,side='L';hemi='lh';rows=1:152;else,side='R';hemi='rh';rows=153:308;end
  S=load(fullfile(package,'source_data','ExtendedDataFigure1','surfaces',['surface_500_' side '_inflated.mat']));
  surf=S.(['surface_500_' side '_inf']);v=T.t_values(rows,pc);v=[nan;v(1:7);nan;v(8:end)];
  f=draw_surface_bluewhitered_dull_nan(surf,v(surf.label+1),hemi,find(surf.label==0),1,[-1 1]*(6-pc));
  stem=fullfile(out,sprintf('EDFig14_PC%d_%s',pc,hemi));
  publication_export('savefig',f,[stem '.fig']);publication_export('exportgraphics',f,[stem '.png'],'Resolution',200);close(f);
 end
 for test={'province','spin'}
  kind=test{1};b=D.partial_beta(:);names=labels;
  if strcmp(kind,'spin'),b=D.spin_beta(:);if numel(b)==5,names=labels([1 3 4 5 6]);end,end
  null=D.([kind '_null']);p=D.(['p_' kind]);[~,order]=sort(abs(b),'descend');n=numel(b);
  f=figure('Color','white','Position',.9*[100 100 450 250]);ax=gca;
  for j=1:n,k=order(j);sgn=2*(b(k)>=0)-1;plotHorizontalViolinCorr(ax,sgn*null(:,k),sgn*b(k),p(k),n-j+1,[217 227 243]/255);end
  yticks(1:n);yticklabels(flip(names(order)));ylim([.5 n+.5]);box off;
  xlabel('Regression Coefficient (\beta)','FontSize',10);xline(0,'k--','LineWidth',1);
  if strcmp(kind,'province'),xlim([-.8 .8]);testname='Province Shuffling';else,xlim([-1 1]);testname='Spin Test';end
  title(sprintf('Multivariate Regression vs. Null (%s)\n(predicting Culture PC%d)',testname,pc),'FontSize',10.5);
  set(ax,'TickDir','out','LineWidth',.85,'FontSize',8.5,'TickLength',2*[.01 .025]);
  save_panel(f,out,sprintf('EDFig14_PC%d_%s_violin',pc,kind));
 end
end
end
function save_panel(f,out,name)
publication_export('savefig',f,fullfile(out,[name '.fig']));print(f,fullfile(out,[name '.svg']),'-dsvg','-painters');publication_export('exportgraphics',f,fullfile(out,[name '.png']),'Resolution',250);close(f);
end
