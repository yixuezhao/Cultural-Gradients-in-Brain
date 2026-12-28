"""Check the Figure 3B PC1 display using digitized heights of the original histogram."""
import argparse
import csv
import re
from decimal import Decimal
from pathlib import Path
from zipfile import ZipFile
from xml.etree import ElementTree as ET

NS={'p':'http://schemas.openxmlformats.org/presentationml/2006/main','a':'http://schemas.openxmlformats.org/drawingml/2006/main'}
def shape_name(shape):
    item=shape.find('p:nvSpPr/p:cNvPr',NS)
    return item.get('name','') if item is not None else ''
def pc1_histogram(deck):
    with ZipFile(deck) as package:
        for member in package.namelist():
            if not re.fullmatch(r'ppt/slides/slide\d+\.xml',member):
                continue
            root=ET.fromstring(package.read(member))
            for group in root.findall('.//p:grpSp',NS):
                # Use the immediate plot group, avoiding other PC1/PC2 histograms on the same slide.
                direct={shape_name(s):s for s in group.findall('p:sp',NS)}
                if not {'Freeform 9598','Line 9601','Line 9589'}<=direct.keys():continue
                hist=direct['Freeform 9598'];path=hist.find('p:spPr/a:custGeom/a:pathLst/a:path',NS)
                xf=hist.find('p:spPr/a:xfrm',NS);x0=int(xf.find('a:off',NS).get('x'));width=int(xf.find('a:ext',NS).get('cx'))
                def xpos(s):return int(s.find('p:spPr/a:xfrm/a:off',NS).get('x'))
                red=xpos(direct['Line 9601'])
                bars={};prev=None
                for segment in path:
                    pt=segment.find('a:pt',NS)
                    if pt is None:continue
                    x,y=int(pt.get('x')),int(pt.get('y'))
                    height=int(path.get('h'))-y
                    if segment.tag.endswith('lnTo') and prev and prev[1]==height and prev[0]!=x and height>0:
                        lo,hi=sorted([prev[0],x]);bars[lo,hi]=height
                    prev=(x,height)
                assert len(bars)==30
                def original_x(grid):return x0+width*grid/int(path.get('w'))
                # The observed line and a bin edge share a coordinate to within a single PowerPoint EMU.
                edges=sorted({i for pair in bars for i in pair})
                edge=min(edges,key=lambda v:abs(original_x(v)-red))
                assert abs(original_x(edge)-red)<1
                rows=[(i+1,lo,hi,bars[lo,hi],lo>=edge) for i,(lo,hi) in enumerate(sorted(bars))]
                print('slide:',member,'bars:',len(rows),'left edge of right-tail bins:',edge)
                return rows
    raise ValueError('PC1 histogram not found')
FIELDS = ('bin', 'x_left_vector', 'x_right_vector', 'vector_height', 'right_of_line')
DEFAULT_BINS = Path(__file__).resolve().parents[2] / 'source_data/Figure3/Fig3B_PC1_original_histogram_bins.csv'


def read_bins(path):
    with path.open(encoding='utf-8-sig', newline='') as source:
        rows = []
        for row in csv.DictReader(source):
            if row['right_of_line'] not in ('True', 'False'):
                raise ValueError('Invalid right_of_line flag')
            values = [int(row[field]) for field in FIELDS[:4]]
            rows.append((*values, row['right_of_line'] == 'True'))
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    inputs = parser.add_mutually_exclusive_group()
    inputs.add_argument('deck', nargs='?', type=Path, help='Optional original PowerPoint file')
    inputs.add_argument('--from-csv', type=Path, help='Override the packaged histogram CSV')
    parser.add_argument('--csv', type=Path, help='Export the recovered bins to a CSV file')
    args = parser.parse_args()
    rows = pc1_histogram(args.deck) if args.deck else read_bins(args.from_csv or DEFAULT_BINS)
    if [r[0] for r in rows] != list(range(1, 31)):
        raise ValueError('Expected 30 bins in their original order')
    if any(lo >= hi or height < 0 for _, lo, hi, height, right in rows):
        raise ValueError('Invalid histogram geometry')
    if any(a[2] != b[1] or a[4] > b[4] for a, b in zip(rows, rows[1:])):
        raise ValueError('Expected contiguous bins and one right tail')

    if args.csv:
        with args.csv.open('w', encoding='utf-8-sig', newline='') as output:
            writer = csv.writer(output)
            writer.writerow(FIELDS)
            writer.writerows(rows)

    # The original bins have equal widths; the exported heights are in vector units.
    right_heights = [row[3] for row in rows if row[4]]
    total_height = sum(row[3] for row in rows)
    if not total_height:
        raise ValueError('Empty histogram')
    estimate = 2 * Decimal(sum(right_heights)) / Decimal(total_height)
    print(f'Artwork check, two-sided estimate: 2 x {sum(right_heights)} / {total_height} = {estimate:.8f}')
    print(f'Figure 3B PC1 at three decimal places: {estimate:.3f}')


if __name__ == '__main__':
    main()
