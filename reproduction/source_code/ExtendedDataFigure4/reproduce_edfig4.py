from pathlib import Path
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
plt.rcParams.update({'font.family':'Arial','font.size':8,'axes.labelsize':8,'xtick.labelsize':8,'ytick.labelsize':8,'axes.linewidth':.85,'lines.linewidth':.85,'xtick.major.width':.85,'ytick.major.width':.85})
from mpl_toolkits.mplot3d.art3d import Poly3DCollection
package=Path(__file__).resolve().parents[2];src=package/'source_data/ExtendedDataFigure4';out=package/'validation/reproduced/ExtendedDataFigure4';out.mkdir(parents=True,exist_ok=True)
mesh=np.load(src/'EDFig4_surface.npz')
import sys
sys.path.insert(0,str(package/'source_code'))
from matlab_plot_bridge import run
if '--maps-only' not in sys.argv:
 run(["reproduce_native_statistics('ExtendedDataFigure4')"])
fig=plt.figure(figsize=(12,6),layout='constrained')
for pc in [1,2]:
 d=np.load(src/f'EDFig4_PC{pc}.npz');lim=np.ceil(np.nanmax(abs(d['t'])));row_axes=[]
 for j,(hemi,az) in enumerate([('lh',180),('lh',0),('rh',0),('rh',180)]):
  v=mesh[hemi+'_inflated_vertices'];f=mesh[hemi+'_inflated_faces'].astype(int);f=f-1 if f.min()==1 else f
  val=d['t'][:10242] if hemi=='lh' else d['t'][10242:];color=plt.cm.RdBu_r((val+lim)/(2*lim));color[mesh['cortex_'+hemi]==0,:3]=.8
  ax=fig.add_subplot(2,4,(pc-1)*4+j+1,projection='3d');ax.add_collection3d(Poly3DCollection(v[f],facecolors=color[f].mean(axis=1),edgecolors='none',rasterized=True))
  ax.auto_scale_xyz(v[:,0],v[:,1],v[:,2]);ax.view_init(elev=0,azim=az);ax.set_box_aspect(np.ptp(v,axis=0));ax.set_axis_off();ax.set_title(f'PC{pc} {hemi}');row_axes.append(ax)
 fig.colorbar(plt.cm.ScalarMappable(norm=plt.Normalize(-lim,lim),cmap='RdBu_r'),ax=row_axes,shrink=.5,label='t')
fig.savefig(out/'EDFig4_surfaces.png',dpi=180);fig.savefig(out/'EDFig4_surfaces.pdf',dpi=180)
