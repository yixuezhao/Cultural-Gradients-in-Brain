function reproduce_rsa_slope
% Export Figure 4 and ED12 panels using the packaged source data.
here=fileparts(mfilename('fullpath'));P=fileparts(fileparts(here));
addpath(here,fullfile(P,'source_code/native_statistics'),fullfile(P,'source_code/ExtendedDataFigure12'));
reproduce_native_statistics('Figure4');
reproduce_native_statistics('ExtendedDataFigure12');
reproduce_example_rdms;
plot_fig4_surfaces;
plot_edfig12_surfaces;
end
