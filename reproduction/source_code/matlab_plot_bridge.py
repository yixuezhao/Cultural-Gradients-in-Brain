"""Launch packaged MATLAB plotting functions."""
from pathlib import Path
import shutil,subprocess
def run(commands):
    root=Path(__file__).resolve().parent
    matlab=shutil.which('matlab')
    if not matlab:raise RuntimeError('MATLAB is required to export editable .fig files.')
    folders=[root/'native_statistics',root/'ExtendedDataFigure14',root/'ExtendedDataFigure15',root/'Figure2',root/'Figure4']
    script=';'.join("addpath('"+str(p).replace('\\','/').replace("'","''")+"')" for p in folders)
    script+=';'+ ';'.join(commands)
    subprocess.run([matlab,'-batch',script],cwd=root.parent,check=True)
