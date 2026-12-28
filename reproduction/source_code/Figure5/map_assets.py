"""Embed the packaged geographic resources and ECharts runtime."""
from pathlib import Path
import re
def inline_assets(path,maptype):
    assets=Path(__file__).resolve().parents[2]/'source_data/Figure5/geography'
    html=path.read_text(encoding='utf-8')
    runtime=(assets/'echarts.min.js').read_text(encoding='utf-8')
    html,n=re.subn(r'<script[^>]*src="[^"]*/echarts.min.js"[^>]*>\s*</script>',lambda _: '<script>'+runtime+'</script>',html)
    assert n==1
    if maptype=='world':
        content=(assets/'_echarts_world.js').read_text(encoding='utf-8')
        pattern=r'<script[^>]*src="[^"]*/maps/world.js"[^>]*>\s*</script>'
    else:
        content=(assets/'_echarts_USA.js').read_text(encoding='utf-8')
        pattern=r'<script[^>]*src="[^"]*/maps/[^/]*\.js"[^>]*>\s*</script>'
    html,n=re.subn(pattern,lambda _:'<script>'+content+'</script>',html)
    assert n==1
    path.write_text(html,encoding='utf-8')
