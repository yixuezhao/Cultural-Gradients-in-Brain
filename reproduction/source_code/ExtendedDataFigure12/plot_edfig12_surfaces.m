function plot_edfig12_surfaces
here=fileparts(mfilename('fullpath'));
addpath(fullfile(here,'..','Figure4'));
plot_hierarchy_surfaces(fullfile(here,'..','..'),'ExtendedDataFigure12','EDFig12');
end
