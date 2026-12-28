function plot_figure5_brains
here=fileparts(mfilename('fullpath'));package=fileparts(fileparts(here));
out=fullfile(package,'validation','reproduced','Figure5');set(groot,'defaultFigureVisible','off');
models={'PC1','PC2','USA_TL'};letters={'b','f','j'};limits=[10 10 14];
for hh=1:2
 hemis={'lh','rh'};caps={'L','R'};h=hemis{hh};c=caps{hh};
 Q=load(fullfile(package,'source_data','Figure5',['surface_500_' c '_inflated.mat']));s=Q.(['surface_500_' c '_inf']);
 f=openfig(fullfile(package,'source_data','Figure5',['original_style_compact_template_' h '.fig']),'invisible');
 patches=findall(f,'Type','patch');axs=findall(f,'Type','axes');assert(numel(patches)==2 && numel(axs)==2);
 for j=1:3
  D=load(fullfile(package,'source_data','Figure5',['Fig5_' models{j} '_brain.mat']));
  [found,ix]=ismember(string(h)+"_"+string(s.struct_names(:)),string(D.roi(:)));
  assert(numel(unique(ix(found)))==sum(startsWith(string(D.roi(:)),string(h)+"_")));
  v=nan(size(s.label));v(found)=D.t(ix(found));v(s.label==0)=-100;
  for pp=1:2,set(patches(pp),'FaceVertexCData',v);clim(axs(pp),[-limits(j) limits(j)]);end
  name=['Fig5' letters{j} '_' h];publication_export('savefig',f,fullfile(out,[name '.fig']));saveas(f,fullfile(out,[name '.svg']));publication_export('exportgraphics',f,fullfile(out,[name '.png']),'Resolution',200);
 end
 close(f);
end
disp('FIG5_BRAINS_DONE');
end
