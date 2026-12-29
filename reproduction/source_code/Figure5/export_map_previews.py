"""Export the ECharts maps as PNG and SVG using Chromium."""
from pathlib import Path
from playwright.sync_api import Error, sync_playwright
out=Path(__file__).resolve().parents[2]/'validation/reproduced/Figure5'
with sync_playwright() as p:
    for channel in ('msedge', 'chrome', None):
        try:
            browser=p.chromium.launch(headless=True, channel=channel)
            break
        except Error:
            if channel is None:
                raise
    page=browser.new_page(viewport={'width':1420,'height':830},device_scale_factor=1)
    for panel in ['a','e','i']:
        path=out/f'Fig5{panel}_geography.html'
        errors=[];page.on('pageerror',lambda error:errors.append(str(error)))
        page.goto(path.as_uri());page.wait_for_function('window.echarts && document.querySelector(".chart-container canvas")')
        page.evaluate('''() => { const el=document.querySelector('.chart-container'); const old=echarts.getInstanceByDom(el); const opt=old.getOption(); old.dispose(); const chart=echarts.init(el,null,{renderer:'svg'}); opt.animation=false; chart.setOption(opt); }''')
        page.wait_for_selector('.chart-container svg')
        assert not errors,errors
        page.locator('.chart-container').screenshot(path=str(out/f'Fig5{panel}_geography.png'))
        svg=page.locator('.chart-container svg').evaluate('(el)=>el.outerHTML')
        (out/f'Fig5{panel}_geography.svg').write_text(svg,encoding='utf-8')
    browser.close()
