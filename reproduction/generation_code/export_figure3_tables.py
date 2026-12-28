"""Export tabular values for Figure 3 cortical maps and permutation tests."""
from pathlib import Path
import argparse,csv,h5py,numpy as np
from scipy.io import loadmat
P=Path(__file__).resolve().parents[1];D=P/'source_data/Figure3'
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--statistics-only',action='store_true')
args=parser.parse_args()
names=np.asarray(loadmat(D/'Fig3i_ROI_selection.mat',simplify_cells=True)['brain_var']).ravel()
def write(name,header,rows):
 with (D/name).open('w',newline='',encoding='utf-8-sig') as f:w=csv.writer(f);w.writerow(header);w.writerows(rows)
maps=[];nulls=[];stats=[]
with h5py.File(D/'Fig3_ExtFig9_SourceData.mat') as h:
 fields=h['ExtFig9_Data']
 def get(name,k):return h[fields[name][()].flat[k]][()].ravel()
 for k in range(2):
  keys=['brainmap_global','beta_stay','beta_move','beta_org','beta_imm','beta_int','beta_adp','imm_T_map','int_T_map','adp_T_map']
  arrays=[get(n,k) for n in keys]
  for j in range(308):maps.append([k+1,j+1,str(names[j]),*[float(v[j]) for v in arrays]])
  for test,obskey,nullkey in [('stayer_relocator','z_diff_move','null_dist_move'),('relocation','r_imm','nullprv_r_imm'),('deculturation','r_int','nullprv_r_int'),('acculturation','r_adp','nullprv_r_adp')]:
   obs=float(get(obskey,k)[0]);v=get(nullkey,k)
   p_value = min(1., 2 * min(np.mean(v <= obs), np.mean(v >= obs)))
   stats.append([k+1,test,obs,float(p_value),len(v)])
   nulls.extend([[k+1,test,j+1,float(value)] for j,value in enumerate(v)])
if not args.statistics_only:
 write('Fig3_cortical_maps.csv',['PC','ROI_order_1based','ROI',*keys],maps)
 write('Fig3_permutation_draws.csv',['PC','comparison','draw','value'],nulls)
write('Fig3_permutation_statistics.csv',['PC','comparison','observed','two_sided_permutation_p','draws'],stats)
print(stats)
