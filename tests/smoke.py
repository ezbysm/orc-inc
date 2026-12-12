"""Exercise an actual game in Chromium, first served locally and then offline."""
import os
from pathlib import Path
from shutil import which

from playwright.sync_api import sync_playwright, expect


def play(browser, url, width, height):
    offline = url.endswith('orc-inc.html')
    context = browser.new_context(viewport={'width':width, 'height':height}, offline=offline)
    page = context.new_page()
    errors = []
    page.on('pageerror', lambda exc: errors.append(str(exc)))
    page.on('requestfailed', lambda req: errors.append(req.url[:80]))
    page.set_default_timeout(5000)
    if offline:
        # Managed Chromium blocks file: navigation. Supply just the HTML document
        # at an HTTP origin with offline mode already on, including during reloads.
        document = Path("dist/orc-inc.html").read_bytes()
        context.route(url, lambda route: route.fulfill(body=document, content_type="text/html; charset=utf-8"))
    page.goto(url)

    def click(action, index=None):
        attr = '' if index is None else f'[data-i="{index}"]'
        page.locator(f'[data-act="{action}"]{attr}').first.click()

    def fits():
        assert page.evaluate('document.body.scrollWidth <= innerWidth')
        if width > 1000:
            assert page.evaluate('document.body.scrollHeight <= innerHeight')

    def art_visible(selector):
        assert page.eval_on_selector(selector, """async el => {
          const match = getComputedStyle(el).backgroundImage.match(/url\\("([^"]+)"\\)/);
          if (!match) return false;
          const image = new Image();
          image.src = match[1];
          await image.decode();
          return image.naturalWidth > 100;
        }""")

    fits()
    expect(page.locator('.quote')).to_have_count(5)
    art_visible('.camp')
    art_visible('.unit0')
    click('range', 10)
    expect(page.locator('.chart title')).to_have_count(10)
    click('stock', 1)
    expect(page.locator('.symbol')).to_have_text('드워프 철공소')
    click('stock', 0)
    click('sell')
    expect(page.locator('#toast')).to_contain_text('부족')
    page.locator('#quantity').fill('10')
    click('buy')
    click('confirmBuy')
    expect(page.locator('.balance b')).to_have_text('11,193')
    expect(page.locator('.own b')).to_have_text('10주')
    click('hire', 0)
    expect(page.locator('dialog')).to_contain_text('672 G')
    click('more')
    click('recruit')
    expect(page.locator('.stat b').nth(1)).to_have_text('130명')
    click('day')
    click('holdings')
    click('max')
    click('sell')
    click('confirmSell')
    expect(page.locator('.own b')).to_have_text('0주')
    click('map')
    fits()
    art_visible('.mapArt')
    click('target', 8)
    expect(page.locator('[data-act="battle"]')).to_be_disabled()
    click('target', 1)
    click('battle')
    fits()
    art_visible('.field')
    page.reload()
    expect(page.locator('.battleTitle')).to_contain_text('안개숲')
    for _ in range(5):
        page.locator('.advantage').click()
        page.wait_for_selector('.field.fighting',state='detached')
        if page.locator('dialog').is_visible():
            break
    expect(page.locator('dialog')).to_contain_text('점령 성공')
    expect(page.locator('dialog')).to_contain_text('보급 계약')
    page.locator('dialog [data-act="home"]').click()
    page.reload()
    expect(page.locator('.stat b').last).to_have_text('2 / 9')
    expect(page.locator('.day')).to_contain_text('2일')
    click('news')
    expect(page.locator('dialog')).to_contain_text('+8%p')
    click('close')
    click('book')
    expect(page.locator('.log')).to_contain_text('매도')
    click('close')
    click('settings')
    click('reset')
    click('new')
    expect(page.locator('.balance b')).to_have_text('12,480')
    expect(page.locator('.stat b').last).to_have_text('1 / 9')
    assert not errors, errors
    print('PASS', url, width, height)
    context.close()


with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=which('chromium'))
    play(browser, os.getenv('GAME_URL','http://127.0.0.1:3000/'), 1280, 720)
    play(browser, 'http://127.0.0.1:3000/dist/orc-inc.html', 390, 844)
    browser.close()
