"""Rebuild B, J and K using the archived label permutations, paired bootstrap draws and ROI summaries."""
from pathlib import Path
from copy import deepcopy
import subprocess, tempfile, zipfile, argparse, json, math, itertools,re
from lxml import etree as et
A='{http://schemas.openxmlformats.org/drawingml/2006/main}'
R='{http://schemas.openxmlformats.org/officeDocument/2006/relationships}'
def st(s):return ''.join(e.text or '' for e in s.iter(A+'t'))
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--artwork-dir',type=Path,required=True)
parser.add_argument('--source-data',type=Path,default=Path(__file__).resolve().parents[2]/'source_data')
parser.add_argument('--output-dir',type=Path,required=True)
parser.add_argument('--soffice',default='soffice')
parser.add_argument('--summary',type=Path,help="Use a previously verified JSON export of the bootstrap statistics and bin counts.")
parser.add_argument('--nature',action='store_true',help='Retain lowercase panel labels.')
args=parser.parse_args()
z=zipfile.ZipFile(args.artwork_dir/'Fig_3_template.pptx')
p=et.fromstring(z.read('ppt/slides/slide3.xml'))
P='{http://schemas.openxmlformats.org/presentationml/2006/main}'
def ss(s):return s[0][0].get('id')
def children(p):return [s for s in p if s.tag in [P+'grpSp',P+'sp',P+'cxnSp',P+'pic']]
def geom(s):
 r=s[1].find(A+'xfrm') if s.tag!=P+'pic' else s[2].find(A+'xfrm')
 if r is None:return []
 return [int(v) for q in r for v in q.attrib.values()]
def rec(top,ox=0,oy=0,ax=1/12700,ay=1/12700):
 for s in children(top):
  g=geom(s)
  if not g:continue
  x,y,w,h=g[:4]
  u,v=x*ax+ox,y*ay+oy
  loc[ss(s)]=(s,u,v,w*ax,h*ay,ax,ay)
  if len(g)>4:
   a,b,c,d=g[4:];tx,ty=w*ax/(c or 1),h*ay/(d or 1);rec(s,u-tx*a,v-ty*b,tx,ty)
loc={};rec(p[0].find(P+'spTree'))
def write1(s,out,w=1080,h=738):
 r=deepcopy(s)
 for o in children(r[0].find(P+'spTree')):
  f=o.find('.//'+A+'xfrm/'+A+'off')
  if f is None:continue
  f.set('x',str(int(f.get('x'))+round(301*12700)));f.set('y',str(int(f.get('y'))+round(13*12700)))
 with zipfile.ZipFile(out,'w') as wr:
  for it in z.infolist():
   raw=et.tostring(r,encoding='UTF-8',xml_declaration=True,standalone=True) if it.filename=='ppt/slides/slide3.xml' else z.read(it)
   wr.writestr(deepcopy(it),raw)
def el(i):return loc[str(i)][0]
def rm(i):
 o=el(i);o.getparent().remove(o)
def pos(i,x=None,y=None,w=None,h=None,target=None):
 s,u,v,r,t,ax,ay=loc[str(i)]
 if target is not None:s=target
 off,ext=s[1].find(A+'xfrm')[:2]
 l,m,c,d=geom(el(i))[:4]
 for q,k,a in [(off,'x',l if x==None else l+(x-u)/ax),(off,'y',m if y==None else m+(y-v)/ay),(ext,'cx',c if w==None else w/ax),(ext,'cy',d if h==None else h/ay)]:q.set(k,str(round(a)))
def captions(r):
 for a in r.iter(P+'sp'):
  if re.fullmatch('[a-p]',st(a).strip()) and next(a.iter(A+'rPr'),{}).get('sz','-') in ['-','1400','1600']:
   for t in a.iter(A+'t'):t.text=(t.text or '').upper()
   for t in a.iter(A+'rPr'):t.set('b','1')
def newlab(i,txt):
 a=el(i);r=list(a.iter(A+'t'));r[0].text=txt
 for t in r[1:]:t.getparent().getparent().remove(t.getparent())
def newgroup(i,key,name):
 g=deepcopy(el(24));g[0][0].set('id',str(key));g[0][0].set('name',name)
 for e in children(g):g.remove(e)
 for e in g[0].findall('.//'+A+'extLst'):e.getparent().remove(e)
 # Retain the group's editable children with a 1:1 coordinate transform.
 r=g[1].find(A+'xfrm');f=el(i)[1].find(A+'xfrm')
 for j in [0,1]:
  r[j].attrib.update(f[j+2].attrib);r[j+2].attrib.update(f[j+2].attrib)
 return g
