"""Export the packaged Figure 1 city maps to SVG and PNG using Chromium."""
from pathlib import Path
from playwright.sync_api import Error, sync_playwright
out=Path(__file__).resolve().parents[1]/'validation/reproduced'
with sync_playwright() as p:
    for channel in ('msedge', 'chrome', None):
        try:
            browser=p.chromium.launch(headless=True, channel=channel)
            break
        except Error:
            if channel is None:
                raise
    page=browser.new_page(viewport={'width':1820,'height':930})
    page.route('http://**/*',lambda route:route.abort())
    page.route('https://**/*',lambda route:route.abort())
    for panel in ['a','b']:
        stem=f'Figure1{panel}_city_map';page.goto((out/(stem+'.html')).as_uri())
        page.wait_for_function('window.echarts && document.querySelector(".chart-container canvas")')
        page.evaluate('''() => {const el=document.querySelector('.chart-container');const old=echarts.getInstanceByDom(el);const options=old.getOption();old.dispose();const chart=echarts.init(el,null,{renderer:'svg'});options.animation=false;chart.setOption(options);}''')
        page.wait_for_selector('.chart-container svg')
        page.locator('.chart-container').screenshot(path=str(out/(stem+'.png')))
        (out/(stem+'.svg')).write_text(page.locator('.chart-container svg').evaluate('(el)=>el.outerHTML'),encoding='utf8')
    browser.close()
