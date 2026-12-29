from pathlib import Path
import numpy as np,shapefile
from scipy.io import loadmat
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import Wedge
package=Path(__file__).resolve().parents[2];d=loadmat(package/'source_data/ExtendedDataFigure2/EDFig2a_china_counts.mat',simplify_cells=True);counts=d['counts_matrix'];out=package/'validation/reproduced/ExtendedDataFigure2'
out.mkdir(parents=True, exist_ok=True)
fig,ax=plt.subplots(figsize=(10,8),layout='constrained')
for name in ['bou2_4l.shp','bou1_4l.shp']:
 reader=shapefile.Reader(str(package/'source_data/Figure1/map_geometry'/name),encoding='utf-8')
 for shape in reader.shapes():
  pts=np.asarray(shape.points);parts=list(shape.parts)+[len(pts)]
  for start,end in zip(parts[:-1],parts[1:]):ax.plot(pts[start:end,0],pts[start:end,1],color='.75',lw=.4,zorder=0)
colors=plt.cm.RdBu(np.linspace(.05,.95,counts.shape[1]));totals=counts.sum(axis=1)
for i,(lon,lat) in enumerate(zip(d['prov_lons'],d['prov_lats'])):
 angle=0;radius=.25+1.0*np.sqrt(totals[i]/totals.max())
 start_angle=angle
 for j,n in enumerate(counts[i]):
  end=angle+360.0*float(n)/totals[i]
  if n:ax.add_patch(Wedge((lon,lat),radius,angle,end,facecolor=colors[j],edgecolor='white',lw=.2))
  angle=end
 if totals[i]: assert np.isclose(angle, 360.0 + start_angle)
ax.set(xlim=(73,136),ylim=(18,54),xlabel='Longitude',ylabel='Latitude',title=f'China province–centre composition (N={int(counts.sum())})');ax.set_aspect('equal')
fig.savefig(out/'EDFig2a_china.png',dpi=200);fig.savefig(out/'EDFig2a_china.pdf')
