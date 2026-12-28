function plot_hierarchy_surfaces(package,figure_name,prefix)
addpath(fullfile(package,'source_code','Figure2','functions'));
S=fullfile(package,'source_data','ExtendedDataFigure1','surfaces');
load(fullfile(S,'surface_500_L_inflated.mat'),'surface_500_L_inf');
load(fullfile(S,'surface_500_R_inflated.mat'),'surface_500_R_inf');
out=fullfile(package,'validation','reproduced',figure_name);
if ~exist(out,'dir'),mkdir(out);end
set(groot,'defaultFigureVisible','off');
for model={'behavior','PC1','PC2'}
 name=model{1};d=load(fullfile(package,'source_data',figure_name,[prefix '_' name '_surface.mat']));
 for h=1:2
  if h==1,s=surface_500_L_inf;hemi='lh';idx=1:152;else,s=surface_500_R_inf;hemi='rh';idx=153:308;end
  v=d.values(idx);v=v(:);v=[nan;v(1:7);nan;v(8:end)];vertex=v(s.label+1);
  pos=strtrim(d.positive_ROI);neg=strtrim(d.negative_ROI);
  if ~startsWith(pos,hemi),pos='';end
  if ~startsWith(neg,hemi),neg='';end
  fig=draw_surface_bluewhitered_sig_ROIs(s,vertex,hemi,find(s.label==0),1,d.color_limits,d.(['significant_' hemi]),neg,pos);
  publication_export('exportgraphics',fig,fullfile(out,[prefix '_' name '_surface_' hemi '.png']),'Resolution',180);
  publication_export('savefig',fig,fullfile(out,[prefix '_' name '_surface_' hemi '.fig']));close(fig);
 end
end
disp([prefix '_SURFACES_DONE']);
end
