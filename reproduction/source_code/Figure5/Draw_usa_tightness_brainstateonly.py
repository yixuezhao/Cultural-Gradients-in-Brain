from pathlib import Path
import numpy as np
package=Path(__file__).resolve().parents[2]
data=package/'source_data/Figure5'
output=package/'validation/reproduced/Figure5'
output.mkdir(parents=True,exist_ok=True)
from map_assets import inline_assets
from pyecharts import options as opts
from pyecharts.charts import Map
import json
d=np.load(data/'Fig5_USA_TL_geography.npz')
data_pair=[[str(n),round(float(v),2)] for n,v in zip(d['abbreviations'],d['display_score'])]
name_translate=json.loads((data/'Fig5_USA_state_labels.json').read_text(encoding='utf-8'))
# Build Map
map_chart = (
    Map(init_opts=opts.InitOpts(width="1400px", height="800px"))
    .add(
        series_name="Cultural Tightness",
        data_pair=data_pair,
        maptype="美国",
        name_map=name_translate,
        label_opts=opts.LabelOpts(is_show=True, font_size=10, font_weight="bold"),
        is_map_symbol_show=False,
        itemstyle_opts={
            "normal": {
                "areaColor": "#E7E6E6", 
                "borderColor": "white",
                "borderWidth": 1.2
            },
            "emphasis": {
                "areaColor": "#ffcc80"
            }
        }
    )
    .set_global_opts(
        title_opts=opts.TitleOpts(
            title="Cultural Tightness in USA Cohort (18 States)",
            subtitle="States with brain data colored by cultural tightness score; non-brain states in gray"
        ),
        visualmap_opts=opts.VisualMapOpts(
            min_=20,
            max_=70,
            range_text=["High", "Low"],
            is_calculable=True,
            range_color=["#EDF1F9", "#8da4c9", "#4163a0"],
            pos_left="87%",
            pos_right="13%",
            pos_top="30%",
            pos_bottom="70%",
            textstyle_opts=opts.TextStyleOpts(font_size=14, color="black"),
        ),
    )
)


map_chart.render(str(output/'Fig5i_geography.html'))
inline_assets(output/'Fig5i_geography.html','usa')
