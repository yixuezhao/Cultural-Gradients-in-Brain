# Science figure code and source data

Extract `Science_Code.zip` and `Science_Source_Data.zip` into the same directory, preserving their folder structure. Both archives are available in the [figure release](https://github.com/z-collab-max/Cultural-Gradients-in-Brain/releases/tag/science-2026-12-28). Use `science_figures.csv` to look up each figure and its page in the baseline combined PDF (`baseline_page`). The plotting scripts use the original directory names internally. `panel_coverage.csv` lists figure panels, source files and applicable restrictions. `source_files.csv` gives the size and SHA-256 of each supplied input.

## Reproduce Figure 3

Install Python 3.10 or newer with NumPy, SciPy, h5py, lxml, matplotlib, PyMuPDF and Pillow 9.1 or newer. LibreOffice is required for PDF export. If soffice is outside PATH, pass its path with `--soffice`. Run the following command from the combined extraction directory.

```
python source_code/Figure3/reproduce_science_figure3.py --artwork-dir plate_inputs --source-data source_data --output-dir validation/Science/Fig_3
```

The script draws both B insets using 5,000 label permutations, regenerates J from 10,000 paired bootstrap draws per PC and reconstructs the 69 ROI estimates and their intervals in K. The remaining panels use the supplied layout. See source_data/Figure3/Fig3_inference.md for definitions, source field names and display conventions.

The reference plate is Science_Figures/Fig_3/Fig_3.png. To use the precomputed figure statistics, append --summary plate_inputs/Fig3J_statistics.json to the command. The B and K summary is read from plate_inputs/Fig3BK_statistics.json. The histogram digitization script checks an earlier version of the artwork.

## Reproduce fig. S3 from provincial word counts

Install Python 3.10+, NumPy, pandas and SciPy, and put MATLAB on PATH. Run the following command from the extracted directory. It recalculates province-level cultural scores from 20 keyword counts, tests their associations with tightness across 31 provinces, verifies the figure inputs against the reference results and renders all three panels. The SVG, PNG, editable MATLAB FIG and recalculated arrays are written to `validation/Science/Fig_S3`.

```
python reproduce_S3.py
```

Use `python reproduce_S3.py --statistics-only` for the numerical comparison. Set `MATLAB_EXECUTABLE` if needed.

## Other figure panels

In MATLAB, set the current folder to the extracted directory and run, for example, `render_science("S8")`. The MATLAB renderer uses Statistics and Machine Learning Toolbox; geographic panels may also use Mapping Toolbox. It writes component plots to `validation/reproduced` under the source directory identifier from the index. The manuscript includes manually assembled figures. Geographic HTML/SVG exports, PowerPoint schematics and specialist plotting scripts have separate entries in `source_code/README.md`. The packaged file list and the index identify the input associated with each panel. For fig. S5A the Python command is:

```
python source_code/ExtendedDataFigure2/reproduce_edfig2a_unified.py --svg-only
```

`source_data/PlottingInputs` contains packed group-level statistics and spatial arrays shared by several plots. Most brain maps use 308 cortical regions. Fig. S10 uses fsaverage5 with 10,242 vertices per hemisphere, left followed by right. The two fig. S6 travelling-participant thickness matrices, site-by-ROI deviations and participant-specific errors are restricted. The source archive includes the between-participant correlation for each of 25 shared centres (panel B). Panel D describes the fitted calibration functions. Fig. S15 is a workflow schematic. Fig. S1E supplies the demographic values displayed on the submitted plate. Their original cohort selection is under verification.

The independent example workflows in `example_code` use synthetic or simulated inputs. The same examples are available in the [tagged repository](https://github.com/z-collab-max/Cultural-Gradients-in-Brain/tree/science-2026-12-28). The figure-specific scripts and observed group summaries are supplied with these archives. The manuscript includes the numbered supplementary tables, and the questionnaire workbook accompanies it separately as Data S1.


## Scope of the release

The public inputs describe regions, groups, model estimates, resampling distributions or simulations. Geographic tables include counts of one in some cities and province-by-centre cells. Coordinates in the city workbook are the map locations used by the plotting script. The task illustration in Fig. 4A is in the article. For Fig. S6, the public command renders panel B only.

The archived city table for Fig. 1A sums to 13,222 across 290 rows, including two rows labelled Tianjin. The reported survey sample is 13,211. Treat the city file as a plotting input pending reconciliation. See `source_data/Figure3/Fig3_inference.md` for the distinction between the panel G label and the permutation result.

Geographic assets include the National Fundamental Geographic Information System boundary series and ECharts maps. The Apache ECharts 5.5.0 license and notice are in `third_party/`. The cortical surface rendering helper credits BrainEigenmodes in its source. Third-party materials retain their original terms.
