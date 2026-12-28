function reproduce_mediation_statistics
here=fileparts(mfilename('fullpath'));addpath(fullfile(here,'..','native_statistics'));
names={'Fig4_PC1_violin','Fig4_PC1_scatter','Fig4_PC1_permutation', ...
       'Fig4_PC2_violin','Fig4_PC2_scatter','Fig4_PC2_permutation'};
reproduce_native_statistics('Figure4',names);
end
