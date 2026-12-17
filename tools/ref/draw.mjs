// Draws with the original JS Kid Pix in headless Chrome and saves the picture: the reference a Swift tool's drawing
// is compared with. Build the page first with tools/ref/build.sh. Run through the shared Chrome wrapper:
//   ~/projects/videos/tools/chrome.sh node tools/ref/draw.mjs steps.json out.png [width height]
// steps.json is a list of steps, done in order (x, y are canvas pixels, as the Swift check uses):
//   {"tool": "brush"}            a main toolbar button, by its id: pencil line square circle brush jumble flood
//                                eraser alphabet stamp truck undo
//   {"menu": "Bubbly"}           a button in the row of choices, by its name; add "right": true for a right click
//   {"color": 7}                 a colour from the palette (0-31)
//   {"key": "Shift", "down": true}   hold (or with false, let go) Shift, Alt, Control, Meta, Backquote, Space…
//   {"stroke": [[x, y], …]}      press, move through the points (a move every 6 px), let go
//   {"tap": [x, y]}              press and let go
//   {"wait": 500}                milliseconds
//   {"eval": "js…"}              anything else, run in the page
// The picture is the canvas's top-left width × height (default 1094 × 732, the iPad's canvas), on white.
import { readFileSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { puppeteer, CHROME } from '../../../videos/tools/chrome.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const [stepsFile, outFile, w = '1094', h = '732'] = process.argv.slice(2);
if (!stepsFile || !outFile) { console.error('usage: draw.mjs steps.json out.png [width height]'); process.exit(2); }
const steps = JSON.parse(readFileSync(stepsFile, 'utf8'));
const page_url = 'file://' + resolve(here, '../../.cache/kidpix-ref/index.html');
const started = Date.now();
const browser = await puppeteer.launch({ executablePath: CHROME, headless: true, args: ['--allow-file-access-from-files', '--autoplay-policy=no-user-gesture-required'] });
const timer = setTimeout(() => { console.error('draw.mjs: gave up after 120 s'); process.exit(1); }, 120000);
try {
  const page = await browser.newPage();
  await page.setViewport({ width: 2100, height: 1500 });
  page.on('pageerror', e => console.error('page error:', e.message));
  await page.goto(page_url, { waitUntil: 'load' });
  await page.evaluate(() => { localStorage.clear(); KiddoPaint.Display.clearAll(); KiddoPaint.Display.undoData = null; });
  const box = await (await page.$('#tmpCanvas')).boundingBox();
  const at = (x, y) => [box.x + 1 + x, box.y + 1 + y];
  for (const s of steps) {
    if (s.tool) await page.click('#' + s.tool);
    else if (s.menu) {
      const btn = await page.$(`#genericsubmenu button[title="${s.menu}"]`);
      if (!btn) throw new Error('no menu choice named ' + s.menu);
      await btn.click({ button: s.right ? 'right' : 'left' });
    } else if (s.color !== undefined) await page.click(`#colorselector button:nth-child(${s.color + 1})`);
    else if (s.key) await (s.down === false ? page.keyboard.up(s.key) : page.keyboard.down(s.key));
    else if (s.stroke) {
      const pts = s.stroke;
      await page.mouse.move(...at(...pts[0]));
      await page.mouse.down();
      for (let i = 1; i < pts.length; i++) {
        const [x0, y0] = pts[i - 1], [x1, y1] = pts[i];
        const n = Math.max(1, Math.floor(Math.hypot(x1 - x0, y1 - y0) / 6));
        for (let k = 1; k <= n; k++) await page.mouse.move(...at(Math.round(x0 + (x1 - x0) * k / n), Math.round(y0 + (y1 - y0) * k / n)));
      }
      await page.mouse.up();
    } else if (s.tap) { await page.mouse.move(...at(...s.tap)); await page.mouse.down(); await page.mouse.up(); }
    else if (s.wait) await new Promise(r => setTimeout(r, s.wait));
    else if (s.eval) await page.evaluate(s.eval);
  }
  await page.mouse.move(5, 5); // off the canvas, so no hover preview is left in the picture
  await page.screenshot({ path: outFile, clip: { x: box.x + 1, y: box.y + 1, width: +w, height: +h } });
  console.log(`draw.mjs: ${outFile} (${((Date.now() - started) / 1000).toFixed(1)} s)`);
} finally {
  clearTimeout(timer);
  await browser.close();
}
