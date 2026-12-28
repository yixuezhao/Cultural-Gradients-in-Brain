function plot_fig2_zero_order_ci
here=fileparts(mfilename('fullpath'));addpath(fullfile(here,'functions'));
d=load(fullfile(here,'..','..','source_data','Figure2','Fig2_zero_order_CI_plot.mat'));
spin=load(fullfile(here,'..','..','source_data','Figure2','Fig2_zero_order_spin.mat'));
for pc=1:2,d.p_spin(pc,:)=permutation_p_absolute(squeeze(spin.spin_null(pc,:,:)),spin.observed(pc,:));end
out=fullfile(here,'..','..','validation','reproduced','Figure2');if ~exist(out,'dir'),mkdir(out);end
lhidx=[true(152,1);false(156,1)];set(groot,'defaultFigureVisible','off');
for pc=1:2
 f=figure('Color','white','Position',[100 100 1100 650]);
 for j=1:6
  subplot(2,3,j);x=d.gradients(:,j);y=d.maps(pc,:)';
  assert(abs(corr(x,y)-d.observed_r(pc,j))<1e-10);
  splot_hemis_bound(x,y,{'#F5CBE5','#BDE5DE'},'none','#9970AB',[153 112 171]/255,lhidx,d.p_spin(pc,j),[]);
  text(.5,.90,sprintf('95%% CI [%.3f, %.3f]',d.CI95(pc,j,1),d.CI95(pc,j,2)),'Units','normalized','FontSize',8,'HorizontalAlignment','center','VerticalAlignment','top');
  xlabel(d.names{j});ylabel(sprintf('Culture PC%d effect',pc));title(sprintf('Culture PC%d effect',pc));axis square;
 end
 name=sprintf('Fig2_PC%d_six_zero_order_CI',pc);publication_export('savefig',f,fullfile(out,[name '.fig']));publication_export('exportgraphics',f,fullfile(out,[name '.png']),'Resolution',180);print(f,fullfile(out,[name '.svg']),'-dsvg');close(f);
end
end
