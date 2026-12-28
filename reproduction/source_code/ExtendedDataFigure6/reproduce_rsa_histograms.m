function reproduce_rsa_histograms(source_dir,output_root)
here=fileparts(mfilename('fullpath'));package=fileparts(fileparts(here));
if nargin<1,source_dir=fullfile(package,'source_data','ExtendedDataFigure6');end
if nargin<2,output_root=fullfile(package,'validation','reproduced');end
addpath(fullfile(package,'source_code','native_statistics'));panels=cell(2,1);
for pc=1:2
 s=load(fullfile(source_dir,sprintf('EDFig6_PC%d.mat',pc)));
 assert(isfield(s,'hist_null_dist'),'Export histogram inputs before plotting.');
 d=struct('folder','ExtendedDataFigure6','name',sprintf('EDFig6_PC%d_province',pc),'kind','histogram');
 d.null=s.hist_null_dist;d.observed=s.hist_real_val;d.p=s.hist_p;
 d.xlabel=['Correlation with ' char(s.hist_ref_name)];panels{pc}=d;
end
reproduce_native_statistics('ExtendedDataFigure6',{},panels,output_root);
end
