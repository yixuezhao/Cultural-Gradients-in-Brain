function reproduce_edfig13_heatmaps
% Recalculate heatmap p values from the packaged null correlations.
root=fileparts(fileparts(mfilename('fullpath')));
addpath(root,fullfile(root,'native_statistics'));
reproduce_native_statistics('ExtendedDataFigure13',{'EDFig13_china_heatmap','EDFig13_nations_heatmap'});
end
