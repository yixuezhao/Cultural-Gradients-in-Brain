function reproduce_threshold_comparisons
here=fileparts(mfilename('fullpath'));package=fileparts(fileparts(here));
addpath(fullfile(package,'source_code','native_statistics'));
names={};
for model={'Nations_PC1','Nations_PC2','USA_TL'}
 for threshold=[80 85 90 95]
  names{end+1}=sprintf('EDFig2e_%s_%d',model{1},threshold);
 end
end
reproduce_native_statistics('ExtendedDataFigure2',names);
end
