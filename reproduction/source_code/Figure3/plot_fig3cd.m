function plot_fig3cd(source_file,output_root)
here=fileparts(mfilename('fullpath'));package=fileparts(fileparts(here));
if nargin<1,source_file=fullfile(package,'source_data','Figure3','Fig3cd_SourceData.mat');end
if nargin<2,output_root=fullfile(package,'validation','reproduced');end
S=load(source_file);D=load(fullfile(package,'source_data','PlottingInputs','panels.mat'));
names={'Fig3c_PC1','Fig3c_PC2','Fig3d_PC1','Fig3d_PC2'};
for k=1:numel(D.panels)
    d=D.panels{k};if ~ismember(d.name,names),continue;end
    pc=str2double(d.name(end));pre=sprintf('pc%d_',pc);
    if startsWith(d.name,'Fig3c'),v=S.([pre 'bar_values']);d.y=v([1 3 2 4 5]);
    else,d.x=-S.([pre 'target']);d.y=-S.([pre 'fitted']); % same minus different provinces
    end
    D.panels{k}=d;
end
addpath(fullfile(package,'source_code','native_statistics'));
reproduce_native_statistics('Figure3',names,D.panels,output_root);
end
