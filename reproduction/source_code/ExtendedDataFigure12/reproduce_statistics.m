function reproduce_statistics
here=fileparts(mfilename('fullpath'));addpath(fullfile(here,'..','native_statistics'));
reproduce_native_statistics('ExtendedDataFigure12');
end
