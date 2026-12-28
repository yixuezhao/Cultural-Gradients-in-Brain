#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Create one publication-style 2 x 3 map figure for all three cohorts.

Columns: China | multinational | United States
Rows:    scanning centers | participant origins

The China participant map is a mixed-center pie map.  The multinational
and USA participant maps are one-to-one with the scanning-center map.

The primary output is vector SVG.  If Chrome/Edge is installed, matching
PNG and PDF files are also exported automatically in headless mode.

Required Python packages: numpy, h5py
All geographic data are local.  In particular, the China panels use the
National Fundamental Geographic Information System ``bou`` series that
was already used by figure2_supp_center_geo_and_birth_geo.m.  The world
panels use the locally audited China-recognized world GeoJSON and its
nine-dash-line sidecar.  No online basemap or silent fallback is used.
"""

from __future__ import annotations

import argparse
import base64
import csv
import html
import json
import math
import os
import re
import struct
import subprocess
import sys
from collections import Counter, defaultdict
from pathlib import Path

try:
    import h5py
    import numpy as np
except ImportError as exc:  # pragma: no cover - clear message for new envs
    raise SystemExit("This script requires numpy and h5py: pip install numpy h5py") from exc


# ---------------------------------------------------------------------------
# Paths and visual constants

HERE = Path(__file__).resolve().parent
PACKAGE = HERE.parents[1]
DATA = PACKAGE / 'source_data/ExtendedDataFigure2/unified_geography'
DEFAULT_BRAIN_MAT = DEFAULT_NATIONS_CSV = DEFAULT_USA_CSV = DATA / 'map_aggregates.json'
DEFAULT_WORLD_GEOJSON = DATA / 'world.json'
DEFAULT_NINE_DASH = DATA / 'nine_dash.json'
DEFAULT_USA_JS = DATA / 'USA.js'
DEFAULT_CHINA_PROV_POLY = DATA / 'china_prov_poly.shp'
DEFAULT_CHINA_PROV_LINE = DATA / 'china_prov_line.shp'
DEFAULT_CHINA_NAT_LINE = DATA / 'china_nat_line.shp'
DEFAULT_SIM_OVERLAP_80 = DEFAULT_SIM_OVERLAP_100 = DATA / 'map_aggregates.json'

WIDTH, HEIGHT = 2400, 1210
BG = "#FFFFFF"
LAND = "#F7F7F3"
COAST = "#7E858B"
ADMIN = "#B8BDC1"
TEXT = "#262B2F"
MUTED = "#687078"
LEADER = "#9AA1A7"

# Same muted diverging palette in all six panels.  It deliberately omits
# the near-black endpoints of RdBu.
PALETTE = [
    "#5E9CC8",
    "#7FAFD0",
    "#A8C7D8",
    "#D5DEE0",
    "#E8C5B9",
    "#DD947F",
    "#C76E5E",
]


def require_files(paths: list[Path]) -> None:
    missing = [str(p) for p in paths if not p.exists()]
    if missing:
        raise FileNotFoundError("Missing required local input(s):\n  " + "\n  ".join(missing))


# ---------------------------------------------------------------------------
# Small, dependency-free readers for ESRI shapefiles and DBF attributes

def read_poly_shapefile(path: Path) -> list[dict]:
    """Read Polygon/Polyline records needed by this figure.

    Returns one item per SHP record so it stays aligned with the DBF table.
    Coordinates are numpy arrays with shape (n, 2), one per part/ring.
    """
    records: list[dict] = []
    with path.open("rb") as f:
        header = f.read(100)
        if len(header) != 100 or struct.unpack(">i", header[:4])[0] != 9994:
            raise ValueError(f"Not a valid ESRI shapefile: {path}")
        while True:
            rh = f.read(8)
            if not rh:
                break
            if len(rh) != 8:
                raise ValueError(f"Truncated shapefile record header: {path}")
            _, words = struct.unpack(">2i", rh)
            content = f.read(words * 2)
            if len(content) != words * 2:
                raise ValueError(f"Truncated shapefile record: {path}")
            shape_type = struct.unpack_from("<i", content, 0)[0]
            if shape_type == 0:
                records.append({"bbox": None, "parts": []})
                continue
            if shape_type not in (3, 5):
                raise ValueError(f"Unsupported shape type {shape_type} in {path}")
            bbox = struct.unpack_from("<4d", content, 4)
            n_parts, n_points = struct.unpack_from("<2i", content, 36)
            part_starts = list(struct.unpack_from(f"<{n_parts}i", content, 44))
            point_offset = 44 + 4 * n_parts
            pts = np.frombuffer(
                content, dtype="<f8", count=2 * n_points, offset=point_offset
            ).reshape(-1, 2).copy()
            bounds = part_starts + [n_points]
            parts = [pts[bounds[i] : bounds[i + 1]] for i in range(n_parts)]
            records.append({"bbox": bbox, "parts": parts})
    return records


def read_dbf(path: Path, encoding: str = "gbk") -> list[dict[str, str]]:
    with path.open("rb") as f:
        h = f.read(32)
        n_records = struct.unpack_from("<I", h, 4)[0]
        header_len = struct.unpack_from("<H", h, 8)[0]
        record_len = struct.unpack_from("<H", h, 10)[0]
        fields: list[tuple[str, int]] = []
        while f.tell() < header_len - 1:
            d = f.read(32)
            if not d or d[0] == 0x0D:
                break
            name = d[:11].split(b"\0", 1)[0].decode("ascii", "ignore")
            fields.append((name, d[16]))
        f.seek(header_len)
        out: list[dict[str, str]] = []
        for _ in range(n_records):
            raw = f.read(record_len)
            if len(raw) != record_len:
                break
            if raw[:1] == b"*":
                out.append({})
                continue
            row: dict[str, str] = {}
            pos = 1
            for name, width in fields:
                value = raw[pos : pos + width]
                pos += width
                row[name] = value.rstrip(b" \0").decode(encoding, "replace")
            out.append(row)
    return out


def points_in_ring(x: np.ndarray, y: np.ndarray, ring: np.ndarray) -> np.ndarray:
    """Vectorized even-odd point-in-ring test."""
    if len(ring) < 3:
        return np.zeros(len(x), dtype=bool)
    inside = np.zeros(len(x), dtype=bool)
    x0, y0 = ring[-1]
    for x1, y1 in ring:
        crossing = (y1 > y) != (y0 > y)
        denom = y0 - y1
        if denom != 0:
            x_at_y = (x0 - x1) * (y - y1) / denom + x1
            inside ^= crossing & (x < x_at_y)
        x0, y0 = x1, y1
    return inside


def assign_province_codes(
    lon: np.ndarray, lat: np.ndarray, polygons: list[dict], dbf_rows: list[dict]
) -> np.ndarray:
    """Spatially assign Chinese birth coordinates to official province polygons."""
    if len(polygons) != len(dbf_rows):
        raise ValueError("Province SHP and DBF record counts do not match")
    codes = np.full(len(lon), "", dtype="U12")
    for shape, attrs in zip(polygons, dbf_rows):
        if not shape["parts"]:
            continue
        code = attrs.get("ADCODE99") or attrs.get("ADCODE93") or ""
        if not code:
            continue
        xmin, ymin, xmax, ymax = shape["bbox"]
        idx = np.flatnonzero(
            (codes == "")
            & (lon >= xmin)
            & (lon <= xmax)
            & (lat >= ymin)
            & (lat <= ymax)
        )
        if not len(idx):
            continue
        hit = np.zeros(len(idx), dtype=bool)
        for ring in shape["parts"]:
            hit ^= points_in_ring(lon[idx], lat[idx], ring)
        codes[idx[hit]] = code

    # A few geocoded coordinates can lie exactly on a polygon edge or in a
    # sub-pixel seam between island/boundary records.  Preserve those subjects
    # by assigning them to the nearest official province polygon.  The nearest
    # candidates are screened by bbox first, then by boundary vertices.
    valid_shapes = []
    for shape, attrs in zip(polygons, dbf_rows):
        code = attrs.get("ADCODE99") or attrs.get("ADCODE93") or ""
        if code and shape["parts"]:
            valid_shapes.append((shape, code))
    fallback_distances = []
    far_outliers = []
    for idx in np.flatnonzero(codes == ""):
        x, y = float(lon[idx]), float(lat[idx])
        bbox_d2 = []
        for shape, _ in valid_shapes:
            xmin, ymin, xmax, ymax = shape["bbox"]
            dx = max(xmin - x, 0.0, x - xmax)
            dy = max(ymin - y, 0.0, y - ymax)
            bbox_d2.append(dx * dx + dy * dy)
        take = min(16, len(valid_shapes))
        candidates = np.argpartition(np.asarray(bbox_d2), take - 1)[:take]
        best_code, best_d2 = "", float("inf")
        lon_scale = max(math.cos(math.radians(y)), .35)
        for j in candidates:
            shape, code = valid_shapes[int(j)]
            for ring in shape["parts"]:
                d2 = ((ring[:, 0] - x) * lon_scale) ** 2 + (ring[:, 1] - y) ** 2
                local = float(d2.min())
                if local < best_d2:
                    best_code, best_d2 = code, local
        best_distance = math.sqrt(best_d2)
        if best_distance <= 2.0:
            codes[idx] = best_code
            fallback_distances.append(best_distance)
        else:
            far_outliers.append((idx, best_distance))
    if fallback_distances:
        print(
            f"China: nearest-boundary assignment used for {len(fallback_distances)} "
            f"coordinates (max angular distance {max(fallback_distances):.3f} deg)"
        )
    if far_outliers:
        print(
            f"China: {len(far_outliers)} far coordinate outlier(s) left for "
            "center-modal assignment"
        )
    return codes


# ---------------------------------------------------------------------------
# Input data

def load_china_data(mat_path, province_poly_path):
    d=json.loads(mat_path.read_text(encoding='utf-8'))['china']
    for k in ['center_lat','center_lon','prov_codes','prov_lat','prov_lon','counts','totals']:
        d[k]=np.asarray(d[k])
    d['province_shapes']=read_poly_shapefile(province_poly_path)
    return d

def load_nations(path):
    return json.loads(path.read_text(encoding='utf-8'))['nations']

def load_usa(path):
    return json.loads(path.read_text(encoding='utf-8'))['usa']



def decode_echarts_geometry(g: dict) -> list[list[np.ndarray]]:
    def zig(v: int) -> int:
        return (v >> 1) ^ (-(v & 1))

    def decode_ring(s: str, offset: list[int]) -> np.ndarray:
        px, py = offset
        pts = []
        for i in range(0, len(s), 2):
            px += zig(ord(s[i]) - 64)
            py += zig(ord(s[i + 1]) - 64)
            pts.append((px / 1024.0, py / 1024.0))
        return np.asarray(pts, dtype=float)

    if "encodeOffsets" not in g:
        if g["type"] == "Polygon":
            return [[np.asarray(r, float) for r in g["coordinates"]]]
        return [[np.asarray(r, float) for r in p] for p in g["coordinates"]]
    if g["type"] == "Polygon":
        return [[decode_ring(s, g["encodeOffsets"][i])
                 for i, s in enumerate(g["coordinates"])]]
    return [
        [decode_ring(s, g["encodeOffsets"][pi][i]) for i, s in enumerate(poly)]
        for pi, poly in enumerate(g["coordinates"])
    ]


def load_usa_geojson(js_path: Path) -> dict:
    text = js_path.read_text(encoding="utf-8")
    call = re.search(r"echarts\.registerMap\([^,]+,\s*", text)
    if call is None:
        raise ValueError(f"Could not find registerMap data in {js_path}")
    start = text.index("{", call.end())
    # ECharts' compact map strings contain literal C0 control characters.
    # JavaScript accepts them here, whereas strict JSON does not.
    data, _ = json.JSONDecoder(strict=False).raw_decode(text, start)
    for feature in data["features"]:
        decoded = decode_echarts_geometry(feature["geometry"])
        feature["geometry"] = {
            "type": "MultiPolygon",
            "coordinates": [[ring.tolist() for ring in poly] for poly in decoded],
        }
    return data


# ---------------------------------------------------------------------------
# Projection, layout, and color helpers

def hex_rgb(value: str) -> tuple[int, int, int]:
    value = value.lstrip("#")
    return tuple(int(value[i : i + 2], 16) for i in (0, 2, 4))


def rgb_hex(rgb: tuple[float, float, float]) -> str:
    return "#" + "".join(f"{max(0, min(255, round(v))):02X}" for v in rgb)


def palette_at(t: float) -> str:
    t = max(0.0, min(1.0, float(t)))
    z = t * (len(PALETTE) - 1)
    i = min(int(z), len(PALETTE) - 2)
    a = z - i
    c0, c1 = hex_rgb(PALETTE[i]), hex_rgb(PALETTE[i + 1])
    return rgb_hex(tuple((1 - a) * x + a * y for x, y in zip(c0, c1)))


def rank_colors(values: np.ndarray) -> list[str]:
    order = np.argsort(values, kind="stable")
    pos = np.empty(len(values), dtype=float)
    pos[order] = np.linspace(0.0, 1.0, len(values)) if len(values) > 1 else 0.5
    return [palette_at(v) for v in pos]


def subject_radius(n: int, max_n: int) -> float:
    lo = math.log1p(10)
    hi = math.log1p(max_n)
    t = (math.log1p(max(10, n)) - lo) / max(hi - lo, 1e-12)
    return 7.0 + 12.0 * max(0.0, min(1.0, t))


def albers(lon, lat, lon0, lat0, phi1, phi2):
    lon = np.asarray(lon, float)
    lat = np.asarray(lat, float)
    lam = np.deg2rad(lon)
    phi = np.deg2rad(lat)
    lam0, phi0 = math.radians(lon0), math.radians(lat0)
    p1, p2 = math.radians(phi1), math.radians(phi2)
    n = 0.5 * (math.sin(p1) + math.sin(p2))
    c = math.cos(p1) ** 2 + 2 * n * math.sin(p1)
    rho = np.sqrt(np.maximum(0.0, c - 2 * n * np.sin(phi))) / n
    rho0 = math.sqrt(c - 2 * n * math.sin(phi0)) / n
    theta = n * (lam - lam0)
    return rho * np.sin(theta), rho0 - rho * np.cos(theta)


ROBIN_X = np.asarray([
    1.0000, .9986, .9954, .9900, .9822, .9730, .9600, .9427, .9216,
    .8962, .8679, .8350, .7986, .7597, .7186, .6732, .6213, .5722, .5322,
])
ROBIN_Y = np.asarray([
    .0000, .0620, .1240, .1860, .2480, .3100, .3720, .4340, .4958,
    .5571, .6176, .6769, .7346, .7903, .8435, .8936, .9394, .9761, 1.0000,
])


def robinson(lon, lat):
    lon = np.asarray(lon, float)
    lat = np.asarray(lat, float)
    a = np.clip(np.abs(lat), 0, 90) / 5.0
    i = np.minimum(np.floor(a).astype(int), 17)
    f = a - i
    xx = ROBIN_X[i] * (1 - f) + ROBIN_X[i + 1] * f
    yy = ROBIN_Y[i] * (1 - f) + ROBIN_Y[i + 1] * f
    return 0.8487 * np.deg2rad(lon) * xx, 1.3523 * np.sign(lat) * yy


def europe_proj(lon, lat):
    return np.asarray(lon, float) * math.cos(math.radians(49)), np.asarray(lat, float)


class Viewport:
    def __init__(self, rect, bounds, pad=8):
        self.rect = rect
        x, y, w, h = rect
        xmin, xmax, ymin, ymax = bounds
        sx = (w - 2 * pad) / (xmax - xmin)
        sy = (h - 2 * pad) / (ymax - ymin)
        self.scale = min(sx, sy)
        used_w = (xmax - xmin) * self.scale
        used_h = (ymax - ymin) * self.scale
        self.x0 = x + (w - used_w) / 2 - xmin * self.scale
        self.y0 = y + (h - used_h) / 2 + ymax * self.scale

    def map(self, x, y):
        return self.x0 + np.asarray(x) * self.scale, self.y0 - np.asarray(y) * self.scale


def projected_bounds(project, lon_lim, lat_lim):
    lon = np.concatenate([
        np.linspace(lon_lim[0], lon_lim[1], 361),
        np.full(181, lon_lim[0]), np.full(181, lon_lim[1]),
    ])
    lat = np.concatenate([
        np.full(361, lat_lim[0]),
        np.linspace(lat_lim[0], lat_lim[1], 181),
        np.linspace(lat_lim[0], lat_lim[1], 181),
    ])
    x, y = project(lon, lat)
    return float(x.min()), float(x.max()), float(y.min()), float(y.max())


def spread_duplicate_points(lon, lat, radius_deg=0.65):
    lon, lat = np.asarray(lon, float).copy(), np.asarray(lat, float).copy()
    groups: dict[tuple[float, float], list[int]] = defaultdict(list)
    for i, (x, y) in enumerate(zip(lon, lat)):
        groups[(round(x, 3), round(y, 3))].append(i)
    true_lon, true_lat = lon.copy(), lat.copy()
    for idx in groups.values():
        if len(idx) <= 1:
            continue
        for k, i in enumerate(idx):
            angle = -math.pi / 2 + 2 * math.pi * k / len(idx)
            lon[i] += radius_deg * math.cos(angle) / max(math.cos(math.radians(lat[i])), .45)
            lat[i] += radius_deg * math.sin(angle)
    return lon, lat, true_lon, true_lat


def repel_pixels(anchor_x, anchor_y, radii, rect, iterations=180):
    pos = np.column_stack([anchor_x, anchor_y]).astype(float)
    anchors = pos.copy()
    radii = np.asarray(radii, float)
    for _ in range(iterations):
        pos += (anchors - pos) * 0.025
        for i in range(len(pos)):
            for j in range(i + 1, len(pos)):
                d = pos[j] - pos[i]
                dist = float(np.hypot(d[0], d[1]))
                need = radii[i] + radii[j] + 3.0
                if dist < need:
                    if dist < 1e-6:
                        angle = (i * 2.399963 + j) % (2 * math.pi)
                        unit = np.asarray([math.cos(angle), math.sin(angle)])
                    else:
                        unit = d / dist
                    push = 0.51 * (need - max(dist, 1e-6))
                    pos[i] -= unit * push
                    pos[j] += unit * push
        x, y, w, h = rect
        pos[:, 0] = np.clip(pos[:, 0], x + radii + 3, x + w - radii - 3)
        pos[:, 1] = np.clip(pos[:, 1], y + radii + 3, y + h - radii - 3)
    return pos[:, 0], pos[:, 1]


# ---------------------------------------------------------------------------
# SVG builder

class Svg:
    def __init__(self, width: int, height: int):
        self.width, self.height = width, height
        self.defs: list[str] = []
        self.body: list[str] = []
        self._clip_count = 0

    @staticmethod
    def esc(s) -> str:
        return html.escape(str(s), quote=True)

    def add(self, s: str) -> None:
        self.body.append(s)

    def clip_group(self, rect, content: list[str]) -> None:
        self._clip_count += 1
        cid = f"clip{self._clip_count}"
        x, y, w, h = rect
        self.defs.append(f'<clipPath id="{cid}"><rect x="{x:.2f}" y="{y:.2f}" width="{w:.2f}" height="{h:.2f}"/></clipPath>')
        self.body.append(f'<g clip-path="url(#{cid})">{"".join(content)}</g>')

    def text(self, x, y, value, size=18, weight="normal", anchor="middle",
             fill=TEXT, rotate=None, italic=False):
        transform = f' transform="rotate({rotate:.1f} {x:.2f} {y:.2f})"' if rotate is not None else ""
        style = "italic" if italic else "normal"
        self.add(
            f'<text x="{x:.2f}" y="{y:.2f}" text-anchor="{anchor}" '
            f'font-family="Arial, Helvetica, sans-serif" font-size="{size}" '
            f'font-weight="{weight}" font-style="{style}" fill="{fill}"{transform}>'
            f'{self.esc(value)}</text>'
        )

    def rect(self, x, y, w, h, fill="none", stroke="none", sw=1, rx=0):
        self.add(f'<rect x="{x:.2f}" y="{y:.2f}" width="{w:.2f}" height="{h:.2f}" rx="{rx:.2f}" fill="{fill}" stroke="{stroke}" stroke-width="{sw:.2f}"/>')

    def line(self, x1, y1, x2, y2, stroke=LEADER, sw=1, opacity=1):
        self.add(f'<line x1="{x1:.2f}" y1="{y1:.2f}" x2="{x2:.2f}" y2="{y2:.2f}" stroke="{stroke}" stroke-width="{sw:.2f}" opacity="{opacity:.3f}"/>')

    def circle(self, x, y, r, fill, stroke="#FFFFFF", sw=1.5, opacity=1):
        self.add(f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{r:.2f}" fill="{fill}" stroke="{stroke}" stroke-width="{sw:.2f}" opacity="{opacity:.3f}"/>')

    def star(self, x, y, r, fill, stroke="#41484E", sw=1.0, opacity=1):
        pts = []
        for k in range(10):
            a = -math.pi / 2 + k * math.pi / 5
            rr = r if k % 2 == 0 else r * 0.43
            pts.append(f"{x + rr * math.cos(a):.2f},{y + rr * math.sin(a):.2f}")
        self.add(f'<polygon points="{" ".join(pts)}" fill="{fill}" stroke="{stroke}" stroke-width="{sw:.2f}" opacity="{opacity:.3f}" stroke-linejoin="round"/>')

    def pie(self, x, y, r, ratios, colors):
        start = -math.pi / 2
        for ratio, color in zip(ratios, colors):
            if ratio <= 0:
                continue
            if ratio >= .999999:
                self.circle(x, y, r, color, stroke="none", sw=0)
                start += 2 * math.pi * ratio
                continue
            end = start + 2 * math.pi * ratio
            x1, y1 = x + r * math.cos(start), y + r * math.sin(start)
            x2, y2 = x + r * math.cos(end), y + r * math.sin(end)
            large = 1 if ratio > .5 else 0
            self.add(
                f'<path d="M {x:.2f},{y:.2f} L {x1:.2f},{y1:.2f} '
                f'A {r:.2f},{r:.2f} 0 {large} 1 {x2:.2f},{y2:.2f} Z" '
                f'fill="{color}" stroke="none"/>'
            )
            start = end
        self.circle(x, y, r, "none", stroke="#FFFFFF", sw=1.6)
        self.circle(x, y, r + .35, "none", stroke="#555D63", sw=.55)

    def path(self, parts, fill="none", stroke=ADMIN, sw=1, opacity=1,
             evenodd=False) -> str:
        chunks = []
        for points, close in parts:
            if len(points) < 2:
                continue
            chunks.append(f"M {points[0][0]:.2f},{points[0][1]:.2f}")
            chunks.extend(f"L {p[0]:.2f},{p[1]:.2f}" for p in points[1:])
            if close:
                chunks.append("Z")
        rule = ' fill-rule="evenodd"' if evenodd else ""
        return f'<path d="{" ".join(chunks)}" fill="{fill}" stroke="{stroke}" stroke-width="{sw:.2f}" opacity="{opacity:.3f}" stroke-linejoin="round" stroke-linecap="round"{rule}/>'

    def finish(self) -> str:
        return (
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.width}" height="{self.height}" '
            f'viewBox="0 0 {self.width} {self.height}">'
            f'<rect width="100%" height="100%" fill="{BG}"/>'
            f'<defs>{"".join(self.defs)}</defs>{"".join(self.body)}</svg>'
        )


def geojson_paths(geojson, viewport, project, fill=LAND, stroke=ADMIN,
                  sw=.75, region_filter=None):
    output = []
    for feature in geojson["features"]:
        geom = feature["geometry"]
        polys = geom["coordinates"] if geom["type"] == "MultiPolygon" else [geom["coordinates"]]
        all_parts = []
        for poly in polys:
            for ring in poly:
                pts = np.asarray(ring, float)
                if len(pts) < 3:
                    continue
                if region_filter is not None and not region_filter(pts):
                    continue
                x, y = project(pts[:, 0], pts[:, 1])
                px, py = viewport.map(x, y)
                all_parts.append((np.column_stack([px, py]), True))
        if all_parts:
            output.append((all_parts, fill, stroke, sw))
    return output


def shapefile_paths(records, viewport, project, close=False, fill="none",
                    stroke=ADMIN, sw=.75, bbox_filter=None):
    output = []
    for rec in records:
        if not rec["parts"]:
            continue
        if bbox_filter is not None and not bbox_filter(rec["bbox"]):
            continue
        parts = []
        for pts in rec["parts"]:
            x, y = project(pts[:, 0], pts[:, 1])
            px, py = viewport.map(x, y)
            parts.append((np.column_stack([px, py]), close))
        output.append((parts, fill, stroke, sw))
    return output


def draw_path_collection(svg: Svg, rect, collection, opacity=1):
    content = []
    for parts, fill, stroke, sw in collection:
        content.append(svg.path(parts, fill, stroke, sw, opacity, evenodd=True))
    svg.clip_group(rect, content)


def add_gradient_key(svg: Svg, rect, left_label: str, right_label: str):
    x, y, w, _ = rect
    bar_w, bar_h = min(250, w * .50), 11
    bx, by = x + (w - bar_w) / 2, y + rect[3] + 6
    n = 60
    for i in range(n):
        svg.rect(bx + i * bar_w / n, by, bar_w / n + .25, bar_h,
                 fill=palette_at(i / (n - 1)))
    svg.rect(bx, by, bar_w, bar_h, fill="none", stroke="#8C9398", sw=.6)
    svg.text(bx - 8, by + 10, left_label, size=13, anchor="end", fill=MUTED)
    svg.text(bx + bar_w + 8, by + 10, right_label, size=13, anchor="start", fill=MUTED)


def panel_frame(svg: Svg, rect, letter, subtitle):
    x, y, w, h = rect
    svg.text(x + 8, y + 23, letter, size=21, weight="bold", anchor="start")
    svg.text(x + w / 2, y + 22, subtitle, size=17, weight="normal")


def add_arrow(svg: Svg, x1, y1, x2, y2, color="#707980", sw=2.0,
              head=8.0):
    """Draw a compact straight arrow with a filled triangular head."""
    dx, dy = x2 - x1, y2 - y1
    length = max(math.hypot(dx, dy), 1e-9)
    ux, uy = dx / length, dy / length
    bx, by = x2 - ux * head, y2 - uy * head
    svg.line(x1, y1, bx, by, stroke=color, sw=sw)
    px, py = -uy, ux
    pts = [
        (x2, y2),
        (bx + px * head * .52, by + py * head * .52),
        (bx - px * head * .52, by - py * head * .52),
    ]
    svg.add(
        '<polygon points="' + " ".join(f"{x:.2f},{y:.2f}" for x, y in pts)
        + f'" fill="{color}" stroke="none"/>'
    )


def add_multiline(svg: Svg, x, y, lines, size=14, line_height=None,
                  anchor="middle", fill=TEXT, weight="normal"):
    if isinstance(lines, str):
        lines = [lines]
    line_height = line_height or size * 1.25
    for i, line in enumerate(lines):
        svg.text(x, y + i * line_height, line, size=size, anchor=anchor,
                 fill=fill, weight=weight)


def draw_matrix(svg: Svg, x, y, rows=5, cols=6, cell=9, gap=4,
                fill="#D8E4EA", accent=None):
    for r in range(rows):
        for c in range(cols):
            color = accent if accent and c == cols - 1 else fill
            svg.rect(x + c * (cell + gap), y + r * (cell + gap), cell, cell,
                     fill=color, stroke="#9CA7AD", sw=.55, rx=1)


def add_workflow(svg: Svg, top=1270):
    """Redraw the supplied raster workflow as an editable vector panel."""
    svg.line(76, top - 13, WIDTH - 38, top - 13, stroke="#D5DADF", sw=1.0)
    svg.text(80, top + 17, "G", size=21, weight="bold", anchor="start")
    svg.text(
        118, top + 17,
        "Center-specific artifact removal and significance-testing pipeline",
        size=23, weight="bold", anchor="start",
    )

    card_y, card_h, gap = top + 40, 330, 18
    left, right = 86, 38
    usable = WIDTH - left - right - 2 * gap
    card_w = [usable * .26, usable * .47, usable * .27]
    card_x = [
        left,
        left + card_w[0] + gap,
        left + card_w[0] + gap + card_w[1] + gap,
    ]
    fills = ["#F2F7FA", "#F5F6F6", "#FBF4F1"]
    borders = ["#8AB3CF", "#AEB7BC", "#D9A493"]
    accents = ["#2F75B5", "#56636C", "#B85F4E"]
    titles = [
        "1. Input data & objective",
        "2. Center-based denoising",
        "3. Province-based significance test",
    ]
    for x, w, fill, border, accent, title in zip(
        card_x, card_w, fills, borders, accents, titles
    ):
        svg.rect(x, card_y, w, card_h, fill=fill, stroke=border, sw=1.2, rx=13)
        svg.text(x + 20, card_y + 31, title, size=19, weight="bold",
                 anchor="start", fill=accent)

    # ---- Stage 1: raw data, overlap, and objective
    x, w = card_x[0], card_w[0]
    svg.text(x + 83, card_y + 70, "Raw data", size=15, weight="bold")
    draw_matrix(svg, x + 43, card_y + 90, rows=5, cols=6, cell=9, gap=4)
    svg.text(x + 82, card_y + 170, "subjects x ROIs", size=11, fill=MUTED)
    add_arrow(svg, x + 137, card_y + 127, x + 174, card_y + 127,
              color="#839098", sw=1.6, head=7)

    vx, vy, vr = x + 247, card_y + 128, 50
    svg.circle(vx - 25, vy, vr, "#A9C4E9", stroke="#6E94C7", sw=1,
               opacity=.72)
    svg.circle(vx + 25, vy, vr, "#B8D9C5", stroke="#6CA27E", sw=1,
               opacity=.72)
    svg.text(vx - 47, vy - 55, "center", size=12, fill=MUTED)
    svg.text(vx + 48, vy - 55, "province", size=12, fill=MUTED)
    svg.text(vx, vy + 5, "overlap", size=12, weight="bold", fill="#4F5B62")
    svg.text(vx + 64, vy + 62, "culture score", size=12, fill=MUTED)

    add_arrow(svg, x + 327, card_y + 127, x + 366, card_y + 127,
              color="#839098", sw=1.6, head=7)
    gx, gy, gw, gh = x + 378, card_y + 81, w - 397, 118
    svg.rect(gx, gy, gw, gh, fill="#FFFFFF", stroke=accents[0], sw=1.2, rx=6)
    svg.text(gx + 12, gy + 22, "Objective", size=14, weight="bold",
             anchor="start", fill=accents[0])
    add_multiline(svg, gx + gw / 2, gy + 49,
                  ["Remove center-related", "variance while retaining", "province-linked signal"],
                  size=12, line_height=17)
    svg.text(x + w / 2, card_y + 242,
             "Separate nuisance variation from the cultural signal of interest",
             size=13, fill=MUTED)

    # ---- Stage 2: shuffle, fit, PCA, regression, and output
    x, w = card_x[1], card_w[1]
    base_y = card_y + 72
    shuffle = (x + 18, base_y, 205, 151)
    svg.rect(*shuffle, fill="#EEF3F6", stroke="#8EA4B1", sw=1.0, rx=6)
    svg.text(shuffle[0] + shuffle[2] / 2, base_y + 22,
             "Shuffle center labels", size=14, weight="bold")
    svg.text(shuffle[0] + 52, base_y + 46, "Original", size=11, fill=MUTED)
    svg.text(shuffle[0] + 153, base_y + 46, "Permuted", size=11, fill=MUTED)
    for i, label in enumerate(("C1", "C2", "...", "Cn")):
        yy = base_y + 62 + i * 20
        svg.rect(shuffle[0] + 25, yy - 12, 54, 17, fill="#C7D8E3",
                 stroke="#7E9EB2", sw=.65, rx=2)
        svg.text(shuffle[0] + 52, yy + 1, label, size=10)
    for i, label in enumerate(("Ck", "C2", "...", "Cm")):
        yy = base_y + 62 + i * 20
        svg.rect(shuffle[0] + 126, yy - 12, 54, 17, fill="#E9C5B9",
                 stroke="#C18372", sw=.65, rx=2)
        svg.text(shuffle[0] + 153, yy + 1, label, size=10)
    for yy in (base_y + 62, base_y + 82, base_y + 122):
        svg.line(shuffle[0] + 79, yy - 4, shuffle[0] + 126, yy - 4,
                 stroke="#8E969C", sw=.8)

    add_arrow(svg, x + 229, base_y + 76, x + 258, base_y + 76,
              color="#78838A", sw=1.8, head=7)
    svg.text(x + 348, base_y + 14, "Fit center model", size=14, weight="bold")
    svg.text(x + 348, base_y + 33, "per ROI / permutation", size=11, fill=MUTED)
    draw_matrix(svg, x + 287, base_y + 54, rows=5, cols=7, cell=9, gap=4,
                fill="#DCE5EA", accent="#C9D9E2")
    svg.text(x + 335, base_y + 132, "subjects x permutations", size=10, fill=MUTED)

    add_arrow(svg, x + 425, base_y + 76, x + 454, base_y + 76,
              color="#78838A", sw=1.8, head=7)
    svg.text(x + 542, base_y + 14, "PCA of center effects", size=14, weight="bold")
    svg.text(x + 542, base_y + 33, "up to nCenter - 1 PCs", size=11, fill=MUTED)
    for c in range(3):
        for r in range(5):
            svg.rect(x + 485 + c * 18, base_y + 54 + r * 18, 11, 11,
                     fill="#C2D7E3", stroke="#779CB1", sw=.55, rx=1)
            svg.rect(x + 552 + c * 18, base_y + 54 + r * 18, 11, 11,
                     fill="#E8BFAF", stroke="#BE7C69", sw=.55, rx=1)
    add_multiline(svg, x + 505, base_y + 155,
                  ["artifact PCs", "remove"], size=10,
                  line_height=13, fill="#547B91")
    add_multiline(svg, x + 574, base_y + 155,
                  ["overlap PCs", "retain"], size=10,
                  line_height=13, fill="#A65F4E")

    add_arrow(svg, x + 628, base_y + 76, x + 659, base_y + 76,
              color="#78838A", sw=1.8, head=7)
    rx, ry, rw = x + 676, base_y + 29, w - 694
    svg.text(rx + rw / 2, base_y + 14, "Regress artifact PCs", size=14,
             weight="bold")
    svg.rect(rx, ry, rw, 95, fill="#FFFFFF", stroke="#A7B0B5", sw=1.0, rx=6)
    svg.text(rx + 12, ry + 25, "Raw data =", size=13, anchor="start")
    svg.text(rx + rw - 12, ry + 25, "artifact PCs", size=13, weight="bold",
             anchor="end", fill="#4F89A8")
    svg.text(rx + rw / 2, ry + 52, "+ overlap PCs + residuals", size=13,
             fill="#9A6558")
    svg.text(rx + rw / 2, ry + 78, "retain overlap; remove artifacts",
             size=11, fill=MUTED)
    add_arrow(svg, rx + rw / 2, ry + 100, rx + rw / 2, card_y + 257,
              color=accents[1], sw=2.0, head=8)
    svg.rect(rx + 12, card_y + 265, rw - 24, 42, fill="#E7ECEE",
             stroke="#87949B", sw=1.1, rx=7)
    svg.text(rx + rw / 2, card_y + 292, "De-artifacted brain data",
             size=14, weight="bold", fill=accents[1])

    # ---- Stage 3: province shuffle and null distribution
    x, w = card_x[2], card_w[2]
    sy = card_y + 77
    svg.rect(x + 20, sy, 205, 142, fill="#F8E9E4", stroke="#D29A89",
             sw=1.0, rx=6)
    svg.text(x + 122, sy + 22, "Shuffle province labels", size=14,
             weight="bold")
    svg.text(x + 69, sy + 47, "Original", size=11, fill=MUTED)
    svg.text(x + 171, sy + 47, "Permuted", size=11, fill=MUTED)
    for i, label in enumerate(("P1", "P2", "...", "Pn")):
        yy = sy + 65 + i * 19
        svg.rect(x + 42, yy - 12, 54, 17, fill="#E7C7BC",
                 stroke="#BC7B68", sw=.65, rx=2)
        svg.text(x + 69, yy + 1, label, size=10)
    for i, label in enumerate(("Px", "P2", "...", "Py")):
        yy = sy + 65 + i * 19
        svg.rect(x + 144, yy - 12, 54, 17, fill="#C8DAE4",
                 stroke="#789DB1", sw=.65, rx=2)
        svg.text(x + 171, yy + 1, label, size=10)
    for yy in (sy + 65, sy + 84, sy + 122):
        svg.line(x + 96, yy - 4, x + 144, yy - 4, stroke="#948F8D", sw=.8)

    add_arrow(svg, x + 235, sy + 71, x + 274, sy + 71,
              color="#98776E", sw=1.9, head=8)
    hx, hy, hw, hh = x + 293, sy + 31, w - 315, 132
    svg.text(hx + hw / 2, sy + 12, "Compare with null distribution",
             size=14, weight="bold")
    # Smooth bell-shaped histogram bars.
    nbar = 21
    base = hy + hh - 24
    for i in range(nbar):
        z = (i - (nbar - 1) / 2) / 4.5
        bh = 91 * math.exp(-0.5 * z * z)
        bw = (hw - 28) / nbar
        svg.rect(hx + 8 + i * bw, base - bh, bw - 1.1, bh,
                 fill="#C9CDD0", stroke="#868D92", sw=.55)
    svg.line(hx + 6, base, hx + hw - 6, base, stroke="#687178", sw=1.1)
    real_x = hx + hw - 24
    svg.line(real_x, base - 108, real_x, base + 1, stroke="#C24F43", sw=3)
    add_multiline(svg, real_x, base - 116, ["observed", "correlation"],
                  size=10, line_height=12, fill="#C24F43", weight="bold")
    svg.text(hx + hw / 2, base + 18, "10,000 permuted correlations",
             size=10, fill=MUTED)
    svg.text(x + w / 2, card_y + 275,
             "Empirical p value = position of the observed correlation",
             size=13, fill=MUTED)


def embed_svg_crop_top(svg: Svg, path: Path, x, y, width,
                       source_width=580, source_height=449, crop_top=34):
    """Embed a local SVG as vector content while cropping its old title."""
    encoded = base64.b64encode(path.read_bytes()).decode("ascii")
    scale = width / source_width
    full_height = source_height * scale
    visible_height = (source_height - crop_top) * scale
    image = (
        f'<image x="{x:.2f}" y="{y - crop_top * scale:.2f}" '
        f'width="{width:.2f}" height="{full_height:.2f}" '
        f'preserveAspectRatio="none" '
        f'href="data:image/svg+xml;base64,{encoded}"/>'
    )
    svg.clip_group((x, y, width, visible_height), [image])
    return visible_height


def add_simulation_validation(svg: Svg, overlap_80_svg: Path,
                              overlap_100_svg: Path, top=1677):
    """Append the two scenario-3 validation figures as one paired row."""
    svg.line(76, top - 13, WIDTH - 38, top - 13, stroke="#D5DADF", sw=1.0)
    svg.text(80, top + 17, "H", size=21, weight="bold", anchor="start")
    svg.text(118, top + 17,
             "Simulation validation across center-province overlap scenarios",
             size=23, weight="bold", anchor="start")

    left, right, gap = 86, 38, 28
    panel_w = (WIDTH - left - right - gap) / 2
    xs = [left, left + panel_w + gap]
    labels = ["Overlap = 80%", "Overlap = 100%"]
    paths = [overlap_80_svg, overlap_100_svg]
    accent = ["#4E88AC", "#B66A59"]
    image_y = top + 66

    for x, label, path, color in zip(xs, labels, paths, accent):
        svg.text(x + panel_w / 2, top + 52, label, size=22,
                 weight="bold", fill=color)
        visible_h = (449 - 34) * panel_w / 580
        svg.rect(x - 4, image_y - 4, panel_w + 8, visible_h + 8,
                 fill="#FFFFFF", stroke="#D2D7DA", sw=.85, rx=5)
        embed_svg_crop_top(svg, path, x, image_y, panel_w)


# ---------------------------------------------------------------------------
# Figure rendering

def render_figure(args) -> tuple[Path, dict]:
    require_files([
        args.brain_mat, args.nations_csv, args.usa_csv, args.world_geojson,
        args.nine_dash, args.usa_js, args.china_prov_poly,
        args.china_prov_line, args.china_nat_line,
    ])

    print("Loading China cohort and assigning birth coordinates to provinces ...")
    china = load_china_data(args.brain_mat, args.china_prov_poly)
    nations = load_nations(args.nations_csv)
    usa = load_usa(args.usa_csv)
    world = json.loads(args.world_geojson.read_text(encoding="utf-8"))
    nine_dash = json.loads(args.nine_dash.read_text(encoding="utf-8"))
    usa_geo = load_usa_geojson(args.usa_js)
    prov_lines = read_poly_shapefile(args.china_prov_line)
    nat_lines = read_poly_shapefile(args.china_nat_line)

    max_n = max(
        max(china["totals"]), max(d["n"] for d in nations), max(d["n"] for d in usa)
    )
    cn_colors = rank_colors(china["center_lat"])
    nation_colors = rank_colors(np.asarray([d["lon"] for d in nations]))
    usa_colors = rank_colors(np.asarray([d["lon"] for d in usa]))

    # Manually controlled 1 : 1.55 : 1 width ratio.
    left, right, gap = 86, 38, 28
    usable = WIDTH - left - right - 2 * gap
    unit = usable / 3.55
    col_w = [unit, 1.55 * unit, unit]
    col_x = [left, left + col_w[0] + gap, left + col_w[0] + gap + col_w[1] + gap]
    row_y, panel_h = [102, 612], 466
    panels = [[(col_x[c], row_y[r], col_w[c], panel_h) for c in range(3)] for r in range(2)]
    plot_rects = [[(x + 6, y + 8, w - 12, h - 28) for (x, y, w, h) in row] for row in panels]

    svg = Svg(WIDTH, HEIGHT)
    svg.text(WIDTH / 2, 35, "Scanning centers and participant geographic distributions",
             size=25, weight="bold")
    headers = ["China cohort", "Multinational cohort", "United States cohort"]
    for c, title in enumerate(headers):
        svg.text(col_x[c] + col_w[c] / 2, 73, title, size=22, weight="bold")

    # ------------------------------- China maps
    cn_project = lambda lo, la: albers(lo, la, 105, 0, 25, 47)
    cn_bounds = projected_bounds(cn_project, (73, 136), (16, 54))
    cn_vps = [Viewport(plot_rects[r][0], cn_bounds, pad=5) for r in range(2)]
    cn_filter = lambda b: not (b[2] < 72 or b[0] > 137 or b[3] < 15 or b[1] > 55)
    for r in range(2):
        vp, pr = cn_vps[r], plot_rects[r][0]
        fill_paths = shapefile_paths(china["province_shapes"], vp, cn_project,
                                     close=True, fill=LAND, stroke="none", sw=0,
                                     bbox_filter=cn_filter)
        draw_path_collection(svg, pr, fill_paths)
        draw_path_collection(svg, pr, shapefile_paths(
            prov_lines, vp, cn_project, close=False, fill="none", stroke=ADMIN,
            sw=.75, bbox_filter=cn_filter))
        draw_path_collection(svg, pr, shapefile_paths(
            nat_lines, vp, cn_project, close=False, fill="none", stroke=COAST,
            sw=1.05, bbox_filter=cn_filter))

    # China scanning centers: only exact overlaps are spread, with leader lines.
    s_lon, s_lat, t_lon, t_lat = spread_duplicate_points(
        china["center_lon"], china["center_lat"]
    )
    tx, ty = cn_project(t_lon, t_lat)
    sx, sy = cn_project(s_lon, s_lat)
    ptx, pty = cn_vps[0].map(tx, ty)
    psx, psy = cn_vps[0].map(sx, sy)
    for x0, y0, x1, y1 in zip(ptx, pty, psx, psy):
        if math.hypot(x1 - x0, y1 - y0) > 2:
            svg.line(x0, y0, x1, y1, sw=.8)
    for x, y, color in zip(psx, psy, cn_colors):
        svg.star(x, y, 10.0, color, sw=.85)

    # China participant pies by birth province.
    x, y = cn_project(china["prov_lon"], china["prov_lat"])
    px, py = cn_vps[1].map(x, y)
    for xx, yy, row, total in zip(px, py, china["counts"], china["totals"]):
        svg.pie(xx, yy, subject_radius(int(total), int(max_n)), row / row.sum(), cn_colors)

    # South China Sea insets (same recognized boundary source, both rows).
    for r in range(2):
        pr = plot_rects[r][0]
        # Keep the inset mostly outside the mainland footprint while still
        # staying inside the inter-column gutter.
        ix, iy, iw, ih = pr[0] + pr[2] * .79, pr[1] + pr[3] * .62, pr[2] * .25, pr[3] * .34
        inset_rect = (ix, iy, iw, ih)
        inset_project = lambda lo, la: (np.asarray(lo) * math.cos(math.radians(14)), np.asarray(la))
        inset_bounds = projected_bounds(inset_project, (105, 124), (3, 25))
        ivp = Viewport(inset_rect, inset_bounds, pad=4)
        inset_filter = lambda b: not (b[2] < 104 or b[0] > 125 or b[3] < 2 or b[1] > 26)
        # Keep the clip boundary away from the visible frame.  PowerPoint's
        # SVG importer can otherwise clip away part of a thin coincident
        # stroke when the figure is resized.
        inner_clip = (ix + 2, iy + 2, iw - 4, ih - 4)
        svg.rect(ix, iy, iw, ih, fill="#FFFFFF", stroke="none")
        draw_path_collection(svg, inner_clip, shapefile_paths(
            china["province_shapes"], ivp, inset_project, close=True, fill=LAND,
            stroke="none", sw=0, bbox_filter=inset_filter))
        draw_path_collection(svg, inner_clip, shapefile_paths(
            nat_lines, ivp, inset_project, close=False, fill="none", stroke=COAST,
            sw=1.0, bbox_filter=inset_filter))
        # Draw the frame last so map paths cannot cover it in Office.
        svg.rect(ix, iy, iw, ih, fill="none", stroke="#858D93", sw=1.4)

    # ------------------------------- Multinational world maps
    world_bounds = projected_bounds(robinson, (-180, 180), (-60, 85))
    world_vps = [Viewport(plot_rects[r][1], world_bounds, pad=3) for r in range(2)]
    for r in range(2):
        collection = geojson_paths(world, world_vps[r], robinson,
                                   fill=LAND, stroke=ADMIN, sw=.56)
        draw_path_collection(svg, plot_rects[r][1], collection)
        # Nine-dash line is drawn as a distinct, audited overlay.
        content = []
        for seg in nine_dash:
            pts = np.asarray(seg, float)
            xx, yy = robinson(pts[:, 0], pts[:, 1])
            pxx, pyy = world_vps[r].map(xx, yy)
            content.append(svg.path([(np.column_stack([pxx, pyy]), False)],
                                    fill="none", stroke=COAST, sw=.8))
        svg.clip_group(plot_rects[r][1], content)

    nlon = np.asarray([d["lon"] for d in nations])
    nlat = np.asarray([d["lat"] for d in nations])
    nx, ny = robinson(nlon, nlat)
    for r in range(2):
        px, py = world_vps[r].map(nx, ny)
        for i, (xx, yy) in enumerate(zip(px, py)):
            if r == 0:
                svg.star(xx, yy, 8.2, nation_colors[i], sw=.75, opacity=.94)
            else:
                rr = subject_radius(nations[i]["n"], int(max_n)) * .78
                svg.circle(xx, yy, rr + .4, "none", stroke="#555D63", sw=.55)
                svg.circle(xx, yy, rr, nation_colors[i], stroke="#FFFFFF", sw=1.3, opacity=.94)

    # Europe insets: enlarged and gently repelled, with leader lines to the
    # true locations.  This solves the dense Europe cluster without cropping
    # the global context.
    europe_idx = [i for i, d in enumerate(nations) if -12 <= d["lon"] <= 32 and 35 <= d["lat"] <= 62]
    for r in range(2):
        pr = plot_rects[r][1]
        inset_rect = (pr[0] + pr[2] * .37, pr[1] + pr[3] * .52, pr[2] * .34, pr[3] * .44)
        ep_bounds = projected_bounds(europe_proj, (-12, 32), (35, 62))
        evp = Viewport(inset_rect, ep_bounds, pad=5)
        svg.rect(*inset_rect, fill="#FFFFFF", stroke="none")
        inner_clip = (inset_rect[0] + 2, inset_rect[1] + 2,
                      inset_rect[2] - 4, inset_rect[3] - 4)
        region_filter = lambda pts: not (
            pts[:, 0].max() < -14 or pts[:, 0].min() > 34
            or pts[:, 1].max() < 33 or pts[:, 1].min() > 64
        )
        draw_path_collection(svg, inner_clip, geojson_paths(
            world, evp, europe_proj, fill=LAND, stroke=ADMIN, sw=.58,
            region_filter=region_filter))
        ex, ey = europe_proj(nlon[europe_idx], nlat[europe_idx])
        axx, ayy = evp.map(ex, ey)
        radii = np.asarray([
            9.0 if r == 0 else subject_radius(nations[i]["n"], int(max_n)) * .74
            for i in europe_idx
        ])
        rxx, ryy = repel_pixels(axx, ayy, radii, inset_rect)
        for x0, y0, x1, y1 in zip(axx, ayy, rxx, ryy):
            if math.hypot(x1 - x0, y1 - y0) > 1.5:
                svg.line(x0, y0, x1, y1, stroke=LEADER, sw=.7, opacity=.9)
        for k, i in enumerate(europe_idx):
            if r == 0:
                svg.star(rxx[k], ryy[k], radii[k], nation_colors[i], sw=.7)
            else:
                svg.circle(rxx[k], ryy[k], radii[k] + .35, "none", stroke="#555D63", sw=.5)
                svg.circle(rxx[k], ryy[k], radii[k], nation_colors[i], stroke="#FFFFFF", sw=1.2)
        # A final square-corner frame is more reliable than a sub-pixel
        # rounded rectangle in PowerPoint's SVG renderer.
        svg.rect(*inset_rect, fill="none", stroke="#858D93", sw=1.4)

    # ------------------------------- USA maps
    usa_project = lambda lo, la: albers(lo, la, -96, 23, 29.5, 45.5)
    usa_bounds = projected_bounds(usa_project, (-126, -66), (24, 50))
    usa_vps = [Viewport(plot_rects[r][2], usa_bounds, pad=5) for r in range(2)]
    lower48_filter = lambda pts: (
        pts[:, 0].max() >= -126 and pts[:, 0].min() <= -65
        and pts[:, 1].max() >= 23 and pts[:, 1].min() <= 51
    )
    for r in range(2):
        draw_path_collection(svg, plot_rects[r][2], geojson_paths(
            usa_geo, usa_vps[r], usa_project, fill=LAND, stroke=ADMIN, sw=.78,
            region_filter=lower48_filter))

    ulon = np.asarray([d["lon"] for d in usa])
    ulat = np.asarray([d["lat"] for d in usa])
    ux, uy = usa_project(ulon, ulat)
    for r in range(2):
        px, py = usa_vps[r].map(ux, uy)
        for i, (xx, yy) in enumerate(zip(px, py)):
            if r == 0:
                svg.star(xx, yy, 10.0, usa_colors[i], sw=.85)
            else:
                rr = subject_radius(usa[i]["n"], int(max_n))
                svg.circle(xx, yy, rr + .4, "none", stroke="#555D63", sw=.55)
                svg.circle(xx, yy, rr, usa_colors[i], stroke="#FFFFFF", sw=1.4)

    # Consistent color-direction guides and one shared size/composition key.
    add_gradient_key(svg, panels[1][0], "South", "North")
    add_gradient_key(svg, panels[1][1], "West", "East")
    add_gradient_key(svg, panels[1][2], "West", "East")
    legend_y = 1160
    legend_x = WIDTH / 2 - 270
    svg.text(legend_x - 20, legend_y + 5, "Participant N:", size=14,
             anchor="end", weight="bold", fill=MUTED)
    cursor = legend_x
    for n in (10, 100, 1000):
        rr = subject_radius(n, int(max_n))
        svg.circle(cursor + rr, legend_y, rr, "#D5DEE0", stroke="#697178", sw=.75)
        svg.text(cursor + 2 * rr + 8, legend_y + 5, f"{n:,}", size=13,
                 anchor="start", fill=MUTED)
        cursor += 2 * rr + 74

    output_svg = args.output.with_suffix(".svg")
    output_svg.parent.mkdir(parents=True, exist_ok=True)
    output_svg.write_text(svg.finish(), encoding="utf-8")

    summary = {
        "china": {"N": china["n"], "centers": len(china["center_ids"]),
                  "visible_provinces": len(china["totals"])},
        "nations": {"N": sum(d["n"] for d in nations), "countries": len(nations),
                    "datasets": sum(d["sites"] for d in nations)},
        "usa": {"N": sum(d["n"] for d in usa), "states": len(usa),
                "datasets": sum(d["sites"] for d in usa)},
    }
    return output_svg, summary


def find_browser() -> Path | None:
    candidates = [
        Path(r"C:\Program Files\Google\Chrome\Application\chrome.exe"),
        Path(r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"),
        Path(r"C:\Program Files\Microsoft\Edge\Application\msedge.exe"),
    ]
    return next((p for p in candidates if p.exists()), None)


def browser_exports(svg_path: Path) -> list[Path]:
    browser = find_browser()
    if browser is None:
        print("Chrome/Edge not found: keeping vector SVG only")
        return []
    uri = svg_path.resolve().as_uri()
    png = svg_path.with_suffix(".png")
    pdf = svg_path.with_suffix(".pdf")
    common = [str(browser), "--headless=new", "--disable-gpu", "--hide-scrollbars",
              "--no-pdf-header-footer"]
    outputs = []
    try:
        subprocess.run(common + [f"--window-size={WIDTH},{HEIGHT}",
                                 f"--screenshot={png}", uri], check=True,
                       stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=90)
        if png.exists():
            outputs.append(png)
    except (subprocess.SubprocessError, OSError) as exc:
        print(f"PNG export skipped ({exc}); vector SVG is complete")
        return outputs

    # Browser print defaults can silently force a portrait Letter page and
    # clip the right-hand panels.  Build a fixed-aspect PDF from the verified
    # PNG instead; the companion SVG remains the all-vector master.
    try:
        from reportlab.lib.utils import ImageReader
        from reportlab.pdfgen import canvas

        page_w = 1200.0
        page_h = page_w * HEIGHT / WIDTH
        c = canvas.Canvas(str(pdf), pagesize=(page_w, page_h),
                          pageCompression=1)
        c.setTitle(svg_path.stem)
        c.drawImage(ImageReader(str(png)), 0, 0, width=page_w, height=page_h,
                    preserveAspectRatio=True, mask="auto")
        c.showPage()
        c.save()
        outputs.append(pdf)
    except (ImportError, OSError) as exc:
        print(f"PDF export skipped ({exc}); SVG and PNG are complete")
    return outputs


def parse_args():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--brain-mat", type=Path, default=DEFAULT_BRAIN_MAT)
    p.add_argument("--nations-csv", type=Path, default=DEFAULT_NATIONS_CSV)
    p.add_argument("--usa-csv", type=Path, default=DEFAULT_USA_CSV)
    p.add_argument("--world-geojson", type=Path, default=DEFAULT_WORLD_GEOJSON)
    p.add_argument("--nine-dash", type=Path, default=DEFAULT_NINE_DASH)
    p.add_argument("--usa-js", type=Path, default=DEFAULT_USA_JS)
    p.add_argument("--china-prov-poly", type=Path, default=DEFAULT_CHINA_PROV_POLY)
    p.add_argument("--china-prov-line", type=Path, default=DEFAULT_CHINA_PROV_LINE)
    p.add_argument("--china-nat-line", type=Path, default=DEFAULT_CHINA_NAT_LINE)
    p.add_argument("--sim-overlap-80", type=Path,
                   default=DEFAULT_SIM_OVERLAP_80)
    p.add_argument("--sim-overlap-100", type=Path,
                   default=DEFAULT_SIM_OVERLAP_100)
    p.add_argument("--output", type=Path,
                   default=PACKAGE / "validation/reproduced/ExtendedDataFigure2/EDFig2a_unified_geography")
    p.add_argument("--svg-only", action="store_true",
                   help="Do not use a local headless browser for PNG/PDF export")
    return p.parse_args()


def main():
    args = parse_args()
    args.output.parent.mkdir(parents=True,exist_ok=True)
    svg_path, summary = render_figure(args)
    outputs = [svg_path]
    if not args.svg_only:
        outputs.extend(browser_exports(svg_path))
    print(json.dumps(summary, ensure_ascii=False, indent=2))
    print("Saved:")
    for path in outputs:
        print(f"  {path}")


if __name__ == "__main__":
    main()
