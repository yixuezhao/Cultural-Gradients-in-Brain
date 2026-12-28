function plot_fig2b_surfaces
here=fileparts(mfilename('fullpath'));addpath(fullfile(here,'functions'));
data=load(fullfile(here,'..','..','source_data','Figure2','Fig2b_FDR.mat'));
S=fullfile(here,'..','..','source_data','ExtendedDataFigure1','surfaces');
load(fullfile(S,'surface_500_L_inflated.mat'),'surface_500_L_inf');
load(fullfile(S,'surface_500_R_inflated.mat'),'surface_500_R_inf');
out=fullfile(here,'..','..','validation','reproduced','Figure2');if ~exist(out,'dir'),mkdir(out);end
set(groot,'defaultFigureVisible','off');
positive={'lh_superiorfrontal_part8_thickness','lh_superiorfrontal_part9_thickness'};
negative={'lh_lateraloccipital_part7_thickness','rh_inferiorparietal_part4_thickness'};
for k=1:2
 for h=1:2
  if h==1,s=surface_500_L_inf;hemi='lh';idx=1:152;else,s=surface_500_R_inf;hemi='rh';idx=153:308;end
  v=data.t_values(idx,k);v=[nan;v(1:7);nan;v(8:end)];vertex=v(s.label+1);
  names=data.brain_var(data.sig_mask(:,k));names=regexprep(names,['^' hemi '_(.*)_thickness$'],'$1');
  sig=unique(s.label(ismember(s.struct_names,names)));
  pos='';neg='';if startsWith(positive{k},hemi),pos=positive{k};end;if startsWith(negative{k},hemi),neg=negative{k};end
  limit=6-k;
  f=draw_surface_bluewhitered_sig_ROIs(s,vertex,hemi,find(s.label==0),1,[-limit limit],sig,neg,pos);
  publication_export('exportgraphics',f,fullfile(out,sprintf('Fig2b_PC%d_%s.png',k,hemi)),'Resolution',160);
  publication_export('savefig',f,fullfile(out,sprintf('Fig2b_PC%d_%s.fig',k,hemi)));close(f);
 end
end
disp('FIG2_SURFACES_DONE');
end
