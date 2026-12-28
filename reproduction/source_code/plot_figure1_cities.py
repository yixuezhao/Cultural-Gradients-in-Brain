"""Replot the two Figure 1 city maps from packaged data.

python plot_figure1_cities.py --output-dir ../validation/reproduced
Uses stored log values and stored pyecharts coordinates without recalculation.
The reported n is preserved from the manuscript; source totals are printed.
"""
from pathlib import Path
import argparse
import pandas as pd
import json,re,shapefile
from pyecharts import options as opts
from pyecharts.charts import Geo
from pyecharts.globals import ChartType

def main():
    root=Path(__file__).resolve().parents[1]
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--data',type=Path,default=root/'source_data/Figure1/Figure1_SourceData_provisional.xlsx')
    ap.add_argument('--output-dir',type=Path,default=root/'validation/reproduced')
    args=ap.parse_args();args.output_dir.mkdir(parents=True,exist_ok=True)
    for panel,sheet,n,colors,lower in [
        ('a','Fig1a_Culture_cities',13211,['#F7EFEE','#A65244'],'0'),
        ('b','Fig1b_MRI_cities',5488,['#EFE7D5','#DECFA8','#C4A964','#B39038','#9E7100'],'1')]:
        df=pd.read_excel(args.data,sheet_name=sheet,header=3)
        c=Geo(init_opts=opts.InitOpts(width='1800px',height='900px',theme='white'))
        c.add_schema(maptype='china',itemstyle_opts=opts.ItemStyleOpts(color='white',border_color='#9ba4b4'))
        for r in df.itertuples():c.add_coordinate(r.City,r.Plot_Longitude,r.Plot_Latitude)
        c.add('',list(zip(df.City,df.Log_Subject_Count)),type_=ChartType.SCATTER,effect_opts=opts.EffectOpts(symbol_size=1))
        c.set_series_opts(label_opts=opts.LabelOpts(is_show=False))
        c.set_global_opts(title_opts=opts.TitleOpts(title="Participants' Distribution",subtitle=f'N = {n}',pos_left='center'),
            visualmap_opts=opts.VisualMapOpts(max_=6.11,min_=0,range_text=['450',lower],orient='vertical',pos_left='65%',pos_right='35%',pos_top='30%',pos_bottom='70%',is_piecewise=False,range_color=colors,is_calculable=False,textstyle_opts=opts.TextStyleOpts(font_size=14,color='black')))
        path=args.output_dir/f'Figure1{panel}_city_map.html'
        c.render(str(path))
        reader=shapefile.Reader(str(root/'source_data/Figure1/map_geometry/bou2_4p_utf8.shp'),encoding='utf-8')
        geo=reader.__geo_interface__
        for i,feature in enumerate(geo['features']):feature['properties']['name']=str(i)
        runtime=(root/'source_data/Figure5/geography/echarts.min.js').read_text(encoding='utf8')
        page=path.read_text(encoding='utf8')
        page,asset_count=re.subn(r'<script[^>]*src="[^"]*/echarts.min.js"[^>]*>\s*</script>',lambda _: '<script>'+runtime+'</script>',page);assert asset_count==1
        page,asset_count=re.subn(r'<script[^>]*src="[^"]*/china.js"[^>]*>\s*</script>',lambda _: '<script>echarts.registerMap("china",'+json.dumps(geo,ensure_ascii=False)+');</script>',page);assert asset_count==1
        path.write_text(page,encoding='utf8')
        (args.output_dir/f'Figure1{panel}_chart_options.json').write_text(c.dump_options(),encoding='utf8')
        print(f'Figure 1{panel}: {len(df)} city rows; source total={df.Subject_Count.sum()}; reported n={n}')

if __name__=='__main__':main()
