function reproduce_roi_selection
here=fileparts(mfilename('fullpath'));
d=load(fullfile(here,'..','..','source_data','Figure3','Fig3i_ROI_selection.mat'));
for k=1:2
 g=d.canonical_gradient(:,k);b=d.birthplace_beta(:,k);
 pos=g>prctile(g,66) & b>prctile(b,90);
 neg=g<prctile(g,33) & b<prctile(b,10);
 assert(isequal(pos,logical(d.posidx(:,k))));
 assert(isequal(neg,logical(d.negidx(:,k))));
 fprintf('PC%d: %d positive ROIs, %d negative ROIs.\n',k,sum(pos),sum(neg));
 disp(d.brain_var(pos));disp(d.brain_var(neg));
end
end