count=itertools.count(51000)
def graph(i,anchor,left,top,width,height,counts,scale,color,name,opacity=100000):
 g=newgroup(i,next(count),name);o,u,v,w,h,ax,ay=loc[str(anchor)]
 for k,value in enumerate(counts):
  if not value:continue
  a=deepcopy(el(29))
  for e in a[0].findall('.//'+A+'extLst'):e.getparent().remove(e)
  a[0][0].set('id',str(next(count)));a[0][0].set('name',name+' bin '+str(k+1)+' (n='+str(value)+')')
  q=a[1].find(A+'solidFill');q.clear();col=et.SubElement(q,A+'srgbClr',val=color)
  if opacity!=100000:et.SubElement(col,A+'alpha',val=str(opacity))
  t=height*value/scale;pos(anchor,left+width*k/len(counts),top+height-t,width/len(counts),t,a)
  g.append(a)
 return g
def markers(i,x):
 a=el(i);pos(i,x);ln=a[1].find(A+'ln')
 if ln is not None:ln.set('w','13716')
def prepare(data):
 if not args.nature:captions(p)
 for a in p.iter(P+'sp'):
  if st(a).strip() in ('No data','perm','spin') or ('origin' in st(a).lower() and len(st(a))<45):
   for t in a.iter(A+'bodyPr'):t.set('wrap','none')
 for i in [28,264]:
  r=list(el(i).iter(A+'t'));r[2].text='L';r[6].text='H'
 for k,row in enumerate(data):
  for name in ['cohendpool_control_posM','cohendpool_control_negM','diff_dist']:assert sum(row[name])==10000
  i=[310,309][k];parent=el(i)
  left=[426.6,606.5][k];right=[571.6,751.13][k];width=right-left;base=446.74;top=[384.36,384.74][k];height=base-top
  def xx(v):return left+width*(v+.45)/.9
  def point(v):return xx(row[v])
  for j in range(5):
   q=xx((j-2)*.2);pos([2344,2377][k]+j,x=q)
   t=[9628,9666][k]+j;pos(t,x=q-loc[str(t)][3]/2)
  if not k:
   for t in [2341,2354]:rm(t)
  else:
   for t in [2387,2388,3367,3434,3435]:rm(t)
  for n,num in enumerate(['cohendpool_control_posM','cohendpool_control_negM']):
   g=graph(i,[3465,3470][k],left,top,width,height,row[num],600,['E6A094','8DA1C6'][n],'PC%d %s ROIs'%(k+1,['positive','negative'][n]),80000)
   parent.insert(2+k+n,g)
  # Original arrow endpoints indicate the shift from mean homestayer d to the reverser contrast.
  for sign in range(2):
   a=xx(row[['cohendpool_control_posM_range','cohendpool_control_negM_range'][sign]][3])
   v=point(['treatcohendMP','treatcohendMN'][sign])
   u=point(['treatcohend_MHH_MLL_P','treatcohend_MHH_MLL_N'][sign])
   markers([[3465,3464],[3470,3430]][k][sign],u)
   markers([[3468,2342],[2390,2389]][k][sign],v)
   tri=[[3467,2409],[3438,3437]][k][sign];pos(tri,x=a-1.8,y=top-5.6)
   connector=[[3360,3354],[3365,3361]][k][sign]
   pos(connector,x=min(a,v),y=top-.35,w=abs(a-v))
  a=[9648,9690][k];newlab(a,'p = %.4f'%row['p_val_cross']);pos(a,x=[541.8,714.2][k],w=36.5)
  h=[9637,9675][k]
  for t in ([*range(9649,9657),9638] if not k else [*range(9691,9699),9676]):rm(t)
  # Retain the existing inset axis, labels, two reference lines and legend.
  x0,x1,bot,high=[(547.66,572.40,420.86,18.0),(719.99,744.15,420.64,18.0)][k]
  bars=row['diff_dist'];stdev,mu=row['diff_dist_range'][2:4]
  pts=[(x/100-.2,200/(math.sqrt(2*math.pi)*stdev)*math.exp(-.5*((x/100-.2-mu)/stdev)**2)) for x in range(81)]
  cap=max(max(bars),max(v for x,v in pts))
  g=graph(i,[3465,3470][k],x0,bot-high,x1-x0,high,bars,cap,'DDDDDD','PC%d positive minus negative'%(k+1))
  # The original grey path and bars are replaced by the curve and frequencies of the archived sample.
  shape=deepcopy(el([9638,9676][k]));shape[0][0].set('id',str(next(count)));shape[0][0].set('name','PC%d bootstrap normal fit'%(k+1))
  sp=shape[1];sp.remove(sp.find(A+'custGeom'));cg=et.Element(A+'custGeom');sp.insert(1,cg)
  for tag in ('avLst','gdLst','ahLst','cxnLst'):et.SubElement(cg,A+tag)
  et.SubElement(cg,A+'rect',l='l',t='t',r='r',b='b')
  path=et.SubElement(et.SubElement(cg,A+'pathLst'),A+'path',w='80000',h='60000',fill='none')
  for nn,(x,val) in enumerate(pts):et.SubElement(et.SubElement(path,A+('lnTo' if nn else 'moveTo')),A+'pt',x=str(nn*1000),y=str(round(60000*(1-val/cap))))
  pos([3465,3470][k],x0,bot-high,x1-x0,high,shape)
  g.append(shape)
  # Inset backgrounds behind data and in front of main plot, inside the original group.
  for t in ([9639] if not k else [9677]):rm(t)
  a=el([9637,9674][k]);parent.insert(parent.index(a),g)
  for q,num in zip([[9657,3343],[9699,3345]][k],['diff_treat_cross','diff_treat_same']):
   pos(q,x=x0+(x1-x0)*(row[num]+.2)/.8,y=bot-high,h=high)
  for q in ([28,256] if not k else [264,272]):
   for t in el(q).iter(A+'bodyPr'):t.set('wrap','none')
 pos(24,x=429.2,y=385.3)
 if True:
  for i in [27,281,19465,257,282,283]:
   for t in el(i).iter(A+'bodyPr'):t.set('wrap','none')
 for i,(obj,x,y,w,h,*_) in loc.items():
  if obj.tag!=P+'sp':continue
  lab=st(obj).strip()
  if lab in ('perm','spin','–1','−1','No data'):
   pos(i,x=x-(0 if lab=='No data' else 1.1),w=w+(5 if lab=='No data' else 2.2))
 for i in [27,281,19465,257,282,283]:
  for t in el(i).iter(A+'t'):t.text=t.text.replace(' – ','–').replace(' (','(').lstrip()
  for t in el(i).iter(A+'rPr'):t.set('sz','450');t.set('spc','-14')
 for i in [9644,9645,9646,9684,9685,9686,9687,9688]:
  for t in el(i).iter(A+'rPr'):t.set('sz','350')
 for i in [8493,7813]:
  pos(i,x=loc[str(i)][1]-1.1)
 for i in [3332,3334,5383,5385]:
  pos(i,x=loc[str(i)][1]-1.45,w=loc[str(i)][3]+2.9)
 for i in [5665,5685,8491,7802]:
  pos(i,y=loc[str(i)][2]-1.85)
 for i in [27,281,19465,257]:
  for t in el(i).iter(A+'rPr'):t.set('spc','-29')
 for i in [27,281,19465,257,282,283]:
  tt=next(el(i).iter(A+'t'));tt.text=tt.text.replace('ROIs(','ROIs (')
  pos(i,y=loc[str(i)][2]+.95)
 pos(24,x=428.7,y=384.95)
 for i in [58,7233]:
  parent=el(i)
  a=next(x for x in parent if x.find('.//'+A+'blip') is not None)
  box=deepcopy(a[0][0]);para=box.find('.//'+A+'p')
  for v in list(para)[2:]:para.remove(v)
  para[1].find(A+'t').text='Cross-ROI R²'
  pp=box.find('.//'+A+'bodyPr');pp.set('wrap','none');pp.set('anchor','ctr')
  for k in ['tIns','bIns','lIns','rIns']:pp.set(k,'0')
  for q in list(pp):pp.remove(q)
  et.SubElement(pp,A+'noAutofit');parent.replace(a,box)

