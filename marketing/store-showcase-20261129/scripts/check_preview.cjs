/* Real local-browser verification using already installed Playwright and Chrome.
 * node check-preview.cjs --preview <preview.html> --output <new-result-directory>
 * Add --expected-devices iphone for the delivered bilingual phone scope,
 * or --require-devices for a future complete iPhone+iPad set.
 */
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const { pathToFileURL, fileURLToPath } = require('node:url');

function option(name, fallback) {
  const i = process.argv.indexOf(name);
  return i < 0 ? fallback : process.argv[i + 1];
}
function check(value, message) { if (!value) throw new Error(message); }
function digest(file) { return crypto.createHash('sha256').update(fs.readFileSync(file)).digest('hex'); }
const preview = path.resolve(option('--preview', path.join(__dirname, '../layout-preview/preview.html')));
const output = path.resolve(option('--output', path.join(__dirname, `results-${Date.now()}`)));
const requireDevices = process.argv.includes('--require-devices');
const expectedDevices = option('--expected-devices', requireDevices ? 'iphone,ipad' : '').split(',').filter(Boolean);
const playwrightPath = option('--playwright', 'C:/Users/Zhang S/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
const chromePath = option('--chrome', 'C:/Program Files/Google/Chrome/Application/chrome.exe');
check(fs.existsSync(preview) && fs.existsSync(chromePath), 'Existing local preview and Chrome are required; do not install tools.');
check(!fs.existsSync(output), 'Choose a new result directory; prior evidence is preserved.');
fs.mkdirSync(output, { recursive: true });
const initialHTMLHash = digest(preview);
const { chromium } = require(playwrightPath);
const report = {
  preview, preview_sha256: initialHTMLHash, started_at_utc: new Date().toISOString(),
  playwright_version: require(path.join(playwrightPath, 'package.json')).version,
  chrome_executable: chromePath, isolated_profile: true,
  mode: expectedDevices.length ? 'FINAL_EXPLICIT_DEVICE_SCOPE' : 'DRAFT_AUTO', expected_devices: expectedDevices,
  states: [], full_size_links: [], errors: [], external_requests_blocked: [], status: 'RUNNING'
};

(async () => {
  let context;
  try {
    context = await chromium.launchPersistentContext(path.join(output, 'isolated-chrome-profile'), {
      executablePath: chromePath, headless: true, viewport: { width: 1440, height: 1000 },
      args: ['--disable-background-networking', '--disable-component-update', '--disable-sync', '--no-first-run']
    });
    await context.route('**/*', async route => {
      const url = route.request().url();
      if (/^(file:|data:|about:)/.test(url)) return route.continue();
      report.external_requests_blocked.push(url);
      return route.abort();
    });
    const page = context.pages()[0] || await context.newPage();
    page.on('pageerror', error => report.errors.push(String(error)));
    await page.goto(pathToFileURL(preview).href, { waitUntil: 'domcontentloaded' });
    report.browser_version = context.browser()?.version() || 'Chrome persistent context';
    const sections = await page.locator('section').evaluateAll(nodes => nodes.map(node => ({
      language: node.dataset.lang, device: node.dataset.device || 'iphone', cards: node.querySelectorAll('a').length
    })));
    report.available_sections = sections;
    const deviceButtons = await page.locator('[data-device-choice]').evaluateAll(nodes => nodes.map(n => n.dataset.deviceChoice));
    report.device_buttons = deviceButtons;
    if (expectedDevices.length) {
      check(JSON.stringify([...deviceButtons].sort()) === JSON.stringify([...expectedDevices].sort()), 'Final preview device controls must match its explicit scope.');
      for (const language of ['zh-Hans', 'en']) for (const device of expectedDevices) {
        check(sections.some(s => s.language === language && s.device === device && s.cards === 6), `Missing final section ${language}/${device}`);
      }
    }
    async function select(language, device) {
      await page.locator(`[data-choice="${language}"]`).click();
      if (deviceButtons.length) await page.locator(`[data-device-choice="${device}"]`).click();
      for (const locale of ['zh-Hans', 'en']) {
        check(await page.locator(`[data-choice="${locale}"]`).getAttribute('aria-pressed') === String(locale === language), 'Language button selection is incorrect.');
      }
      for (const kind of deviceButtons) {
        check(await page.locator(`[data-device-choice="${kind}"]`).getAttribute('aria-pressed') === String(kind === device), 'Device button selection is incorrect.');
      }
      const visible = await page.locator('section').evaluateAll(nodes => nodes.filter(n => !n.hidden).map(n => ({
        language: n.dataset.lang, device: n.dataset.device || 'iphone', cards: n.querySelectorAll('a').length
      })));
      const exists = sections.some(s => s.language === language && s.device === device);
      check(visible.length === (exists ? 1 : 0), `Unexpected visible section count ${language}/${device}`);
      if (exists) check(visible[0].language === language && visible[0].device === device && visible[0].cards === 6, 'Wrong or incomplete section displayed.');
      return { exists, visible };
    }
    const devices = deviceButtons.length ? deviceButtons : ['iphone'];
    for (const language of ['zh-Hans', 'en']) for (const device of devices) {
      const selected = await select(language, device);
      const state = { language, device, cards: selected.visible[0]?.cards || 0,
        status: selected.exists ? 'PASS_VISIBLE_SIX_CARDS' : 'EMPTY_DEVICE_NOT_INCLUDED_IN_DRAFT' };
      report.states.push(state);
      const snapshot = await page.locator('body').ariaSnapshot();
      fs.writeFileSync(path.join(output, `${language}-${device}.aria.txt`), snapshot);
      await page.screenshot({ path: path.join(output, `${language}-${device}.png`), fullPage: true });
      if (!selected.exists) continue;
      const selector = `section[data-lang="${language}"]${sections.some(s => s.device === device) && await page.locator('section[data-device]').count() ? `[data-device="${device}"]` : ''}`;
      for (let i = 0; i < 6; i++) {
        await select(language, device);
        const anchor = page.locator(selector).locator('a').nth(i);
        await anchor.scrollIntoViewIfNeeded();
        const thumb = anchor.locator('img');
        await thumb.evaluate(img => img.decode());
        const thumbSize = await thumb.evaluate(img => [img.naturalWidth, img.naturalHeight]);
        check(thumbSize[0] > 1000 && thumbSize[1] > 1000, 'Card image failed to load at its native size.');
        const href = await anchor.getAttribute('href');
        const targetURL = new URL(href, page.url());
        check(targetURL.protocol === 'file:', 'The full-size card must remain a local file.');
        const target = fileURLToPath(targetURL);
        const relative = path.relative(path.dirname(preview), target);
        check(!relative.startsWith('..') && !path.isAbsolute(relative), 'Image link escaped the local preview directory.');
        const data = fs.readFileSync(target);
        check(data.subarray(0, 8).equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10])), 'Full-size target is not PNG.');
        const pngSize = [data.readUInt32BE(16), data.readUInt32BE(20)];
        await Promise.all([page.waitForURL(targetURL.href), anchor.click()]);
        await page.waitForFunction(() => document.images.length === 1 && document.images[0].naturalWidth > 0);
        const openedSize = await page.locator('img').evaluate(img => [img.naturalWidth, img.naturalHeight]);
        check(JSON.stringify(openedSize) === JSON.stringify(thumbSize) && JSON.stringify(openedSize) === JSON.stringify(pngSize), 'Full-size navigation changed the image or its native dimensions.');
        report.full_size_links.push({ language, device, index: i + 1, file: relative.replaceAll('\\', '/'),
          pixels: openedSize, sha256: digest(target), status: 'PASS_ACTUAL_CLICK_AND_PNG_DECODE' });
        await page.goBack({ waitUntil: 'domcontentloaded' });
      }
    }
    await select('zh-Hans', 'iphone');
    check(digest(preview) === initialHTMLHash, 'Preview HTML changed during verification; rerun after rendering completes.');
    check(report.errors.length === 0, 'Browser JavaScript errors were observed.');
    check(report.external_requests_blocked.length === 0, 'The preview tried to access an external resource.');
    report.status = report.states.some(s => s.status.startsWith('EMPTY_')) ? 'PASS_WITH_DRAFT_DEVICE_GAPS' : 'PASS';
  } catch (error) {
    report.status = 'FAIL'; report.errors.push(error.stack || String(error)); process.exitCode = 1;
  } finally {
    if (context) await context.close();
    report.finished_at_utc = new Date().toISOString();
    fs.writeFileSync(path.join(output, 'browser-report.json'), JSON.stringify(report, null, 2) + '\n');
    console.log(JSON.stringify({ status: report.status, states: report.states,
      full_size_links_checked: report.full_size_links.length, errors: report.errors,
      report: path.join(output, 'browser-report.json') }, null, 2));
  }
})();
