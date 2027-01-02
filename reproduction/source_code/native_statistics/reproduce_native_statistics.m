function reproduce_native_statistics(folder,names,panels,output_root,refresh_only)
if nargin<5,refresh_only=false;end
if nargin<1,folder='';end
if nargin<2,names={};end
here=fileparts(mfilename('fullpath'));package=fileparts(fileparts(here));
if nargin<4,output_root=fullfile(package,'validation','reproduced');end
addpath(fullfile(package,'source_code','ExtendedDataFigure14','functions'));
use_saved_panels=nargin<3 || isempty(panels);
if use_saved_panels,D=load(fullfile(package,'source_data','PlottingInputs','panels.mat'));else,D.panels=panels;end
set(groot,'defaultFigureVisible','off');
for panel_index=1:numel(D.panels)
 d=D.panels{panel_index};if ~isempty(folder)&&~strcmp(folder,d.folder),continue;end
 if ~isempty(names)&&~ismember(d.name,names),continue;end
 if use_saved_panels && strcmp(d.folder,'ExtendedDataFigure1') && ismember(d.name,{'EDFig1b','EDFig1c'})
  tab=readtable(fullfile(package,'source_data',d.folder,'EDFig1bc_source_data.csv'),'Encoding','UTF-8');
  assert(isequal(string(tab.Plot_label(:)),string(d.labels(:))),'S1 province order differs between the CSV and the plotting inputs.');
  if strcmp(d.name,'EDFig1b')
   d.x=tab.CFST_PC1; d.y=tab.CFST_PC2;
   d.xse=tab.CFST_PC1_bootstrap_SD; d.se=tab.CFST_PC2_bootstrap_SD;
  else
   d.x=tab.Distance_from_Beijing_km; d.y=tab.CFST_all;
   d.xse=zeros(size(d.x)); d.se=tab.CFST_all_bootstrap_SD;
  end
  cc=corrcoef(d.x,d.y); d.stats=sprintf('r = %.3f',cc(1,2));
 end
 if use_saved_panels && strcmp(d.folder,'Figure3') && ismember(d.name,{'Fig3c_PC1','Fig3c_PC2','Fig3d_PC1','Fig3d_PC2'})
  source=load(fullfile(package,'source_data','Figure3','Fig3cd_SourceData.mat'));
  pc=str2double(d.name(end));pre=sprintf('pc%d_',pc);
  if startsWith(d.name,'Fig3c'),v=source.([pre 'bar_values']);d.y=v([1 3 2 4 5]);
  else,d.x=-source.([pre 'target']);d.y=-source.([pre 'fitted']);end % Homestayers minus relocators
 end
 if strcmp(d.folder,'Figure3') && startsWith(d.name,'Fig3d_'),d.xlabel='Homestayers − relocators';end
 if strcmp(d.folder,'ExtendedDataFigure13') && strcmp(d.kind,'heatmap')
  v=load(fullfile(package,'source_data',d.folder,[d.name '_null_statistics.mat']));
  fields=fieldnames(v);for k=1:numel(fields),d.(fields{k})=v.(fields{k});end
  d.p=heatmap_p_absolute(d);
 end
 if strcmp(d.folder,'ExtendedDataFigure6') && strcmp(d.kind,'purple_fit')
  key=regexp(d.name,'PC[12]','match','once');q=load(fullfile(package,'source_data',d.folder,['EDFig6_' key '.mat']));
  if isfield(q,'spin_null'),v=struct('x',q.scatter_x,'y',q.scatter_y,'spin_null',q.spin_null,'observed',q.r);else,v=load(fullfile(package,'source_data',d.folder,'EDFig6_scatter_spin.mat'));v=v.(key);end
  assert(max(abs(d.x(:)-v.x(:)))<1e-10&&max(abs(d.y(:)-v.y(:)))<1e-10);
  d.p=permutation_p_absolute(v.spin_null,v.observed);d.n_spins=numel(v.spin_null);
 end
 if strcmp(d.folder,'ExtendedDataFigure13') && strcmp(d.kind,'scatter')
  key=regexp(d.name,'^EDFig13_(.+)_scatter$','tokens','once');v=load(fullfile(package,'source_data',d.folder,['EDFig13_' key{1} '.mat']));
  d.stats=sprintf('r = %.3f, p_{spin} = %.4f',v.spin_observed,permutation_p_absolute(v.spin_null,v.spin_observed));
 end
 if strcmp(d.folder,'ExtendedDataFigure4') && strcmp(d.kind,'scatter')
  key=regexp(d.name,'PC[12]','match','once');v=load(fullfile(package,'source_data',d.folder,['EDFig4_' key '.mat']));
  d.stats=sprintf('r = %.3f, p_{spin} = %.4f',v.r,permutation_p_absolute(v.null_r,v.r));
 end
 if startsWith(d.name,'EDFig2e_')
  stem=regexprep(d.name,'_\d+$','');threshold=str2double(regexp(d.name,'\d+$','match','once'));
  source=load(fullfile(package,'source_data','ExtendedDataFigure2',[stem '.mat']));
  col=find(source.thresholds==threshold);assert(isscalar(col));
  d.x=source.x;d.y=source.y(:,col);d.xlabel=sprintf('PC %d',source.reference_k);d.ylabel=sprintf('%d PCs',source.ks(col));
 end
 if strcmp(d.folder,'Figure4') && contains(d.name,'_RDM')
  key=regexp(d.name,'^Fig4_(behavior|PC1|PC2)_RDM([0-2])$','tokens','once');
  if ~isempty(key)
   source=load(fullfile(package,'source_data','Figure4',['Fig4_' key{1} '_example_RDMs.mat']));j=str2double(key{2});
   if j==0,d.matrix=source.model_RDM;else,d.matrix=squeeze(source.example_ROI_RDMS(j,:,:));end
   d.labels=source.display_order;d.clim=[-max(abs(d.matrix(:))) max(abs(d.matrix(:)))];
  end
 end
 if use_saved_panels && strcmp(d.folder,'ExtendedDataFigure5') && strcmp(d.kind,'scatter')
  key=regexp(d.name,'PC[12]','match','once');v=load(fullfile(package,'source_data',d.folder,['EDFig5_' key '.mat']));
  j=double(v.spin_primary_index)+1;pvalue=permutation_p_absolute(v.spin_null(:,j),v.spin_beta(j));
  d.stats=sprintf('partial \\beta = %.3f, p_{spin} = %.4f',v.spin_beta(j),pvalue);
 end
 if strcmp(d.folder,'ExtendedDataFigure5') && ismember(d.name,{'EDFig5_PC1_province_violin','EDFig5_PC1_spin_violin'})
  v=load(fullfile(package,'source_data',d.folder,'EDFig5_PC1.mat'));
  assert(isequal(string(v.names),string(v.spin_names)));
  if contains(d.name,'province'),d.additional_null=v.spin_null;d.additional_observed=v.spin_beta;
  else,d.additional_null=v.province_null;d.additional_observed=v.partial_beta;end
 end
 if strcmp(d.folder,'ExtendedDataFigure8') && strcmp(d.kind,'violin')
  stem=erase(d.name,'_violin');v=load(fullfile(package,'source_data',d.folder,[stem '.mat']));
  d.beta=v.observed;d.null=v.province_null;d.additional_null=v.spin_null;d.additional_observed=v.observed;
 end
 if strcmp(d.folder,'ExtendedDataFigure6') && strcmp(d.kind,'histogram')
  key=regexp(d.name,'PC[12]','match','once');v=load(fullfile(package,'source_data',d.folder,['EDFig6_' key '.mat']));
  d.null=v.hist_null_dist;d.observed=v.hist_real_val;
 end
 if strcmp(d.folder,'Figure4') && any(strcmp(d.kind,{'violin','scatter','histogram'}))
  key=regexp(d.name,'^Fig4_(behavior|PC1|PC2)_','tokens','once');
  source=load(fullfile(package,'source_data','Figure4',['Fig4_' key{1} '_alignment.mat']));
  if ~strcmp(key{1},'behavior'),assert(source.selected_order_count==3);end
  source.spin_p=permutation_p_absolute(source.spin_beta',source.partial_beta);source.task_order_p=permutation_p_absolute(source.task_order_beta',source.partial_beta);
  target=6;if strcmp(key{1},'PC2'),target=1;source.task_order_p(1)=mean(source.task_order_beta(1,:)>=source.partial_beta(1));end
  switch d.kind
  case 'violin',d.beta=source.partial_beta;d.null=source.task_order_beta';d.additional_null=source.spin_beta';d.additional_observed=source.partial_beta;d.p=max(source.spin_p,source.task_order_p);
  case 'scatter',d.y=source.rsa_map;d.stats=sprintf('partial \\beta = %.3f, p_{spin} = %.3f',source.partial_beta(target),source.spin_p(target));
  case 'histogram',d.null=source.task_order_beta(target,:);d.observed=source.partial_beta(target);d.p=source.task_order_p(target);
  end
 end
 if strcmp(d.folder,'ExtendedDataFigure12')
  key=regexp(d.name,'^EDFig12_(behavior|PC1|PC2)_(ROI[12]|scatter)$','tokens','once');
  if ~isempty(key)
   source=load(fullfile(package,'source_data','ExtendedDataFigure12',['EDFig12_' key{1} '.mat']));
   if strcmp(key{2},'scatter')
    d.x=zscore(source.scatter_rsa_rho(:));d.y=zscore(source.scatter_slope(:));d.p=permutation_p_absolute(source.comparison_spin_null_r,source.comparison_r);
   else
    j=str2double(key{2}(end));d.x=source.task_rank;d.y=source.example_task_effect(j,:);d.labels=source.task_names;
    d.stats=sprintf('slope = %.4f, r = %.3f',source.example_slope(j),source.example_r(j));
   end
  end
 end
 if strcmp(d.folder,'ExtendedDataFigure10') && strcmp(d.kind,'loo')
  source=load(fullfile(package,'source_data',d.folder,[erase(d.name,'_LOO') '.mat']));
  d.y=source.r;d.labels=source.unit;
 end
 if strcmp(d.name,'Fig4_PC2_violin'),d.upper_tail_index=1;end
 if refresh_only
  switch d.kind
   case 'violin'
    d.p=permutation_p_absolute(d.null,d.beta);
    if isfield(d,'upper_tail_index'),k=d.upper_tail_index;d.p(k)=mean(d.null(:,k)>=d.beta(k));end
    if isfield(d,'additional_null'),d.p=max(d.p,permutation_p_absolute(d.additional_null,d.additional_observed));end
   case 'histogram'
    d.p=permutation_p_absolute(d.null,d.observed);
    if strcmp(d.name,'Fig4_PC2_permutation'),d.p=mean(d.null(:)>=d.observed);end
   case 'trajectory'
    d.p=arrayfun(@(j)permutation_p_absolute(d.(sprintf('null_%d',j-1)),d.r(j)),1:numel(d.r));
   case 'vertical_violin'
    if isfield(d,'p_two_sided'),d.p_two_sided=permutation_p_absolute(d.null_beta,d.beta);end
  end
  D.panels{panel_index}=d;continue;
 end
 f=figure('Color','white','Visible','off','Position',.9*[100 100 450 250]);if isprop(f,'Theme') && ismember(d.name,{'Fig3c_PC1','Fig3c_PC2','Fig3d_PC1','Fig3d_PC2'}),theme(f,'light');end;ax=axes(f);
 switch d.kind
 case 'combat_comparison'
  key=regexp(d.name,'PC[12]','match','once');v=load(fullfile(package,'source_data',d.folder,['EDFig5_' key '_comparison_spin.mat']));
  assert(max(abs(d.x(:)-v.x(:)))<1e-10 && max(abs(d.y(:)-v.y(:)))<1e-10);
  close(f);f=draw_combat_comparison(d.x(:),d.y(:),true,v.spin_null);ax=gca;xlabel(d.xlabel,'FontSize',9,'FontWeight','bold');ylabel(d.ylabel,'FontSize',9,'FontWeight','bold');
 case 'scatter'
  set(f,'Position',.8*[100 200 550 300]);
  splot_hemis_bound(d.x(:),d.y(:),{'#F5CBE5','#BDE5DE'},'none',[153 112 171]/255,[153 112 171]/255,logical(d.lh(:)),[],10000,[],d.stats);
  xlabel(d.xlabel);ylabel(d.ylabel);axis square;
 case 'violin'
  b=d.beta(:);p=permutation_p_absolute(d.null,b);
  if isfield(d,'upper_tail_index'),k=d.upper_tail_index;p(k)=mean(d.null(:,k)>=b(k));end
  if isfield(d,'additional_null'),p=max(p,permutation_p_absolute(d.additional_null,d.additional_observed));end
  p=p(:);[~,order]=sort(abs(b),'descend');n=numel(b);
  for j=1:n,k=order(j);sgn=2*(b(k)>=0)-1;plotHorizontalViolinCorr_public(ax,sgn*d.null(:,k),sgn*b(k),p(k),n-j+1,[217 227 243]/255);end
  labels=string(d.labels(:));yticks(1:n);yticklabels(flip(labels(order)));ylim([.5 n+.5]);xlim([-1 1]);xline(0,'k--','LineWidth',.85);
  xlabel('Coefficient (\beta)','FontSize',11);box off;set(ax,'TickDir','out','LineWidth',.85,'FontSize',8,'TickLength',4*[.01 .025]);
 case 'histogram'
  digits=4;if strcmp(d.folder,'Figure4'),digits=3;end
  set(f,'Position',.8*[100 200 550 300]);plot_saved_permutation(d.null(:),d.observed,'Permutation test',d.xlabel,d.p,digits,strcmp(d.name,'Fig4_PC2_permutation'));
 case 'trajectory'
  d.p=arrayfun(@(j)permutation_p_absolute(d.(sprintf('null_%d',j-1)),d.r(j)),1:numel(d.r));
  set(f,'Position',[415 496 810 284]);hold on;n=numel(d.r);
  for j=1:n
   color=[225 230 240]/255;if j==double(d.selected)+1,color=[239 191 184]/255;end
   [den,xi]=ksdensity(d.(sprintf('null_%d',j-1)));w=den/max(den)*.4;patch([j-w,j+fliplr(w)],[xi,fliplr(xi)],color,'FaceAlpha',1,'EdgeColor','none');
  end
  plot(1:n,d.r,'-o','Color',[.85 .325 .098],'LineWidth',.85,'MarkerSize',8,'MarkerFaceColor',[.85 .325 .098],'MarkerEdgeColor','none');
  for j=1:n,if d.p(j)<.05,text(j,d.r(j),'*','FontSize',15,'FontWeight','bold','HorizontalAlignment','center','VerticalAlignment','bottom');end,end
  yline(0,'k--','LineWidth',.85);xticks(1:n);xticklabels(0:n-1);xlim([.5 n+.5]);ylim([-1 1]);xlabel('Number of confound PCs removed');ylabel('Spatial correlation');box off;set(ax,'TickDir','out','FontSize',8,'LineWidth',.85);
 case 'vertical_violin'
  d.modes=double(d.modes);[~,order]=sort(abs(d.beta),'descend');
  hold on;for j=1:numel(order),k=order(j);sgn=2*(d.beta(k)>=0)-1;[den,xi]=ksdensity(sgn*d.null_beta(:,k));w=den/max(den)*.35;patch([j-w,j+fliplr(w)],[xi,fliplr(xi)],[217 227 243]/255,'EdgeColor','none');plot(j,abs(d.beta(k)),'o','MarkerFaceColor',[113 129 158]/255,'MarkerEdgeColor','none','MarkerSize',7);end
  xticks(1:numel(order));xticklabels(string(d.modes(order)));xlabel('Eigenmode');ylabel('Coefficient (\beta)');box off;set(ax,'TickDir','out','FontSize',8,'LineWidth',.85);
 case 'identity_scatter'
  set(f,'Position',[366 450 320 280]);x=d.x(:);y=d.y(:);lim=1.12*max(abs([x;y]));lims=[-lim lim];
  scatter(x,y,12,[118 42 131]/255,'filled');hold on;plot(lims,lims,'r--','LineWidth',1);xlim(lims);ylim(lims);axis square;
  if isfield(d,'stats'),stats=d.stats;else,R=corrcoef(x,y);stats=sprintf('r = %.3f',R(1,2));end
  text(lims(1)+.06*diff(lims),lims(2)-.12*diff(lims),stats,'FontSize',9,'FontWeight','bold');xlabel(d.xlabel,'FontSize',9,'FontWeight','bold');ylabel(d.ylabel,'FontSize',9,'FontWeight','bold');box off;set(ax,'TickDir','out','LineWidth',.85,'FontSize',8,'TickLength',3*[.01 .025]);
 case 'loo'
  set(f,'Position',[100 200 650 250]);hold on;v=d.y(:);x=1:numel(v);col=[85 122 165]/255;if contains(d.name,'PC2'),col=[78 146 126]/255;end
  for k=1:numel(v),plot([x(k) x(k)],[v(k) 1],'-','Color',.22*col+.78*[1 1 1],'LineWidth',1.15);end
  scatter(x,v,42,col,'filled','MarkerEdgeColor','w','LineWidth',.6);yline(1,'--','Color',[.6 .6 .6],'LineWidth',.8);
  set(ax,'XLim',[.3 numel(v)+.7],'YLim',[min(.55,min(v)-.03) 1.015],'YTick',.6:.1:1,'XTick',x,'XTickLabel',string(d.labels),'XTickLabelRotation',58,'TickLabelInterpreter','none','FontName','Arial','FontSize',9,'Box','off','YGrid','on','GridAlpha',.12);ylabel('Spatial correlation with full map','FontSize',11);
 case 'curves'
  hold on;colors=[184 128 118;113 129 158]/255;
  if isfield(d,'colors'),colors=d.colors;end
  for j=1:size(d.y,2),ci=min(j,size(colors,1));plot(d.x,d.y(:,j),'-o','Color',colors(ci,:),'LineWidth',1.5,'MarkerSize',4,'MarkerFaceColor',colors(ci,:));end
  legend(string(d.labels),'Location','best','Box','off');xlabel(d.xlabel);ylabel(d.ylabel);box off;set(ax,'TickDir','out','FontSize',8,'LineWidth',.85);
 case 'ribbons'
  if ismatrix(d.series) && size(d.series,1)==numel(d.x) && size(d.series,2)==3
   d.series=reshape(d.series,1,numel(d.x),3); d.labels=string(d.labels);
  end
  hold on;colors=[.85 .33 .10;0 .45 .74];
  for j=1:size(d.series,1)
   a=squeeze(d.series(j,:,:));xx=d.x(:);ok=all(isfinite(a),2);xx=xx(ok);a=a(ok,:);c=colors(min(j,2),:);
   if numel(d.labels)==1&&strcmp(string(d.labels),'Subject'),c=colors(2,:);end
   fill([xx;flipud(xx)],[a(:,2);flipud(a(:,3))],c,'FaceAlpha',.2,'EdgeColor','none','HandleVisibility','off');plot(xx,a(:,1),'-o','Color',c,'LineWidth',1.5,'MarkerSize',4,'MarkerFaceColor',c);
  end
  legend(string(d.labels),'Location','best','Box','off');xlabel('Sampling proportion');ylabel('Spatial correlation');box off;set(ax,'TickDir','out','FontSize',8,'LineWidth',.85);
 case 'heatmap'
  if isfield(d,'zero_diagonal')&&d.zero_diagonal,d.matrix(1:size(d.matrix,1)+1:end)=0;end
  set(f,'Position',[100 100 600 520]);
  if ~startsWith(d.name,'Fig4_') && size(d.matrix,1)==size(d.matrix,2),d.matrix(1:size(d.matrix,1)+1:end)=0;end
  imagesc(d.matrix,d.clim);axis image;
  colormp_1;cm=mycolor;if isfield(d,'colors'),cm=d.colors;end;colormap(ax,cm);colorbar;
  if strcmp(d.folder,'ExtendedDataFigure13'),hold on;split=size(d.matrix,1)-6+.5;xline(split,'k-','LineWidth',.8);yline(split,'k-','LineWidth',.8);end
  labs=string(d.labels);xl=labs;if isfield(d,'xlabels'),xl=string(d.xlabels);end
  xticks(1:size(d.matrix,2));xticklabels(xl);yticks(1:size(d.matrix,1));yticklabels(labs);xtickangle(45);set(ax,'FontSize',8,'TickLength',[0 0]);
  if ~startsWith(d.name,'Fig4_')
   for ii=1:size(d.matrix,1),for jj=1:size(d.matrix,2)
    txt=sprintf('%.2f',d.matrix(ii,jj));stars='';if isfield(d,'p'),pv=d.p(ii,jj);if pv<.001,stars='***';elseif pv<.01,stars='**';elseif pv<.05,stars='*';end,end
    tc='k';if abs(d.matrix(ii,jj))>.6,tc='w';end
    if size(d.matrix,1)~=size(d.matrix,2)||ii~=jj,text(jj,ii,txt,'Color',tc,'FontSize',6,'HorizontalAlignment','center');text(jj,ii-.25,stars,'Color',tc,'FontSize',7,'FontWeight','bold','HorizontalAlignment','center');end
   end,end
  end
 case 'bars'
  set(f,'Position',[100 100 650 260]);b=bar(d.y,.85,'FaceColor','flat','EdgeColor','none');b.CData=d.color;xticks(1:numel(d.y));xticklabels(string(d.labels));if numel(d.y)>10,xtickangle(90);end;ylabel(d.ylabel);box off;set(ax,'TickDir','out','LineWidth',.85,'FontSize',8);
 case 'error_scatter'
  set(f,'Position',[100 100 380 320]);x=d.x(:);y=d.y(:);se=d.se(:);hold on;
  if strcmp(d.folder,'ExtendedDataFigure1')
   % S1B and S1C use province summaries. Error bars are bootstrap standard errors.
   if isprop(f,'Theme'),theme(f,'light');end
   set(f,'Position',[100 100 640 525],'Color','w');
   set(ax,'Color','w','XColor','k','YColor','k');
   set(ax,'Units','normalized','Position',[.14 .135 .815 .785]);
   if endsWith(d.name,'b')
    xl=[-.01 .08]; yl=[-.005 .035]; xticks(-.01:.01:.08);
    xlabel('CFST (cultural dimensions on PC1)'); ylabel('CFST (cultural dimensions on PC2)');
    offsets=[
     199 187 188.25 196.00  % Jilin
     311 380 286.35 371.00  % Sichuan
     51 296 77.60 296.00  % Ningxia
     288 312 252.40 312.00  % Shandong
     258 254 234.55 263.00  % Jiangsu
     40 340 65.35 340.00  % Hainan
     200 236 174.55 245.00  % Guizhou
     316 244 292.60 235.00  % Qinghai
     81 258 NaN NaN  % Shanghai
     227 375 199.61 375.00  % Yunnan
     67 449 78.99 440.00  % Inner Mongolia
     38 425 NaN NaN  % Beijing
     39 360 62.75 360.00  % Tianjin
     252 404 231.15 404.00  % Anhui
     138 427 158.55 418.00  % Shanxi
     51 192 87.50 201.00  % Guangdong
     53 318 82.45 318.00  % Guangxi
     216 427 191.75 418.00  % Xinjiang
     282 358 261.00 349.00  % Jiangxi
     40 277 57.25 286.00  % Hebei
     112 407 NaN NaN  % Henan
     285 335 258.70 326.00  % Zhejiang
     257 291 235.75 291.00  % Hubei
     200 285 180.30 294.00  % Hunan
     128 205 145.08 214.00  % Gansu
     42 384 64.10 384.00  % Fujian
     423 202 408.60 211.00  % Tibet
     132 230 122.99 239.00  % Liaoning
     48 210 81.65 219.00  % Chongqing
     148 339 NaN NaN  % Shaanxi
     166 357 123.40 357.00  % Heilongjiang
    ];
   else
    xl=[0 3000]; yl=[-.005 .045]; xticks(0:500:3000);
    xlabel(d.xlabel); ylabel(d.ylabel);
    offsets=[
     144 250 154.75 259.00  % Jilin
     331 339 306.35 330.00  % Sichuan
     142 302 164.60 311.00  % Ningxia
     51 275 73.40 284.00  % Shandong
     130 269 153.45 278.00  % Jiangsu
     465 399 457.26 390.00  % Hainan
     345 243 345.83 252.00  % Guizhou
     304 203 280.60 212.00  % Qinghai
     240 354 NaN NaN  % Shanghai
     399 379 417.54 370.00  % Yunnan
     128 448 81.25 439.00  % Inner Mongolia
     37 429 12.85 429.00  % Beijing
     35 378 NaN NaN  % Tianjin
     141 352 157.85 343.00  % Anhui
     113 369 NaN NaN  % Shanxi
     419 274 382.50 283.00  % Guangdong
     451 324 425.55 333.00  % Guangxi
     525 344 500.75 353.00  % Xinjiang
     310 265 289.00 274.00  % Jiangxi
     29 336 46.25 345.00  % Hebei
     157 395 NaN NaN  % Henan
     243 246 224.70 255.00  % Zhejiang
     210 225 210.55 234.00  % Hubei
     284 291 267.35 300.00  % Hunan
     250 268 236.12 277.00  % Gansu
     346 388 323.90 388.00  % Fujian
     544 127 525.60 127.00  % Tibet
     78 317 103.90 326.00  % Liaoning
     328 362 294.35 353.00  % Chongqing
     174 375 181.08 366.00  % Shaanxi
     246 394 211.35 385.00  % Heilongjiang
    ];
    co=polyfit(x,y,1);
    plot(xl,polyval(co,xl),'Color','#E18F81','LineWidth',1.5);
   end
   xlim(xl); ylim(yl); yticks(yl(1):.005:yl(2));
   if endsWith(d.name,'b')
    errorbar(x,y,se,se,d.xse(:),d.xse(:),'Color','#F3CEC9','LineStyle','none','CapSize',5);
   else
    errorbar(x,y,se,'Color','#F3CEC9','LineStyle','none','CapSize',5);
   end
   % Label anchors and leader endpoints in the 600 by 474 plotting area.
   mapx=@(u) xl(1)+u*diff(xl)/600;
   mapy=@(v) yl(2)-v*diff(yl)/474;
   for j=1:numel(x)
    if isfinite(offsets(j,3))
     plot([x(j) mapx(offsets(j,3))],[y(j) mapy(offsets(j,4))],'Color','#C3897F','LineWidth',.4);
    end
   end
   plot(x,y,'.','Color','#E18F81','MarkerSize',13);
   text(mapx(offsets(:,1)),mapy(offsets(:,2)),string(d.labels(:)),'Color','#BF7164','FontSize',8,'HorizontalAlignment','center','VerticalAlignment','middle');
   [cc,pp]=corrcoef(x,y); r=cc(1,2); p=pp(1,2);
   text(mapx(30),mapy(56),sprintf('r = %.3f, p = %.3f',r,p),'FontSize',10);
   box off;set(ax,'FontName','Arial','FontSize',8,'TickDir','out','LineWidth',.85);
  else
  if isfield(d,'xse'),errorbar(x,y,se,se,d.xse(:),d.xse(:),'o','Color',d.color,'MarkerSize',3,'LineWidth',.8,'CapSize',2);else,errorbar(x,y,se,'o','Color',d.color,'MarkerSize',3,'LineWidth',.7,'CapSize',0);end
  coef=polyfit(x,y,1);xx=linspace(min(x),max(x),100)';A=[x ones(size(x))];covb=inv(A'*A)*sum((y-A*coef(:)).^2)/(numel(y)-2);V=[xx ones(size(xx))];yy=V*coef(:);delta=1.96*sqrt(sum((V*covb).*V,2));plot(xx,yy,'Color',[.5 .5 .5],'LineWidth',1);fill([xx;flipud(xx)],[yy-delta;flipud(yy+delta)],[.5 .5 .5],'FaceAlpha',.15,'EdgeColor','none');
  if isfield(d,'labels'),text(x,y,string(d.labels),'FontSize',5,'Color',d.color);end
  text(.04,.04,d.stats,'Units','normalized','FontSize',8);xlabel(d.xlabel);ylabel(d.ylabel);box off;set(ax,'FontSize',9,'TickDir','out','LineWidth',.85);
  end
 case 'purple_fit'
  set(f,'Position',[100 100 340 240]);hold on;x=d.x(:);y=d.y(:);mn=min([x;y]);mx=max([x;y]);rr=mx-mn;lims=[mn-.1*rr,mx+.1*rr];
  scatter(x,y,12,[128 115 172]/255,'filled','MarkerFaceAlpha',1);plot(lims,lims,'--','Color',[.6 .6 .6],'LineWidth',.85);
  coef=polyfit(x,y,1);xx=linspace(lims(1),lims(2),100);plot(xx,polyval(coef,xx),'-','Color',[.2 .2 .2],'LineWidth',.85);xlim(lims);ylim(lims);
  xlabel(d.xlabel);ylabel(d.ylabel);r=corr(x,y);tc='k';if abs(r)>.9,tc=[0 .5 0];end
  text(lims(1)+.05*range(lims),lims(2)-.15*range(lims),sprintf('r = %.3f',r),'Color',tc,'FontSize',10,'FontWeight','bold','VerticalAlignment','top');grid off;box off;set(ax,'TickDir','out','LineWidth',.85,'FontSize',8,'TickLength',4*[.01 .025]);axis square;
  if isfield(d,'p'),if d.p==0&&isfield(d,'n_spins'),pt=sprintf('p < %.4f',1/d.n_spins);elseif d.p<.001,pt='p < 0.001';else,pt=sprintf('p = %.3f',d.p);end;text(lims(1)+.05*range(lims),lims(2)-.25*range(lims),pt,'Color',tc,'FontSize',10,'FontWeight','bold');end
 case 'task_scatter'
  set(f,'Position',[100 100 360 280]);x=double(d.x(:));y=d.y(:);hold on;mdl=fitlm(x,y);xx=linspace(min(x),max(x),100)';[yy,ci]=predict(mdl,xx);fill([xx;flipud(xx)],[ci(:,1);flipud(ci(:,2))],[.9 .9 .9],'EdgeColor','none','FaceAlpha',.5);plot(xx,yy,'Color',[.4 .4 .4],'LineWidth',.85);scatter(x,y,25,d.color,'filled');xlim([min(x)-.5 max(x)+.5]);xticks(x);xticklabels(string(d.labels));xtickangle(45);ylabel('Task effect');box off;set(ax,'FontSize',8,'TickDir','out','LineWidth',.85);
  if isfield(d,'stats'),text(.04,.94,d.stats,'Units','normalized','FontSize',8,'VerticalAlignment','top');end
 case 'paired_histogram'
  set(f,'Position',[100 100 800 365]);set(ax,'Position',[.095 .17 .68 .70]);hold on;
  assert(abs(d.cross-(d.means(3)-d.means(4)))<1e-9 && abs(d.same-(d.means(5)-d.means(6)))<1e-9);
  hh=histogram(d.null_H,55,'Normalization','probability','FaceColor',[230 160 148]/255,'FaceAlpha',.75,'EdgeColor','none');
  ll=histogram(d.null_L,55,'Normalization','probability','FaceColor',[141 161 198]/255,'FaceAlpha',.75,'EdgeColor','none');
  colors=[181 79 72;65 99 160;230 160 148;141 161 198]/255;values=d.means([5 6 3 4]);ln=gobjects(4,1);
  top=max([hh.Values ll.Values]);ylim([0,top*1.26]);
  for j=1:4,ln(j)=plot([values(j) values(j)],[0 top*.94],'Color',colors(j,:),'LineWidth',1.7);end
  for j=1:2
   y=top*(1.06+.09*(j-1));from=values(j);to=values(j+2);
   plot(from,y,'v','MarkerEdgeColor','none','MarkerFaceColor',colors(j,:));
   plot([from to],[y y],'-','Color',colors(j+2,:),'LineWidth',1);
   if to>from,m='>';else,m='<';end
   plot(to,y,m,'MarkerEdgeColor','none','MarkerFaceColor',colors(j+2,:));
  end
  legend(ax,[ln;hh;ll],{'relocators H→H','relocators L→L','relocators H→L','relocators L→H','homestayers H','homestayers L'},'Location','northwest','Box','off','FontSize',7);
  xlim([-.2 .2]);xlabel('Positive ROIs - Negative ROIs');ylabel('Proportion');box off;set(ax,'FontSize',8,'TickDir','out','LineWidth',.85);
  inset=axes(f,'Position',[.80 .48 .17 .30]);histogram(d.null_difference,40,'Normalization','pdf','FaceColor',[.8 .8 .8],'EdgeColor','none');hold on;
  red=xline(d.cross,'Color',[.698 .094 .169],'LineWidth',1.2);black=xline(d.same,'k:','LineWidth',1.2);
  title(sprintf('p = %.4f',d.p_cross),'FontSize',8);set(inset,'FontSize',6,'YTick',[]);box off;
  legend(inset,[red black],{'H→L − L→H','H→H − L→L'},'Location','southoutside','Box','off','FontSize',7);
 case 'roi_intervals'
  set(f,'Position',[100 100 280 450]);y=(numel(d.stable):-1:1)';hold on;m=d.stable(:);v=d.mover(:);fill([m;flipud(v)],[y;flipud(y)],d.light,'FaceAlpha',.25,'EdgeColor','none');errorbar(m,y,m-d.lo(:),d.hi(:)-m,'horizontal','o','Color',d.color,'MarkerSize',3,'CapSize',2);plot(v,y,'o-','Color',d.light,'MarkerSize',3,'LineWidth',.7);xline(0,'--','Color',[.6 .6 .6]);xlim([-.2 .2]);xlabel('Z-scored thickness');set(ax,'YTick',[],'FontSize',8,'TickDir','out','LineWidth',.85);box off;
 end
 out=fullfile(output_root,d.folder);if ~exist(out,'dir'),mkdir(out);end
 publication_export('savefig',f,fullfile(out,[d.name '.fig']));print(f,fullfile(out,[d.name '.svg']),'-dsvg','-painters');publication_export('exportgraphics',f,fullfile(out,[d.name '.png']),'Resolution',200);close(f);
 fprintf('EXPORTED %s/%s\n',d.folder,d.name);
end
if refresh_only,panels=D.panels;save(fullfile(package,'source_data','PlottingInputs','panels.mat'),'panels','-v7');disp('PLOTTING_CACHE_REFRESHED');end
end