def get_stats(path):
 import h5py,numpy as np
 res=[]
 with h5py.File(path) as h:
  d=h['Fig4_ED9_Data']
  for pc in range(2):
   def vals(k):return h[d[k][()].ravel()[pc]][()].ravel()
   row={k:float(vals(k).item()) for k in ['treatcohendMP','treatcohendMN','treatcohend_MHH_MLL_P','treatcohend_MHH_MLL_N','diff_treat_cross','diff_treat_same','p_val_cross','p_val_same']}
   null=vals('diff_dist')
   np.testing.assert_allclose(null,vals('cohendpool_control_posM')-vals('cohendpool_control_negM'),atol=1e-12)
   for name in ['cross','same']:
    obs=row['diff_treat_'+name]
    prob=min(1.,2*min(np.mean(null<=obs),np.mean(null>=obs)))
    np.testing.assert_allclose(prob,row['p_val_'+name],atol=1e-12)
   for k in ['cohendpool_control_posM','cohendpool_control_negM','diff_dist']:
    v=vals(k)
    row[k]=np.histogram(v,np.linspace(-.2,.6,41) if k=='diff_dist' else np.linspace(-.45,.45,91))[0].tolist()
    row[k+'_range']=[v.min(),v.max(),v.std(ddof=1),v.mean(),len(v)]
   res.append(row)
 return res

