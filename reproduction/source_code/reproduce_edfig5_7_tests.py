"""Run the native MATLAB plotting entry point and export editable FIG panels."""
from pathlib import Path
import sys
root=next(p for p in Path(__file__).resolve().parents if p.name=='source_code')
sys.path.insert(0,str(root))
from matlab_plot_bridge import run
run(["reproduce_native_statistics('ExtendedDataFigure5')", "reproduce_native_statistics('ExtendedDataFigure7')"])
