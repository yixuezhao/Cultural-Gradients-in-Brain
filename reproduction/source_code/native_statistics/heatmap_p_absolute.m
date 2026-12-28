function [p,ps,pp]=heatmap_p_absolute(d)
% Null arrays are draws x rows x columns; the last six maps are references.
n=size(d.matrix,1);p=nan(n);ps=nan(n);pp=nan(n);
for i=1:n,for j=1:n
 a=d.spin_null(:,i,j);b=d.permutation_null(:,i,j);
 if all(isfinite(a)),ps(i,j)=permutation_p_absolute(a,d.matrix(i,j));end
 if all(isfinite(b)),pp(i,j)=permutation_p_absolute(b,d.matrix(i,j));end
end,end
if d.symmetric_spin,ps=max(ps,ps');end
if d.symmetric_permutation,pp=max(pp,pp');end
both=isfinite(ps)&isfinite(pp);p(both)=max(ps(both),pp(both));
if d.spin_only_cells
 assert(ismember(n,[12 13]),'Expected six reference gradients after the cultural maps.');
 reference=false(n);reference(n-5:n,n-5:n)=true;
 p(reference)=ps(reference);
end
p(1:n+1:end)=NaN;
end
