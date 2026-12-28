function plot_figure1_grid100(output_dir)
% Reproduce Figure 1c's 100-km clipped grid map from the original cache.
% Requires MATLAB Mapping Toolbox. All inputs resolve relative to this file.
root = fileparts(fileparts(mfilename('fullpath')));
if nargin < 1, output_dir = fullfile(root,'validation','reproduced'); end
if ~exist(output_dir,'dir'), mkdir(output_dir); end
data_dir = fullfile(root,'source_data','Figure1');
geometry = fullfile(data_dir,'map_geometry');
loaded = load(fullfile(data_dir,'Fig1c_100km_clipped_map.mat'));
g = loaded.scale_100;
provinces = shaperead(fullfile(geometry,'bou2_4p_utf8.shp'),'UseGeoCoords',true);
borders = shaperead(fullfile(geometry,'bou1_4l.shp'),'UseGeoCoords',true);
internal = shaperead(fullfile(geometry,'bou2_4l.shp'),'UseGeoCoords',true);
is_taiwan = arrayfun(@(x) contains(x.NAME,'台湾') || contains(x.NAME,'Taiwan'),provinces);
fig = figure('Visible','off','Color','w','Position',[100 80 880 680]);
ax=worldmap([18 54],[73 136]); setm(ax,'MapProjection','eqaconic');
set(ax,'Position',[0.02 0.03 0.96 0.92]);
geoshow(provinces,'FaceColor','w','EdgeColor',[.9 .9 .9],'LineWidth',.3);
geoshow(provinces(is_taiwan),'FaceColor',[210 210 210]/255,'EdgeColor',[.8 .8 .8],'LineWidth',.4);
names={'both','img','cul'}; colors=[149 209 169;229 217 179;226 189 183]/255;
for k=1:3
    patchm(g.(['lat_' names{k}])(:),g.(['lon_' names{k}])(:),0,'FaceColor',colors(k,:), ...
        'EdgeColor',[.55 .55 .55],'LineWidth',.5,'FaceAlpha',.92);
end
geoshow(internal,'Color',[.85 .85 .85],'LineWidth',.35,'LineStyle',':');
geoshow(borders,'Color',[179 179 179]/255,'LineWidth',.5);
setm(ax,'Frame','off','Grid','off','ParallelLabel','off','MeridianLabel','off','FFaceColor','w');
axis off;
title('Subject Distribution & Spatial Overlap (100 km Grid)');
h=gobjects(1,3);
for k=1:3, h(k)=plotm(nan,nan,'s','MarkerFaceColor',colors(k,:),'MarkerEdgeColor',[.45 .45 .45]); end
legend(h,{sprintf('Both (N=%d)',g.n_both),sprintf('Imaging only (N=%d)',g.n_img), ...
    sprintf('Culture only (N=%d)',g.n_cul)},'Location','southwest','Box','off');
publication_export('exportgraphics',fig,fullfile(output_dir,'Figure1c_grid100.png'),'Resolution',300);
publication_export('savefig',fig,fullfile(output_dir,'Figure1c_grid100.fig')); close(fig);
end
