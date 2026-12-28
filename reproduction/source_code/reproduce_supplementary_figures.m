function reproduce_supplementary_figures
root=fileparts(mfilename('fullpath'));addpath(root);
for k=1:4,addpath(fullfile(root,sprintf('SupplementaryFigure%d',k)));feval(sprintf('reproduce_suppfig%d',k));end
end
