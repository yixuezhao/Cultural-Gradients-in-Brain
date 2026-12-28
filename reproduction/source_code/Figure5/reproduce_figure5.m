function reproduce_figure5
% Render the cortical maps, scatterplots and null distributions.
here=fileparts(mfilename('fullpath'));addpath(here);
plot_figure5_statistics;
plot_figure5_brains;
end
