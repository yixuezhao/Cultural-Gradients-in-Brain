# -*- coding: utf-8 -*-
"""
Nations subject-distribution pie map + scanning-center star map,
drawn with pyecharts (echarts built-in-map style, like
Draw_world_hofstedeculture_brainnationsonly.py) at 1400x800 px.

The CDN world.js is replaced at render time by our audited China-recognized
GeoJSON (nations_geo/echarts_world_cn.json, recentered on 105E), so the HTML
is offline-capable and the borders follow the Chinese official standard
(Taiwan / South Tibet / Aksai Chin inside China) + nine-dash line overlay.

Colors: RdBu gradient keyed by the RANK of relative longitude (relative to
105E) - rank spacing stretches the color range WITHIN Europe and WITHIN the
Americas instead of lumping clustered capitals into one color.
Pie size = log(N subjects). Stars mark the same coordinates -> full overlap.
"""
import json
import os
import re
import sys

sys.stdout.reconfigure(encoding="utf-8")

import numpy as np
import pandas as pd
from pyecharts import options as opts
from pyecharts.charts import Geo
from pyecharts.commons.utils import JsCode

from pathlib import Path
package=Path(__file__).resolve().parents[2]
BASE=str(package/'source_data/ExtendedDataFigure2')
OUTPUT=package/'validation/reproduced/ExtendedDataFigure2'
OUTPUT.mkdir(parents=True,exist_ok=True)
os.chdir(BASE)

CENTRAL_LON = 105.0
CUT = CENTRAL_LON - 180.0
# RdBu control points (deep blue -> deep red), pale near-white stops
# dropped so mid-range markers stay visible on the white basemap
RDBU = ["#053061", "#2166ac", "#4393c3", "#92c5de",
        "#f4a582", "#d6604d", "#b2182b", "#67001f"]
EALIAS = {"SouthKorea": "South Korea"}    # CSV name -> echarts map name
STAR = ("path://M12 17.27L18.18 21l-1.64-7.03L22 9.24l-7.19-.61L12 2 "
        "9.19 8.63 2 9.24l5.46 4.73L5.82 21z")

# ------------------------------------------------------------------ data
df = pd.read_csv("nations_map_data.csv")
df["rel_lon"] = (df.cap_lon - CENTRAL_LON + 540.0) % 360.0 - 180.0
df = df.sort_values("rel_lon", kind="mergesort").reset_index(drop=True)
df["pos"] = np.linspace(0.0, 1.0, len(df))          # rank color position
df["lon_w"] = np.where(df.cap_lon < CUT, df.cap_lon + 360.0, df.cap_lon)
df["ename"] = df.nation.map(lambda n: EALIAS.get(n, n))

print("west -> east:")
for _, r in df.iterrows():
    print(f"  {r.ename:<16} rel {r.rel_lon:+7.1f}  pos {r.pos:.2f}  "
          f"N {r.n_subjects}")

ln_lo, ln_hi = np.log(df.n_subjects.min()), np.log(df.n_subjects.max())

geojson_str = open("nations_geo/echarts_world_cn.json", encoding="utf-8").read()
nine = json.load(open("nations_geo/nine_dash_segments.json", encoding="utf-8"))


def new_geo(title, subtitle):
    g = Geo(init_opts=opts.InitOpts(width="1400px", height="800px",
                                    bg_color="#ffffff",
                                    page_title=title))
    g.add_schema(
        maptype="world",
        # white land with gray borders, matching the China-map figures
        # (figure2_supp_center_geo_and_birth_geo.m: FaceColor [1 1 1],
        #  gray 0.6-0.7 border lines)
        itemstyle_opts=opts.ItemStyleOpts(color="#ffffff",
                                          border_color="#b3b3b3",
                                          border_width=1.0),
        emphasis_itemstyle_opts=opts.ItemStyleOpts(color="#e6e6e6"),
        emphasis_label_opts=opts.LabelOpts(is_show=False),
    )
    # pyecharts' Geo looks up point coordinates BY NAME (its own city
    # database), so register each capital under its echarts map name;
    # the scatter value must be a SCALAR or it gets nested inside value[]
    for _, r in df.iterrows():
        g.add_coordinate(r.ename, float(r.lon_w), float(r.cap_lat))
    g.set_global_opts(
        title_opts=opts.TitleOpts(
            title=title, subtitle=subtitle, pos_left="center", pos_top="6px",
            title_textstyle_opts=opts.TextStyleOpts(font_size=17,
                                                    font_weight="bold")),
        tooltip_opts=opts.TooltipOpts(
            formatter=JsCode(
                "function(p){if(p.seriesType!=='scatter')return '';"
                "var n=window.NATN[p.name];"
                "return p.name+'<br/>'+n+' subjects';}")),
        visualmap_opts=opts.VisualMapOpts(
            min_=0, max_=1, dimension=2, series_index=0,
            range_text=["East", "West"], range_color=RDBU,
            is_calculable=False,
            pos_left="90%", pos_top="middle",
            textstyle_opts=opts.TextStyleOpts(font_size=13)),
    )
    return g


