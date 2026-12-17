const session = require('./lib.js');
const http = require('http');
let g;
(async () => {
  g = await session(process.env.GAME_URL || 'http://localhost:8099/index.html');
  http.createServer(async (req, res) => {
    const u = new URL(req.url, 'http://x');
    const q = Object.fromEntries(u.searchParams);
    try {
      const c = u.pathname.slice(1);
      if (c === 'tap') await g.tap(+q.x, +q.y);
      else if (c === 'drag') await g.drag(+q.x1, +q.y1, +q.x2, +q.y2);
      else if (c === 'wait') await g.wait(+q.ms);
      else if (c === 'key') { await g.p.keyboard.down(q.k); await g.wait(120); await g.p.keyboard.up(q.k); }
      else if (c === 'shot') await g.shot(q.n);
      else if (c === 'reload') { await g.p.reload(); await g.wait(6000); }
      else if (c === 'errs') { res.end(g.errs.join('\n') + '\n'); return; }
      else if (c === 'quit') { res.end('bye'); await g.close(); process.exit(0); }
      res.end('ok\n');
    } catch (e) { res.end('ERR ' + e + '\n'); }
  }).listen(9300);
  console.log('ready');
})();
