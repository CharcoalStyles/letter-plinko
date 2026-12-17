const { chromium } = require('playwright');
module.exports = async function session(url) {
  const b = await chromium.launch({args:['--use-gl=swiftshader','--enable-unsafe-swiftshader']});
  const p = await b.newPage({ viewport: { width: 540, height: 1020 } });
  const errs = [];
  p.on('pageerror', e => errs.push('PAGEERROR ' + String(e)));
  p.on('console', m => { if (m.type()==='error') errs.push('CONSOLE ' + m.text()); });
  await p.goto(url);
  await p.waitForTimeout(6000);
  const box = await p.locator('canvas').first().boundingBox();
  const s = box.width / 540;
  const at = (x, y) => [box.x + x * s, box.y + y * s];
  const api = {
    p, errs, box,
    async tap(x, y, hold = 250) { const [a, c] = at(x, y); await p.mouse.move(a - 3, c); await p.waitForTimeout(150); await p.mouse.move(a, c); await p.waitForTimeout(350); await p.mouse.down(); await p.waitForTimeout(hold); await p.mouse.up(); await p.waitForTimeout(120); },
    async drag(x1, y1, x2, y2) { let [a, c] = at(x1, y1); await p.mouse.move(a, c); await p.mouse.down(); for (let i=1;i<=10;i++){ const [d,e]=at(x1+(x2-x1)*i/10, y1+(y2-y1)*i/10); await p.mouse.move(d,e); await p.waitForTimeout(30);} await p.mouse.up(); await p.waitForTimeout(100); },
    async shot(name) { await p.screenshot({ path: (process.env.SHOTS || '/tmp') + '/' + name + '.png', clip: box }); },
    wait: ms => p.waitForTimeout(ms),
    close: () => b.close(),
  };
  return api;
};
