function reproduce_edfig15_china_templates
here=fileparts(mfilename('fullpath'));package=fileparts(fileparts(here));D=load(fullfile(package,'source_data','ExtendedDataFigure15','EDFig15_china_effect_PCA.mat'));
out=fullfile(package,'validation','reproduced','ExtendedDataFigure15');
if ~isfolder(out),mkdir(out);end
for pc=1:2
 name=sprintf('China_Hof6_Scatter_Effect_PC%d_vs_Culture_PC%d_Effect',pc,pc);
 f=openfig(fullfile(here,'templates',[name '.fig']),'invisible');h=findall(f,'Type','scatter');assert(numel(h)==1);
 x=zscore(D.culture_display(:,pc));y=zscore(D.scores(:,pc));
 assert(max(abs(h.XData(:)-x(:)))<1e-9);assert(max(abs(h.YData(:)-y(:)))<1e-9);
 save_panel(f,out,sprintf('EDFig15_china_PC%d_scatter',pc));
end
f=openfig(fullfile(here,'templates','China_Hof6_Effect_PCA_Biplot.fig'),'invisible');h=findall(f,'Type','scatter');ok=false;
for j=1:numel(h),if numel(h(j).XData)==308,assert(max(abs(h(j).XData(:)-D.scores(:,1)))<1e-9);assert(max(abs(h(j).YData(:)-D.scores(:,2)))<1e-9);ok=true;end,end
assert(ok);save_panel(f,out,'EDFig15_china_effect_PCA_biplot');
D=load(fullfile(package,'source_data','ExtendedDataFigure15','EDFig15_nations_effect_PCA.mat'));
for pc=1:2
 f=openfig(fullfile(here,'templates',sprintf('Nations_Culture_PC%d_vs_Effect_PC1.fig',pc)),'invisible');h=findall(f,'Type','scatter');assert(numel(h)==1);
 assert(max(abs(h.XData(:)-zscore(D.culture_maps(:,pc))))<1e-9);assert(max(abs(h.YData(:)-zscore(D.scores(:,1))))<1e-9);
 save_panel(f,out,sprintf('EDFig15_nations_PC%d_scatter',pc));
end
f=openfig(fullfile(here,'templates','Nations_Hof6_Effect_PCA_Biplot.fig'),'invisible');h=findall(f,'Type','scatter');ok=false;
for j=1:numel(h),if numel(h(j).XData)==308,assert(max(abs(h(j).XData(:)-D.scores(:,1)))<1e-9);assert(max(abs(h(j).YData(:)-D.scores(:,2)))<1e-9);ok=true;end,end
assert(ok);save_panel(f,out,'EDFig15_nations_effect_PCA_biplot');
end
function save_panel(f,out,name)
publication_export('savefig',f,fullfile(out,[name '.fig']));print(f,fullfile(out,[name '.svg']),'-dsvg','-painters');publication_export('exportgraphics',f,fullfile(out,[name '.png']),'Resolution',250);close(f);
end
