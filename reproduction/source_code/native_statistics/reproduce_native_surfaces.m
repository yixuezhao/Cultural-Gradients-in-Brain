function reproduce_native_surfaces(folder)
if nargin<1,folder='';end
here=fileparts(mfilename('fullpath'));P=fileparts(fileparts(here));
addpath(fullfile(P,'source_code','ExtendedDataFigure1','functions'));addpath(fullfile(P,'source_code','Figure2','functions'));
D=load(fullfile(P,'source_data','PlottingInputs','surfaces.mat'));set(groot,'defaultFigureVisible','off');cached=gobjects(2,1);
for q=1:numel(D.panels)
 d=D.panels{q};if ~isempty(folder)&&~strcmp(d.folder,folder),continue;end
 out=fullfile(P,'validation','reproduced',d.folder);if ~exist(out,'dir'),mkdir(out);end
 for h=1:2
  if h==1,cap='L';hemi='lh';idx=1:152;else,cap='R';hemi='rh';idx=153:308;end
  S=load(fullfile(P,'source_data','ExtendedDataFigure1','surfaces',['surface_500_' cap '_inflated.mat']));s=S.(['surface_500_' cap '_inf']);v=d.values(idx);v=v(:);v=[nan;v(1:7);nan;v(8:end)];vertex=v(s.label+1);
  if isfield(d,'significant')
   sg=logical(d.significant(idx));sg=sg(:);sg=[false;sg(1:7);false;sg(8:end)];labels=find(sg)-1;
   f=draw_surface_bluewhitered_sig_ROIs(s,vertex,hemi,find(s.label==0),1,[-d.limit d.limit],labels,[],[]);
  else
   if ~isgraphics(cached(h)),cached(h)=draw_surface_bluewhitered_dull_nan(s,vertex,hemi,find(s.label==0),1,[-d.limit d.limit]);end
   f=cached(h);vertex(s.label==0)=-100;pp=findall(f,'Type','patch');aa=findall(f,'Type','axes');
   for j=1:numel(pp),pp(j).FaceVertexCData=vertex;end
   for j=1:numel(aa),clim(aa(j),[-d.limit d.limit]);end
  end
  stem=[d.name '_' hemi];publication_export('savefig',f,fullfile(out,[stem '.fig']));publication_export('exportgraphics',f,fullfile(out,[stem '.png']),'Resolution',180);if isfield(d,'significant'),close(f);end
 end
 fprintf('SURFACE %s\n',d.name);
end
close(cached(isgraphics(cached)));
end


