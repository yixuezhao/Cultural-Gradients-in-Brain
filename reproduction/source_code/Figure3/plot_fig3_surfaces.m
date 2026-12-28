function plot_fig3_surfaces
here=fileparts(mfilename('fullpath'));addpath(fullfile(here,'..','Figure2','functions'));
d=load(fullfile(here,'..','..','source_data','Figure3','Fig3_ExtFig9_SourceData.mat'));
sel=load(fullfile(here,'..','..','source_data','Figure3','Fig3i_ROI_selection.mat'));
roi=load(fullfile(here,'..','..','source_data','Figure3','Fig3i_ROI_effect_maps.mat'));
S=fullfile(here,'..','..','source_data','ExtendedDataFigure1','surfaces');
load(fullfile(S,'surface_500_L_inflated.mat'),'surface_500_L_inf');load(fullfile(S,'surface_500_R_inflated.mat'),'surface_500_R_inf');
out=fullfile(here,'..','..','validation','reproduced','Figure3');if ~exist(out,'dir'),mkdir(out);end
set(groot,'defaultFigureVisible','off');
for pc=1:2
 for e={'imm','int','adp','selected'}
  eff=e{1};
  for h=1:2
   if h==1,s=surface_500_L_inf;hemi='lh';idx=1:152;else,s=surface_500_R_inf;hemi='rh';idx=153:308;end
   if strcmp(eff,'selected')
    vals=roi.roi_effect(:,pc);vals(~(sel.posidx(:,pc)|sel.negidx(:,pc)))=nan;sig=[];lim=[-.15 .15];
   else
    vals=d.ExtFig9_Data(pc).([eff '_T_map']);sig=d.ExtFig9_Data(pc).([eff '_sig_rois_' hemi]);lim=[-5 5];
   end
   v=vals(idx);v=[nan;v(1:7);nan;v(8:end)];vertex=v(s.label+1);
   fig=draw_surface_bluewhitered_sig_ROIs(s,vertex,hemi,find(s.label==0),1,lim,sig,'','');
   publication_export('exportgraphics',fig,fullfile(out,sprintf('Fig3_PC%d_%s_%s.png',pc,eff,hemi)),'Resolution',150);
   publication_export('savefig',fig,fullfile(out,sprintf('Fig3_PC%d_%s_%s.fig',pc,eff,hemi)));close(fig);
  end
 end
end
disp('FIG3_SURFACES_DONE');
end
