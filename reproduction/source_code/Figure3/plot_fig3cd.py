"""Run the native MATLAB plotting entry point and export editable FIG panels."""
from pathlib import Path
import sys
root=next(p for p in Path(__file__).resolve().parents if p.name=='source_code')
sys.path.insert(0,str(root))
from matlab_plot_bridge import run
folder=str(Path(__file__).resolve().parent).replace('\\','/').replace("'","''")
run([f"addpath('{folder}')", "plot_fig3cd"])
