# Science figure numbers

The manuscript has five main figures and nineteen supplementary figures. Use the first column to find the corresponding analysis in the [figure-to-code map](analyses/FIGURE_COVERAGE.md). The scripts retain the original identifiers for file paths and command arguments.

The generic demo generates 23 groups of synthetic inputs. Fig. S15 is a schematic. For fig. S6 the demo uses synthetic observations. Participant-specific calibration data are restricted. These examples illustrate calculations and component plots. The separate source-data package describes how to render study results.

| Science | Original figure | Workflow key |
|---|---|---|
| Fig. 1 | Fig. 1 |  `Figure1` |
| Fig. 2 | Fig. 2 |  `Figure2` |
| Fig. 3 | Fig. 3 |  `Figure3` |
| Fig. 4 | Fig. 4 |  `Figure4` |
| Fig. 5 | Fig. 5 |  `Figure5` |
| fig. S1 | Extended Data Fig. 1 |  `ExtendedDataFigure1` |
| fig. S2 | Extended Data Fig. 15 |  `ExtendedDataFigure15` |
| fig. S3 | Supplementary Fig. 1 |  `SupplementaryFigure1` |
| fig. S4 | Extended Data Fig. 9 |  `ExtendedDataFigure9` |
| fig. S5 | Extended Data Fig. 2 |  `ExtendedDataFigure2` |
| fig. S6 | Supplementary Fig. 2 |  `SupplementaryFigure2` |
| fig. S7 | Supplementary Fig. 3 |  `SupplementaryFigure3` |
| fig. S8 | Extended Data Fig. 3 |  `ExtendedDataFigure3` |
| fig. S9 | Extended Data Fig. 7 |  `ExtendedDataFigure7` |
| fig. S10 | Extended Data Fig. 4 |  `ExtendedDataFigure4` |
| fig. S11 | Extended Data Fig. 6 |  `ExtendedDataFigure6` |
| fig. S12 | Extended Data Fig. 5 |  `ExtendedDataFigure5` |
| fig. S13 | Extended Data Fig. 8 |  `ExtendedDataFigure8` |
| fig. S14 | Extended Data Fig. 11 |  `ExtendedDataFigure11` |
| fig. S15 | Supplementary Fig. 5 | Schematic |
| fig. S16 | Extended Data Fig. 12 |  `ExtendedDataFigure12` |
| fig. S17 | Extended Data Fig. 14 |  `ExtendedDataFigure14` |
| fig. S18 | Extended Data Fig. 13 |  `ExtendedDataFigure13` |
| fig. S19 | Extended Data Fig. 10 |  `ExtendedDataFigure10` |

For Fig. 3J, `relocation_bootstrap` in `workflows/special_statistics.py` uses paired draws for the positive and negative ROI sets. Each draw yields Δd = d(positive) − d(negative). The two-sided empirical test doubles the smaller inclusive tail probability and caps the result at 1.
