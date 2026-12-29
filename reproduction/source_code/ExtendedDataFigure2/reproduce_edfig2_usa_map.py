# -*- coding: utf-8 -*-
"""
USA counterpart of draw_nations_maps_echarts.py: subject-distribution pie
map + scanning-site star map for the USA Combined Cohort
(18 states, N=1457, 38 datasets; every state's subjects were all scanned
at ONE site, so pies and stars fully overlap).

Basemap: white states with gray borders, matching the China-map
figures (same style as the nations maps; official USA.js inlined
at render time so the HTML works offline).

Colors: RdBu gradient keyed by the RANK of site longitude (rank spacing
stretches the color range across the cohort's states).
Pie size = log(N subjects).
"""
import json
import os
import re
import sys
import urllib.request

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

# RdBu control points (deep blue -> deep red), same as the nations maps
# (pale near-white stops dropped so mid-range markers stay visible)
RDBU = ["#053061", "#2166ac", "#4393c3", "#92c5de",
        "#f4a582", "#d6604d", "#b2182b", "#67001f"]
STAR = ("path://M12 17.27L18.18 21l-1.64-7.03L22 9.24l-7.19-.61L12 2 "
        "9.19 8.63 2 9.24l5.46 4.73L5.82 21z")

# ------------------------------------------------------------------ data
st = pd.read_csv("usa_map_aggregate.csv")
st["sname"] = st.state.str.replace("_", " ", regex=False)   # display name
st = st.sort_values("lon", kind="mergesort").reset_index(drop=True)
st["pos"] = np.linspace(0.0, 1.0, len(st))                   # rank position
n_total, ds_total = int(st.n.sum()), int(st.n_ds.sum())
print(f"states = {len(st)}, subjects = {n_total}, datasets = {ds_total}")
print("west -> east:")
for _, r in st.iterrows():
    print(f"  {r.sname:<15} lon {r.lon:+8.2f}  pos {r.pos:.2f}  "
          f"N {int(r.n)} ({int(r.n_ds)} ds)")

ln_lo, ln_hi = np.log(st.n.min()), np.log(st.n.max())

# --------------------------------------------- inline the official usa.js
usa_js = os.path.join(BASE, "nations_geo", "_echarts_USA.js")
usa_body = open(usa_js, encoding="utf-8").read()


def new_geo(title, subtitle):
    g = Geo(init_opts=opts.InitOpts(width="1400px", height="800px",
                                    bg_color="#ffffff", page_title=title))
    g.add_schema(
        maptype="美国",          # same map as Draw_usa_tightness_brainstateonly
        # white states with gray borders, matching the China-map figures
        # (figure2_supp_center_geo_and_birth_geo.m: FaceColor [1 1 1],
        #  gray 0.6-0.7 border lines)
        itemstyle_opts=opts.ItemStyleOpts(color="#ffffff",
                                          border_color="#b3b3b3",
                                          border_width=1.0),
        emphasis_itemstyle_opts=opts.ItemStyleOpts(color="#e6e6e6"),
        emphasis_label_opts=opts.LabelOpts(is_show=False),
    )
    # register each site coordinate under its display name
    for _, r in st.iterrows():
        g.add_coordinate(r.sname, float(r.lon), float(r.lat))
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


def save_offline(g, fname):
    """inline the CDN usa.js (official map, unmodified) for offline use,
    plus the N-per-state dictionary used by symbolSize / tooltips"""
    natn = json.dumps({r.sname: int(r.n) for _, r in st.iterrows()},
                      ensure_ascii=False)
    fname=str(OUTPUT/fname)
    html = g.render_embed()
    inline = ("<script type=\"text/javascript\">window.NATN = " + natn
              + ";</script>\n<script type=\"text/javascript\">"
              + usa_body + "</script>")
    html2, n = re.subn(
        r"<script[^>]*src=\"[^\"]*maps/USA\.js\"[^>]*>\s*</script>",
        lambda _: inline, html, count=1)
    assert n == 1, "USA.js script tag not found"
    with open(fname, "w", encoding="utf-8") as f:
        f.write(html2)
    print(f"saved {fname} ({os.path.getsize(fname) // 1024} KB)")


# ------------------------------ Figure A: subjects pie (size = log N) ----
data_pair = [(r.sname, round(r.pos, 4)) for _, r in st.iterrows()]
size_js = JsCode(
    "function(v, p){var n=(window.NATN&&window.NATN[p.data.name])||10;"
    "var t=(Math.log(n)-%f)/(%f-%f);"
    "t=Math.max(0,Math.min(1,t));return 8+28*t;}" % (ln_lo, ln_hi, ln_lo))
gA = new_geo(
    f"Subjects' Distribution by Scanning State (N = {n_total}, "
    f"{len(st)} states)",
    "Pie size = N subjects; single-color pie = 100% scanned within own "
    "state; color = site longitude (rank-spaced)")
gA.add("Subjects", data_pair, type_="scatter", symbol="circle",
       symbol_size=size_js, label_opts=opts.LabelOpts(is_show=False))
save_offline(gA, "figure2_supp_usa_states_pie_echarts.html")

# ---------------------------- Figure B: scanning sites (star marks) ------
gB = new_geo(
    f"Scanning Sites ({len(st)} states, {ds_total} datasets)",
    "Each state's subjects were all scanned at one site "
    "(same locations as the pie map)")
gB.add("Sites", data_pair, type_="scatter", symbol=STAR,
       symbol_size=30, label_opts=opts.LabelOpts(is_show=False),
       # thin black star outline as in the China figures
       # (MarkerEdgeColor 'k', LineWidth 0.5)
       itemstyle_opts=opts.ItemStyleOpts(border_color="#000000",
                                         border_width=0.7))
save_offline(gB, "figure2_supp_usa_states_centers_stars_echarts.html")