def get_BK(root):
 import h5py,numpy as np,csv
 rows=[]
 q=list(csv.DictReader((root/'Fig3_permutation_draws.csv').open(encoding='utf-8-sig')))
 for i in range(2):
  def unpack(f,k):
   with h5py.File(root/f) as h:return {key:h[a[()].ravel()[i]][()].T.squeeze() for key,a in h[k].items()}
  b=unpack('Fig3_ExtFig9_SourceData.mat','ExtFig9_Data')
  d=unpack('Fig3_ExtFig9_SourceData_2.mat','Fig4_ED9_Data')
  x=b['null_dist_move']
  ref=np.array([float(v['value'])for v in q if int(v['PC'])==i+1 and v['comparison']=='stayer_relocator'])
  assert len(x)==5000
  np.testing.assert_allclose(x,ref,atol=1e-12)
  rs=[np.corrcoef(b['brainmap_global'],b['beta_'+k])[0,1]for k in ('stay','move')]
  z=(np.arctanh(rs[0])-np.arctanh(rs[1]))/np.sqrt(2/(len(b['brainmap_global'])-3))
  assert abs(z-b['z_diff_move'])<1e-10
  tail=min(sum(x>=z),sum(x<=z))
  edges=np.linspace(-8,5,31);cts=np.histogram(x,edges)[0]
  assert cts.sum()==5000
  row=dict(z=float(z),r=list(map(float,rs)),p=float(2*tail/5000),ntail=int(tail),mean=float(x.mean()),sd=float(x.std(ddof=1)),counts=cts.tolist())
  for side in ('pos','neg'):
   ix=d['idx_'+side+'_sorted'].astype(int)-1
   vals=np.c_[d['mean_stable_'+side],d['obs_d_'+side],d['ci_stable_'+side]][ix]
   assert np.max(np.abs(vals))<.4 and np.all(vals[:,2]<vals[:,0]) and np.all(vals[:,3]>vals[:,0])
   row[side]=vals.tolist()
  rows.append(row)
 return rows

def shapepath(parent,name,points,fill=None,stroke=None,lw=.8,dash=False,alpha=100000,ellipse=False):
 # Coordinates in parent space in points for K, local drawing units for B.
 x,y=zip(*points);left=min(x);top=min(y);w=max(.001,max(x)-left);h=max(.001,max(y)-top)
 q=et.SubElement(parent,P+'sp');nv=et.SubElement(q,P+'nvSpPr')
 et.SubElement(nv,P+'cNvPr',id=str(next(count)),name=name);et.SubElement(nv,P+'cNvSpPr');et.SubElement(nv,P+'nvPr')
 b=et.SubElement(q,P+'spPr');t=et.SubElement(b,A+'xfrm')
 et.SubElement(t,A+'off',x=str(round(left*12700)),y=str(round(top*12700)));et.SubElement(t,A+'ext',cx=str(round(w*12700)),cy=str(round(h*12700)))
 if ellipse:et.SubElement(et.SubElement(b,A+'prstGeom',prst='ellipse'),A+'avLst')
 else:
  c=et.SubElement(b,A+'custGeom')
  for u in ['avLst','gdLst','ahLst','cxnLst']:et.SubElement(c,A+u)
  et.SubElement(c,A+'rect',l='l',t='t',r='r',b='b')
  path=et.SubElement(et.SubElement(c,A+'pathLst'),A+'path',w='100000',h='100000',fill='norm' if fill else 'none')
  for i,(xx,yy)in enumerate(points):
   et.SubElement(et.SubElement(path,A+('lnTo' if i else 'moveTo')),A+'pt',x=str(round((xx-left)*100000/w)),y=str(round((yy-top)*100000/h)))
  if fill:et.SubElement(path,A+'close')
 if fill:
  color=et.SubElement(et.SubElement(b,A+'solidFill'),A+'srgbClr',val=fill)
  if alpha!=100000:et.SubElement(color,A+'alpha',val=str(alpha))
 else:et.SubElement(b,A+'noFill')
 line=et.SubElement(b,A+'ln',w=str(round(lw*12700)))
 if stroke:
  et.SubElement(et.SubElement(line,A+'solidFill'),A+'srgbClr',val=stroke)
  if dash:et.SubElement(line,A+'prstDash',val='dash')
  et.SubElement(line,A+'round')
 else:et.SubElement(line,A+'noFill')
 return q
