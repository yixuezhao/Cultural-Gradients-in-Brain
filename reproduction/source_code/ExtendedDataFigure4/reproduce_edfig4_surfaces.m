function reproduce_edfig4_surfaces
% Render fsaverage5 vertex effects using packaged meshes and t statistics.
here=fileparts(mfilename('fullpath'));package=fileparts(fileparts(here));addpath(fileparts(here));
src=fullfile(package,'source_data','ExtendedDataFigure4');mesh=load(fullfile(src,'EDFig4_surface.mat'));
out=fullfile(package,'validation','reproduced','ExtendedDataFigure4');if ~isfolder(out),mkdir(out);end
palette=interp1([0 .5 1],[.129 .4 .674;1 1 1;.698 .094 .169],linspace(0,1,256));
f=figure('Visible','off','Color','white','Position',[100 100 1200 600]);
for pc=1:2
 d=load(fullfile(src,sprintf('EDFig4_PC%d.mat',pc)));limit=ceil(max(abs(d.t),[],'omitnan'));
 for j=1:4
  if j<=2,hemi='lh';indices=1:10242;else,hemi='rh';indices=10243:20484;end
  vertices=double(mesh.([hemi '_inflated_vertices']));faces=double(mesh.([hemi '_inflated_faces']));if min(faces(:))==0,faces=faces+1;end
  val=d.t(indices);val=val(:);rgb=interp1(linspace(-limit,limit,256),palette,max(-limit,min(limit,val)));
  rgb(~logical(mesh.(['cortex_' hemi])),:)=.8;
  a=subplot(2,4,(pc-1)*4+j,'Parent',f);patch(a,'Vertices',vertices,'Faces',faces,'FaceVertexCData',rgb,'FaceColor','interp','EdgeColor','none');
  axis(a,'tight');axis(a,'equal','off');az=[-90 90 90 -90];view(a,az(j),0);camproj(a,'orthographic');title(a,sprintf('PC%d %s',pc,hemi));colormap(a,palette);clim(a,[-limit limit]);
  if j==4
   position=a.Position;c=colorbar(a);c.Label.String='t';c.Position=[.94 .58-.47*(pc-1) .012 .32];a.Position=position;
  end
 end
end
publication_export('savefig',f,fullfile(out,'EDFig4_surfaces.fig'));publication_export('exportgraphics',f,fullfile(out,'EDFig4_surfaces.png'),'Resolution',180);close(f);
end
