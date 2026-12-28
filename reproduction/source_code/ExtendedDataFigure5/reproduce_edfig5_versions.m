function reproduce_edfig5_versions(version,source_directory,output_root)
here=fileparts(mfilename('fullpath'));package=fileparts(fileparts(here));
addpath(fullfile(package,'source_code','native_statistics'));
versions={'PC12_recruit','PC123_recruit'};
if nargin>0,assert(ismember(version,versions));versions={version};end
if nargin<3,output_root=fullfile(package,'validation','reproduced');end
for v=versions
 folder=fullfile('ExtendedDataFigure5',v{1});panels={};
 for pc=1:2
  source=fullfile(package,'source_data',folder);if nargin>=2,source=source_directory;end
  d=load(fullfile(source,sprintf('EDFig5_PC%d.mat',pc)));
  d.p_province=permutation_p_absolute(d.province_null,d.partial_beta);d.p_spin=permutation_p_absolute(d.spin_null,d.spin_beta);
  prefix=sprintf('EDFig5_PC%d_',pc);primary=double(d.primary_index)+1;spinprimary=double(d.spin_primary_index)+1;
  panels{end+1}=struct('folder',folder,'name',[prefix 'comparison'],'kind','combat_comparison',...
   'x',d.combat,'y',d.expcs,'xlabel','ComBat effect','ylabel','Artifact removal effect');
  panels{end+1}=struct('folder',folder,'name',[prefix 'province_violin'],'kind','violin',...
   'beta',d.partial_beta,'null',d.province_null,'p',d.p_province,'labels',{d.names});
  panels{end+1}=struct('folder',folder,'name',[prefix 'spin_violin'],'kind','violin',...
   'beta',d.spin_beta,'null',d.spin_null,'p',d.p_spin,'labels',{d.spin_names});
  stats=sprintf('partial \\beta = %.3f, p_{spin} = %.4f',d.partial_beta(primary),d.p_spin(spinprimary));
  labels=string(d.names);
  panels{end+1}=struct('folder',folder,'name',[prefix 'gradient'],'kind','scatter',...
   'x',d.gradients(:,primary),'y',d.combat,'xlabel',char(labels(primary)),...
   'ylabel',sprintf('Culture PC%d effect',pc),'stats',stats,'lh',startsWith(string(d.roi_names),'lh_'));
  panels{end+1}=struct('folder',folder,'name',[prefix 'permutation'],'kind','histogram',...
   'null',d.province_null(:,primary),'observed',d.partial_beta(primary),'p',d.p_province(primary),'xlabel','Partial \beta');
 end
 reproduce_native_statistics(folder,{},panels,output_root);
end
end
