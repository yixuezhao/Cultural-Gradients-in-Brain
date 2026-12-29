function reproduce_example_rdms
here=fileparts(mfilename('fullpath'));P=fileparts(fileparts(here));
addpath(fullfile(P,'source_code','native_statistics'));
out=fullfile(P,'validation','reproduced','Figure4');
if ~isfolder(out),mkdir(out);end
for key={'behavior','PC1','PC2'}
 d=load(fullfile(P,'source_data','Figure4',['Fig4_' key{1} '_example_RDMs.mat']));
 f=figure('Position',[100 100 400 630],'Color','white','Visible','off');
 colormp_1;colormap(f,mycolor);
 for j=1:3
  subplot(3,1,j);
  if j==1,A=d.model_RDM;else,A=squeeze(d.example_ROI_RDMS(j-1,:,:));end
  imagesc(A);axis square;colorbar;
  if j==1,title('Model RDM (Ideal Hierarchy)','FontSize',8);
  else
   prefix='Best Fit: ';if j==3,prefix='Lowest Fit: ';end
   roi=char(string(d.example_ROI_names(j-1)));display_roi=strrep(roi,'_thickness','');
   h=title({[prefix display_roi],sprintf('Spearman Rho = %.3f',d.example_order_rho(j-1))},'FontSize',4,'Interpreter','none');h.UserData=roi;
   c=max(abs(A(:)));if c>0,clim([-c c]);end
  end
  set(gca,'XTick',1:7,'YTick',1:7,'XTickLabel',string(d.display_order),'YTickLabel',string(d.display_order),'XTickLabelRotation',45,'FontSize',5);
 end
 stem=fullfile(out,['Fig4_' key{1} '_example_RDMs']);
 publication_export('savefig',f,[stem '.fig']);print(f,[stem '.svg'],'-dsvg','-painters');publication_export('exportgraphics',f,[stem '.png'],'Resolution',300);close(f);
end
end