def group_at(anchor,name,left,top,width,height):
 orig=el(anchor);parent=orig.getparent()
 g=et.Element(P+'grpSp');nv=et.SubElement(g,P+'nvGrpSpPr')
 et.SubElement(nv,P+'cNvPr',id=str(next(count)),name=name);et.SubElement(nv,P+'cNvGrpSpPr');et.SubElement(nv,P+'nvPr')
 t=et.SubElement(et.SubElement(g,P+'grpSpPr'),A+'xfrm')
 for k in ['off','ext','chOff','chExt']:
  if k.endswith('ff'):et.SubElement(t,A+k,x=str(round(left*12700)),y=str(round(top*12700)))
  else:et.SubElement(t,A+k,cx=str(round(width*12700)),cy=str(round(height*12700)))
 pos(anchor,left,top,width,height,target=g)
 parent.insert(parent.index(orig),g)
 return g

def update_bk(rows):
 for i,row in enumerate(rows):
  pc='PC%d '%(i+1)
  zero,scale,bot,ht=[(-142.675,1.43,374.73,21.4),(-7.09,.652,375.4,20.6)][i]
  # The PC2 inset used a much wider scale. Retain its labelled ticks.
  ht=float(ht);span=[10,20][i]
  anchor=[5386,3335][i];g=group_at(anchor,pc+'group-label permutations',zero-scale*span,bot-ht-2,2*scale*span,ht+2)
  for k in ([5386,5387,5388] if not i else [3335,3336,3337]):rm(k)
  bins=row['counts'];freq=lambda x:5000*(13/30)/(math.sqrt(2*math.pi)*row['sd'])*math.exp(-.5*((x-row['mean'])/row['sd'])**2)
  cap=max(max(bins),freq(row['mean']))
  def point(x,v):return zero+x*scale,bot-v*ht/cap
  for j,n in enumerate(bins):
   if n:
    lo=-8+j*13/30;hi=lo+13/30
    shapepath(g,pc+'bin %d n=%d'%(j+1,n),[point(lo,0),point(lo,n),point(hi,n),point(hi,0)],fill='E7E6E6')
  shapepath(g,pc+'fitted normal curve',[point(u/10,freq(u/10))for u in range(-83,70)],stroke='4D4D4D',lw=.45)
  shapepath(g,pc+'observed Z %.6f'%row['z'],[point(row['z'],0),point(row['z'],1.05*cap)],stroke='C00000',lw=.71)
  lab=[5392,3341][i];newlab(lab,'= %.4f'%row['p'] if row['ntail'] else '≈ 0')
  for k,x,wid in zip(([5390,5391,5392] if i==0 else [3339,3340,3341]),[zero-24,zero-18,zero-6],[8.6,11.65,30.9]):
   pos(k,x=x,w=479748*loc[str(k)][5] if k==3341 and not row['ntail'] else wid)
   for t in el(k).iter(A+'bodyPr'):t.set('wrap','none')
  for k,word in zip(([5370,5372] if not i else [3325,3327]),['Homestayers','Relocators']):
   next(el(k).iter(A+'t')).text=word
   pos(k,x=loc[str(k)][1]-(17 if not i else 6),w=96)
   for v in el(k).iter(A+'rPr'):v.set('sz','650')
   for t in el(k).iter(A+'bodyPr'):t.set('wrap','none')
  for dot in ([5371,5373] if not i else [3326,3328]):pos(dot,x=loc[str(dot)][1]-(17 if not i else 6))
  # Map the inset axis to the difference of the two standardized effects.
  k=[9647,9689][i];newlab(k,'Δd (pos − neg)')
  pos(k,x=loc[str(k)][1]-4.8,w=45.6)
  for t in el(k).iter(A+'bodyPr'):t.set('wrap','none')
  anchor=[9713,9728][i]
  x0=[499.2,678.86][i];xx=lambda v:x0+182*v
  base=[684.0,683.8][i];ystart=[511.4,514.8][i];spacing=(base-ystart)/max(len(row['pos']),len(row['neg']))
  g=group_at(anchor,pc+'ROI effects',x0-74,ystart-4,148,base-ystart+9);rm(anchor)
  shapepath(g,pc+'axis',[(xx(-.4),base),(xx(.4),base)],stroke='262626')
  for j in range(-2,3):shapepath(g,pc+'tick',[(xx(j*.2),base),(xx(j*.2),base+4)],stroke='262626')
  shapepath(g,pc+'zero',[(x0,ystart-4),(x0,base)],stroke='9C9C9C',dash=True,lw=.6)
  for side,dark,light,bar in [('pos','D6604D','E6A094','CAA19A'),('neg','4163A0','8DA1C6','99A4B9')]:
   vals=row[side]
   one,two=[[(xx(a[j]),ystart+l*spacing)for l,a in enumerate(vals)] for j in [0,1]]
   shapepath(g,pc+side+' envelope',one+two[::-1],fill=light,alpha=19000)
   shapepath(g,pc+side+' homestayers',one,stroke=dark,lw=1.22)
   shapepath(g,pc+side+' reversers',two,stroke=bar,dash=True,lw=.61)
   for j,(v,t,lo,hi) in enumerate(vals):
    y=ystart+j*spacing;lab=pc+side+' rank '+str(j+1)
    shapepath(g,lab+' 95% CI',[(xx(lo),y),(xx(hi),y)],stroke=bar,lw=.84)
    for x in [xx(lo),xx(hi)]:shapepath(g,lab+' cap',[(x,y-2.02),(x,y+2.02)],stroke=bar)
  for side,dark,light in [('pos','D6604D','E6A094'),('neg','4163A0','8DA1C6')]:
   for j,(v,t,lo,hi) in enumerate(row[side]):
    y=ystart+j*spacing
    for label,x,c in [('homestayers',xx(v),dark),('reversers',xx(t),light)]:
     shapepath(g,pc+side+' rank '+str(j+1)+' '+label,[(x-2.34,y-2.34),(x+2.34,y+2.34)],fill=c,ellipse=True)
 for k,c in [(288,'8DA1C6'),(289,'E6A094'),(290,'4163A0'),(291,'D6604D')]:
  next(el(k)[1].iter(A+'srgbClr')).set('val',c)

 for k in [8126,11809]:newlab(k,'Homestayers − relocators')
 newlab(11800,'Cultural gradient difference by province of residence')
 for k in [8126,11809,11800]:
  for t in el(k).iter(A+'bodyPr'):t.set('wrap','none')

