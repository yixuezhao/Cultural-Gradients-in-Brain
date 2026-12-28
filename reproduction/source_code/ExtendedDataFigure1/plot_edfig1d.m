function plot_edfig1d(source_file,output_dir)
T=readtable(source_file,'TextType','string');
if ~isfolder(output_dir),mkdir(output_dir);end
package=fileparts(fileparts(fileparts(mfilename('fullpath'))));addpath(fullfile(package,'source_code'));
f=figure('Visible','off','Color','white','Position',[100 100 1050 320]);a=axes(f,'Position',[.03 .06 .94 .9]);hold(a,'on');axis(a,[0 1 0 1]);axis(a,'off');
x=[.04 .21 .42 .58 .72 .86];
headers={'Dimension',sprintf('Internal consistency\nCronbach''s alpha'),sprintf('Within-province agreement\nMean r_{wg(j)}'),sprintf('Provincial reliability\nICC(2)'),sprintf('One-way ANOVA\nF-statistic'),sprintf('ANOVA\np-value')};
for j=1:numel(x),text(a,x(j),.87,headers{j},'HorizontalAlignment','center','FontName','Arial','FontSize',8);end
for i=1:height(T)
    alpha='N/A';if isfinite(T.alpha(i)),alpha=sprintf('%.3f',T.alpha(i));end
    vals={char(T.dimension(i)),alpha,sprintf('%.3f',T.rwg_mean(i)),sprintf('%.3f',T.ICC2(i)),sprintf('%.2f',T.F(i)),sprintf('%.2e',T.p(i))};
    y=.73-(i-1)*.09;
    for j=1:numel(x),text(a,x(j),y,vals{j},'HorizontalAlignment','center','FontName','Arial','FontSize',8,'Interpreter','none');end
end
for y=[.98 .79 .13],plot(a,[.005 .985],[y y],'Color',[.3 .3 .3],'LineWidth',.85);end
publication_style(f);savefig(f,fullfile(output_dir,'EDFig1d.fig'));exportgraphics(f,fullfile(output_dir,'EDFig1d.png'),'Resolution',200);close(f);
end
