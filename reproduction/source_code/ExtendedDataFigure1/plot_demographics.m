function plot_demographics
here=fileparts(mfilename('fullpath'));package=fileparts(fileparts(here));
addpath(fullfile(package,'source_code'));
out=fullfile(package,'validation','reproduced','ExtendedDataFigure1');if ~exist(out,'dir'),mkdir(out);end
for panel={'a','e'}
 letter=panel{1};file='EDFig1a_demographics.csv';name='Culture dataset';
 if strcmp(letter,'e'),file='EDFig1e_reported_input.csv';name='Brain dataset';end
 T=readtable(fullfile(package,'source_data','ExtendedDataFigure1',file),'TextType','string');
 f=figure('Visible','off','Color','w','Position',[100 100 600 350]);ax=axes(f);hold(ax,'on');axis(ax,[0 1 0 1]);axis(ax,'off');
 text(.02,.94,['Demographics in ' lower(name)],'FontName','Arial','FontSize',10);
 text(.68,.83,'Mean','FontName','Arial','FontSize',8);text(.86,.83,'SD','FontName','Arial','FontSize',8);
 plot([.02 .98],[.88 .88],'k-','LineWidth',.85);plot([.02 .98],[.77 .77],'k-','LineWidth',.85);
 for j=1:height(T)
  y=.72-(j-1)*.085;text(.02,y,T.measure(j),'FontName','Arial','FontSize',8,'Interpreter','none');
  if isfinite(T.percent(j)),m=sprintf('%.0f%%',T.percent(j));s='—';else,m=sprintf('%.2f',T.mean(j));s=sprintf('%.2f',T.sd(j));end
  text(.68,y,m,'FontName','Arial','FontSize',8);text(.86,y,s,'FontName','Arial','FontSize',8);
 end
 plot([.02 .98],[.15 .15],'k-','LineWidth',.85);
 stem=fullfile(out,['EDFig1' letter '_demographics']);savefig(f,[stem '.fig']);exportgraphics(f,[stem '.png'],'Resolution',200);print(f,[stem '.svg'],'-dsvg','-painters');close(f);
end
end

