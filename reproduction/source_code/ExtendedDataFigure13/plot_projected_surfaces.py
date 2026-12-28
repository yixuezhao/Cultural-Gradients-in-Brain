"""Render ROI values on the saved projected cortical mesh."""
import numpy as np
from matplotlib.collections import PolyCollection
import matplotlib.pyplot as plt

def draw(ax,values,scenes,limit):
 cmap=plt.get_cmap('RdBu_r')
 for sc in scenes:
  xy=sc['vertices'].copy();right=int(str(sc['hemi'])=='rh')
  xy[:,0]=((xy[:,0]-25)/500+right)*.5
  xy[:,1]=((xy[:,1]-70)/340+int(sc['view']))*.5
  roi=sc['roi'].astype(int).ravel();valid=roi>0;colors=np.full((len(roi),3),.87)
  colors[valid]=cmap(np.clip((values[roi[valid]-1]+limit)/(2*limit),0,1))[:,:3]
  colors*=sc['shade'].reshape(-1,1)
  faces=sc['faces'].astype(int)-1
  ax.add_collection(PolyCollection(xy[faces],facecolors=colors[faces].mean(axis=1),edgecolors='none',rasterized=True))
  bd=sc['boundary'].copy();bd[:,0]=((bd[:,0]-25)/500+right)*.5;bd[:,1]=((bd[:,1]-70)/340+int(sc['view']))*.5
  ax.plot(bd[:,0],bd[:,1],color='#d1d1d1',lw=.15)
 ax.set(xlim=(0,1),ylim=(1,0));ax.set_aspect('equal');ax.axis('off')
