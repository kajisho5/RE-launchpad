// design/out/*.html を画像にする。使い方: node design/shot.js [倍率] [名前…]（名前を省くと g1 g2 g3）
const { chromium } = require('playwright');
const path = require('path');

(async () => {
  const scale = Number(process.argv[2] || 2);
  const suffix = scale === 2 ? '' : `-${scale}x`;
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1100, height: 900 }, deviceScaleFactor: scale });
  const names = process.argv.slice(3);
  for (const k of names.length ? names : ['g1', 'g2', 'g3']) {
    await page.goto('file://' + path.join(__dirname, 'out', `${k}.html`));
    await page.screenshot({ path: path.join(__dirname, 'out', `${k}${suffix}.png`), fullPage: true });
  }
  await browser.close();
})();