def main():
 stats=json.loads(args.summary.read_text()) if args.summary else get_stats(args.source_data/'Figure3/Fig3_ExtFig9_SourceData_2.mat')
 dest=args.output_dir.resolve()
 dest.mkdir(parents=True,exist_ok=True)
 ppt=dest/'Fig_3.pptx'
 if ppt.exists():raise FileExistsError('Use a new output directory')
 (dest/'Fig3J_statistics.json').write_text(json.dumps(stats,indent=2))
 prepare(stats)
 bk=json.loads((args.artwork_dir/'Fig3BK_statistics.json').read_text()) if args.summary else get_BK(args.source_data/'Figure3')
 update_bk(bk)
 write1(p,ppt)
 with tempfile.TemporaryDirectory() as tmp:
  subprocess.run([args.soffice,'-env:UserInstallation='+Path(tmp).resolve().as_uri(),'--headless','--convert-to','pdf:impress_pdf_Export:{"UseLosslessCompression":{"type":"boolean","value":"true"},"ReduceImageResolution":{"type":"boolean","value":"false"}}','--outdir',str(dest),str(ppt)],check=True)
 import pymupdf as ft
 with ft.open(dest/'Fig_3.pdf') as pdf:
  page=pdf[0]
  assert len(pdf)==1
  (dest/'Fig_3.svg').write_text(page.get_svg_image(text_as_path=True),encoding='utf-8')
  pix=page.get_pixmap(matrix=ft.Matrix(5,5),colorspace=ft.csRGB,alpha=False)
  pix.set_dpi(831,831)
  pix.save(str(dest/'Fig_3.png'))
if __name__=='__main__':main()
