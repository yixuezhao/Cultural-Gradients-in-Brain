function plot_figure5_statistics
here=fileparts(mfilename('fullpath'));package=fileparts(fileparts(here));
addpath(fullfile(here,'functions'));
out=fullfile(package,'validation','reproduced','Figure5');if ~exist(out,'dir'),mkdir(out);end
set(groot,'defaultAxesFontName','Arial','defaultTextFontName','Arial','defaultFigureVisible','off');
models={'PC1','PC2','USA_TL'};letters={'d','c','h','g','l','k'};
xlabels={'Eigenmode2','Culture PC1 effect (China)','S-A Axis','Culture PC2 effect (China)','Eigenmode2','TL effect (China)'};
ylabels={'Culture PC1 effect (nations)','Culture PC1 effect (nations)','Culture PC2 effect (nations)','Culture PC2 effect (nations)','TL coefficients (USA)','TL coefficients (USA)'};
titles={'Culture PC1 effect','Culture PC1 effect','Culture PC2 effect','Culture PC2 effect','TL effect','TL effect'};
for i=1:6
 model=models{ceil(i/2)};j=mod(i-1,2)+1;
 P=load(fullfile(package,'source_data','Figure5',sprintf('Fig5_%s_comparison%d.mat',model,j)));
 P.p_spin=permutation_p_absolute(P.spin_null,P.r);P.p_permutation=permutation_p_absolute(P.permutation_null,P.permutation_observed);
 lhidx=startsWith(string(P.roi(:)),'lh_');assert(sum(lhidx)==152);
 f=figure('Color','white','Position',[100,200,.8*275,.8*300]);
 limits=[];if ismember(i,[1,5]),limits=[-.01 .01];end
 splot_hemis_bound(P.x(:),P.y(:),{'#F5CBE5','#BDE5DE'},'none','#9970AB',[153 112 171]/255,lhidx,P.p_spin,10000,limits,sprintf('r = %.3f, p_{spin} = %.4f',P.r,P.p_spin));
 title(['\fontsize{11}\rm' titles{i}],'FontSize',11);xlabel(xlabels{i});ylabel(ylabels{i});axis square;nice_axis(gca);xtickangle(0);ytickangle(0);
 if ismember(i,[2,6]) && min(P.x)>=-.05 && max(P.x)<=.10,xlim([-.05 .10]);xticks([-.05 0 .05 .10]);end
 if i==4,limits=xlim;xticks(linspace(limits(1),limits(2),5));end
 savepanel(f,out,['Fig5' letters{i} '_scatter']);
 f=figure('Color','white','Position',[100,200,.8*275,.8*300]);
 if i<=4,t='Nations shuffling';else,t='States shuffling';end
 [~,p]=plot_perm_validation(P.permutation_null(:),P.permutation_observed,t,'Spatial correlation');
 assert(abs(p-P.p_permutation)<1e-12);xlim([-1 1]);xticks([-1 -.5 0 .5 1]);
 savepanel(f,out,['Fig5' letters{i} '_adversarial_histogram']);
end
disp('FIG5_STATISTICS_DONE');
end
function savepanel(f,out,name)
publication_export('savefig',f,fullfile(out,[name '.fig']));publication_export('exportgraphics',f,fullfile(out,[name '.png']),'Resolution',250);print(f,fullfile(out,[name '.svg']),'-dsvg');close(f);
end
