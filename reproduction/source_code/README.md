# Reproduce the publication figures

Keep `source_code` and `source_data` together under the same directory. The plotting scripts read the packaged source data; see `panel_coverage.csv` for restricted inputs and reported values.

## MATLAB figures

Use MATLAB with Statistics and Machine Learning Toolbox and Mapping Toolbox. From the package directory:

```matlab
addpath('source_code');
render_science("S8");
```

Use the package-level `render_science("S8")` entry point with the desired Science number. The internal identifiers cover Figures 1–5, Extended Data Figures 1–15 and Supplementary Figures 1–3. For fig. S6, use `render_science("S6")` to draw panel B from the supplied correlations. The full travelling-participant analysis requires restricted inputs. Fig. S15 is a schematic. Editable `.fig` files and previews are written under `validation/reproduced/<figure group>/`. Geographic exports may also appear directly under `validation/reproduced/`.

To run selected dedicated entries:

```matlab
reproduce_all({'Figure2','ExtendedDataFigure14'});
```

Shared statistical and surface entries are grouped under `native_statistics`:

```matlab
reproduce_all({'native_statistics'});
```

Figures use Arial 8 pt axes and 0.75 pt line widths. See `panel_coverage.csv` for source tables. Survey sources and item identifiers for the six VSM dimensions are listed in Table S17 at the end of the Supplementary Materials.

## Geographic SVG/PNG exports

Install the Python requirements from the package directory:

```sh
python -m pip install -r source_code/requirements.txt
python source_code/plot_figure1_cities.py
python source_code/export_city_map_previews.py
python source_code/Figure5/Draw_usa_tightness_brainstateonly.py
python source_code/Figure5/Draw_world_hofstedeculture_brainnationsonly.py
python source_code/Figure5/export_map_previews.py
python source_code/ExtendedDataFigure2/reproduce_edfig2a_unified.py
```

The Figure 1 and Figure 5 preview exporters use Playwright with Microsoft Edge, Google Chrome or bundled Chromium. HTML maps and SVG/PNG previews are saved under `validation/reproduced`. The ED2 unified geography script accepts `--svg-only` to export SVG without a browser.

Most permutation and spin annotations use the proportion of finite null draws satisfying `abs(null) >= abs(observed)`, without a +1 correction. For Figure 3B and the province-permutation tests in Figure 3E–G, the two-sided p value is twice the smaller empirical tail proportion, including ties, capped at 1. Figure 4's PC2 task-order target retains its upper-tail definition; replacement retains its lower-tail definition; bootstrap retains its own definition. In ED13 heatmaps, culture-involving pairs use the maximum of the spin and permutation p values, while reference-gradient pairs use spin alone. Stars denote p < .05 (*), p < .01 (**), and p < .001 (***).

To render the two ED13 heatmaps directly:

```matlab
addpath('source_code/ExtendedDataFigure13');
reproduce_edfig13_heatmaps;
```
