// Turns a guide HTML file into a one-page A4 PDF and says whether it fits.
// Usage: node render.mjs guide.html Guide.pdf [preview.png]
// Needs Playwright (npm i -D playwright && npx playwright install chromium) OR Google Chrome.
import { pathToFileURL } from 'node:url';
import { execFileSync } from 'node:child_process';
import path from 'node:path';

const [html, pdf, png] = process.argv.slice(2);
if (!html || !pdf) { console.error('Usage: node render.mjs guide.html Guide.pdf [preview.png]'); process.exit(2); }
const url = pathToFileURL(path.resolve(html)).href;

let chromium;
try { ({ chromium } = await import('playwright')); } catch {}

if (chromium) {
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 794, height: 1123 } });
  await p.goto(url); await p.waitForTimeout(1500);           // let the web fonts load
  await p.emulateMedia({ media: 'print' });                   // measure the printed layout, not the screen
  const m = await p.evaluate(() => {
    const pg = document.querySelector('.page'), top = pg.getBoundingClientRect().top;
    let bottom = 0; pg.querySelectorAll('*').forEach(e => { bottom = Math.max(bottom, e.getBoundingClientRect().bottom); });
    return { need: Math.max(pg.scrollHeight, Math.ceil(bottom - top)), have: pg.clientHeight };
  });
  await p.pdf({ path: pdf, format: 'A4', printBackground: true });
  if (png) await p.screenshot({ path: png });
  await b.close();
  if (m.need > m.have) { console.log(`TOO LONG by ${m.need - m.have}px (about ${Math.round((m.need - m.have) / 3.78)} mm). Shorten text or tighten spacing, then run again.`); process.exit(1); }
  console.log(`OK: fits on one A4 page. Saved ${pdf}`);
} else {
  // No Playwright: print with Chrome. It cannot measure, so open the PDF and check it has one page.
  const chrome = process.env.CHROME || (process.platform === 'win32' ? 'C:/Program Files/Google/Chrome/Application/chrome.exe'
    : process.platform === 'darwin' ? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' : 'google-chrome');
  execFileSync(chrome, ['--headless', '--disable-gpu', '--no-pdf-header-footer', `--print-to-pdf=${path.resolve(pdf)}`, url], { stdio: 'ignore' });
  console.log(`Saved ${pdf} with Chrome. Open it and check it is ONE page.`);
}