def add_nine_dash(g):
    """append a raw echarts lines series (pyecharts' Geo lines feed only
    accepts NAME pairs, we want explicit coordinates)"""
    g.options.get("series", []).append({
        "name": "Nine-dash line",
        "type": "lines",
        "coordinateSystem": "geo",
        "zlevel": 2,
        "silent": True,
        "lineStyle": {"color": "#4d4d4d", "width": 1.4, "opacity": 1},
        "data": [{"coords": [[seg[k][0], seg[k][1]],
                              [seg[k + 1][0], seg[k + 1][1]]]}
                 for seg in nine for k in range(len(seg) - 1)],
    })


def save_offline(g, fname):
    """replace the CDN world.js tag with an inline registerMap of OUR map
    (plus the N-per-nation dictionary used by symbolSize / tooltips)"""
    natn = json.dumps({r.ename: int(r.n_subjects) for _, r in df.iterrows()},
                      ensure_ascii=False)
    fname=str(OUTPUT/fname)
    html = g.render_embed()
    inline = ("<script type=\"text/javascript\">window.NATN = " + natn
              + "; echarts.registerMap(\"world\", " + geojson_str
              + ");</script>")
    html2, n = re.subn(
        r"<script[^>]*src=\"[^\"]*maps/world\.js\"[^>]*>\s*</script>",
        lambda _: inline, html, count=1)
    assert n == 1, "world.js script tag not found"
    with open(fname, "w", encoding="utf-8") as f:
        f.write(html2)
    print(f"saved {fname} ({os.path.getsize(fname) // 1024} KB)")


# ------------------------------- Figure A: subjects pie (size = log N) ----
# value = rank color position (echarts gets [lng, lat, pos]); N lives in
# window.NATN and is read back by the symbolSize callback below
data_pair = [(r.ename, round(r.pos, 4)) for _, r in df.iterrows()]
size_js = JsCode(
    "function(v, p){var n=(window.NATN&&window.NATN[p.data.name])||10;"
    "var t=(Math.log(n)-%f)/(%f-%f);"
    "t=Math.max(0,Math.min(1,t));return 8+28*t;}" % (ln_lo, ln_hi, ln_lo))
gA = new_geo(
    "Subjects' Distribution by Nationality "
    f"(N = {int(df.n_subjects.sum())}, {len(df)} nations)",
    "Pie size = N subjects; single-color pie = 100% scanned within own "
    "country; color = relative longitude (rank-spaced)")
gA.add("Subjects", data_pair, type_="scatter", symbol="circle",
       symbol_size=size_js, label_opts=opts.LabelOpts(is_show=False))
add_nine_dash(gA)
save_offline(gA, "figure2_supp_nations_subjects_pie_echarts.html")

# ------------------------------ Figure B: scanning centers (star marks) ----
data_pair = [(r.ename, round(r.pos, 4)) for _, r in df.iterrows()]
gB = new_geo(
    f"Scanning Sites ({len(df)} nations, {int(df.n_sites.sum())} datasets)",
    "Each nation's subjects were all scanned within that nation "
    "(same locations as the pie map)")
gB.add("Centers", data_pair, type_="scatter", symbol=STAR,
       symbol_size=30, label_opts=opts.LabelOpts(is_show=False),
       # thin black star outline as in the China figures
       # (MarkerEdgeColor 'k', LineWidth 0.5)
       itemstyle_opts=opts.ItemStyleOpts(border_color="#000000",
                                         border_width=0.7))
add_nine_dash(gB)
save_offline(gB, "figure2_supp_nations_centers_stars_echarts.html")
