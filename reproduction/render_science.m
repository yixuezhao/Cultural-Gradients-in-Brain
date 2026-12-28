function render_science(number)
% Render stored group-level panels by Science figure number, e.g. render_science("S8").
root = fileparts(mfilename('fullpath'));
if isnumeric(number), number=string(number); end
number=upper(string(number));
figures=readtable(fullfile(root,'science_figures.csv'),'TextType','string','VariableNamingRule','preserve');
row=figures(figures.science==number,:);
assert(height(row)==1,'Specify a figure from 1 to 5 or S1 to S19.');
if number=="S15"
    imagePath=fullfile(root,char(row.artwork));
    imshow(imread(imagePath)); title('Fig. S15'); return
end
code=fullfile(root,'source_code');
addpath(code,fullfile(code,'native_statistics'));
group=char(row.group);
if number=="S6" && ~isfile(fullfile(root,'source_data',group,'SuppFig2.mat'))
    t=readtable(fullfile(root,'source_data',group,'SuppFig2b_correlations.csv'),'TextType','string');
    out=fullfile(root,'validation','Science','Fig_S6');
    if ~isfolder(out),mkdir(out);end
    f=figure('Visible','off','Color','w');scatter(1:height(t),t.spatial_r,'filled');
    yline(median(t.spatial_r),'--');xlabel('Shared scanning centre');ylabel('Spatial correlation');
    xticks(1:height(t));xticklabels(t.center);xtickangle(45);
    publication_export('exportgraphics',f,fullfile(out,'Fig_S6B.png'),'Resolution',200);
    publication_export('savefig',f,fullfile(out,'Fig_S6B.fig'));close(f);return
end
reproduce_native_statistics(group);
reproduce_native_surfaces(group);
reproduce_all({group});
fprintf('Science Fig. %s panel outputs: %s\n',number,fullfile(root,'validation','reproduced',group));
end

