"""Compute word-frequency PCA and province-level tightness correlations."""
from pathlib import Path
import json
import argparse
import numpy as np
import pandas as pd
from scipy.io import savemat
from scipy.stats import norm,rankdata,pearsonr,t

P=Path(__file__).resolve().parents[2]
out=P/'source_data/SupplementaryFigure1'
default_out=out
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--input',type=Path,default=out/'word_counts_and_scores.csv')
parser.add_argument('--output',type=Path,default=out)
args=parser.parse_args();out=args.output;out.mkdir(parents=True,exist_ok=True)
d=pd.read_csv(args.input)
t_words=['一致','不准','严格','强制','执行','禁止','约束','维护','遵从','限制']
l_words=['允许','创造','变化','开放','灵活','自主','自由','适应','选择','鼓励']
counts=d[t_words+l_words].to_numpy(float);total=counts.sum(axis=1)
scores=[];variance=[];loadings=[]
for cols,key in [(slice(0,10),'pc1_T_clean'),(slice(10,20),'pc1_L_clean')]:
    x=counts[:,cols]/total[:,None];x-=x.mean(axis=0)
    u,s,v=np.linalg.svd(x,full_matrices=False);score=u[:,0]*s[0]
    sign=1 if np.dot(score,d[key])>0 else -1
    score*=sign;v[0]*=sign
    scores.append(score);variance.append(100*s*s/(s*s).sum());loadings.append(v.T)
raw=d[['pc1_Diff_clean','pc1_T_clean','pc1_L_clean']].to_numpy()
np.testing.assert_allclose(raw[:,0],raw[:,1]-raw[:,2],atol=1e-12)
x=np.column_stack([norm.ppf((rankdata(v,method='dense')-.375)/(len(d)+.25)) for v in raw.T])
y=d.z_tightness_control.to_numpy();statistics=np.array([pearsonr(v,y) for v in x.T])
fits=[]
for v in x.T:
    slope,intercept=np.polyfit(v,y,1);xx=np.linspace(v.min()-.05*np.ptp(v),v.max()+.05*np.ptp(v),100)
    yy=slope*xx+intercept;se=np.sqrt(np.sum((y-(slope*v+intercept))**2)/(len(v)-2))
    delta=t.ppf(.975,len(v)-2)*se*np.sqrt(1/len(v)+(xx-v.mean())**2/np.sum((v-v.mean())**2))
    fits.append(np.column_stack([xx,yy,yy-delta,yy+delta]))
translation=json.loads((default_out/'province_names.json').read_text(encoding='utf-8'))
names=np.array([translation[s.strip()] for s in d.names])
table=np.array([
 ['constrain','约束','allow','允许'],['uniformity','一致','freedom','自由'],
 ['enforce','执行','create','创造'],['proscribe','禁止','variability','变化'],
 ['abide','遵从','autonomy','自主'],['circumscribe','限制','openness','开放'],
 ['uphold','维护','flexibility','灵活'],['forbid','不准','adapt','适应'],
 ['strict','严格','encourage','鼓励'],['force','强制','choose','选择']])
values=dict(word_counts=counts,word_labels=np.array(t_words+l_words),province_names=names,
    explained=np.array(variance),loadings=np.array(loadings),word_frequency_pca_scores=np.array(scores).T,scores=raw,x=x,y=y,
    r=statistics[:,0],p=statistics[:,1],fit=np.array(fits),dictionary=table)
np.savez_compressed(out/'SuppFig1.npz',**values)
mat_values={k:v.astype(object) if v.dtype.kind=='U' else v for k,v in values.items()}
for key in ('word_labels','dictionary'):
    cells=np.empty(values[key].shape,dtype=object)
    for index in np.ndindex(cells.shape):
        cells[index]=np.frombuffer(str(values[key][index]).encode('utf-16-le'),dtype='<u2')
    mat_values[key]=cells
savemat(out/'SuppFig1.mat',mat_values,do_compression=True)
pd.DataFrame(dict(province=names,TL=y,difference=x[:,0],tightness=x[:,1],looseness=x[:,2])).to_csv(out/'SuppFig1c_scatter.csv',index=False)
print('SuppFig1 r/p:',statistics.tolist())
