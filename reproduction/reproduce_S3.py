"""Recalculate and render Science fig. S3 from the 31 provincial word-count profiles."""
import os
from pathlib import Path
import runpy
import shutil
import subprocess
import sys
import numpy as np
from scipy.io import loadmat

ROOT = Path(__file__).resolve().parent
SRC = ROOT / 'source_data' / 'SupplementaryFigure1'
GEN = ROOT / 'generation_code' / 'SupplementaryFigure1'
OUT = ROOT / 'validation' / 'Science' / 'Fig_S3'

def run(entry, args):
    old = sys.argv
    try:
        sys.argv = [str(entry), *map(str, args)]
        runpy.run_path(str(entry), run_name='__main__')
    finally:
        sys.argv = old

def matlab_string(path):
    return "'" + path.as_posix().replace("'", "''") + "'"

if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    run(GEN/'generate_cleaned_scores.py', ['--word-input', SRC/'word_counts_and_scores.csv',
        '--province-input', SRC/'word_counts_and_scores.csv', '--output', OUT])
    run(GEN/'generate_source_data.py', ['--input', OUT/'model_b_cleaned_data.csv', '--output', OUT])
    ref, actual = [loadmat(p/'SuppFig1.mat', squeeze_me=True) for p in (SRC, OUT)]
    for key in ('word_counts','explained','scores','r','p','fit','x','y'):
        np.testing.assert_allclose(actual[key], ref[key], rtol=1e-7, atol=1e-8, err_msg=key)
    print('Matched group-level source data for all three panels.')
    if '--statistics-only' not in sys.argv:
        matlab = os.environ.get('MATLAB_EXECUTABLE') or shutil.which('matlab')
        if not matlab:
            raise SystemExit('Set MATLAB_EXECUTABLE or install MATLAB on PATH for rendering.')
        entry = ROOT/'source_code'/'SupplementaryFigure1'
        cmd = f"addpath({matlab_string(entry)});reproduce_suppfig1({matlab_string(OUT/'SuppFig1.mat')},{matlab_string(OUT)});"
        subprocess.run([matlab,'-batch',cmd],cwd=ROOT,check=True)
        for ext in ('png','fig','svg'):
            if not (OUT/f'SuppFig1.{ext}').is_file():
                raise RuntimeError('Missing rendered output: '+ext)
        print('Rendered fig. S3 in',OUT)

