from pathlib import Path
import numpy as np
package=Path(__file__).resolve().parents[2]
data=package/'source_data/Figure5'
output=package/'validation/reproduced/Figure5'
output.mkdir(parents=True,exist_ok=True)
from map_assets import inline_assets
from pyecharts import options as opts
from pyecharts.charts import Map
d1=np.load(data/'Fig5_PC1_geography.npz')
d2=np.load(data/'Fig5_PC2_geography.npz')

valuei = d1['display_score']
country = [{'SouthKorea':'South Korea','UnitedStates':'United States of America','USA':'United States of America','UnitedKingdom':'United Kingdom'}.get(n,n) for n in d1['names']]

z_value = (list(valuei))
z_value = [float('{:.2f}'.format(i)) for i in z_value]
data_pair = [list(z) for z in zip(country, z_value)]
(
    Map(init_opts=opts.InitOpts(width="1400px", height="800px"))
    .add(
        series_name="Culture PC1",
        data_pair=data_pair,
        maptype="world",
        is_map_symbol_show=False,
        label_opts=opts.LabelOpts(is_show=False),
    )
    .set_global_opts(
        title_opts=opts.TitleOpts(title="Culture PC1"),
        visualmap_opts=opts.VisualMapOpts(
            min_=-4,
            max_=4,
            range_text=["high", "low"],
            is_calculable=False,
            range_color=["#FFFFFF", "#9bbb59", "#52642E"],
            pos_left='87%',
            pos_right='13%',
            pos_top='30%',
            pos_bottom='70%',
            textstyle_opts=opts.TextStyleOpts(font_size=14, color="black"),
        ),
    )
    .render(str(output/'Fig5a_geography.html'))

)

valuei = d2['display_score']
country = [{'SouthKorea':'South Korea','UnitedStates':'United States of America','USA':'United States of America','UnitedKingdom':'United Kingdom'}.get(n,n) for n in d1['names']]

z_value = (list(valuei))
z_value = [float('{:.2f}'.format(i)) for i in z_value]
data_pair = [list(z) for z in zip(country, z_value)]
(
    Map(init_opts=opts.InitOpts(width="1400px", height="800px"))
    .add(
        series_name="Culture PC2",
        data_pair=data_pair,
        maptype="world",
        is_map_symbol_show=False,
        label_opts=opts.LabelOpts(is_show=False),
    )
    .set_global_opts(
        title_opts=opts.TitleOpts(title="Culture PC2"),
        visualmap_opts=opts.VisualMapOpts(
            min_=-4,
            max_=4,
            range_text=["high", "low"],
            is_calculable=False,
            range_color=["#FFFFFF", "#9bbb59", "#52642E"],
            pos_left='87%',
            pos_right='13%',
            pos_top='30%',
            pos_bottom='70%',
            textstyle_opts=opts.TextStyleOpts(font_size=14, color="black"),
        ),
    )
    .render(str(output/'Fig5e_geography.html'))

)
for name in ['Fig5a_geography.html','Fig5e_geography.html']:inline_assets(output/name,'world')
