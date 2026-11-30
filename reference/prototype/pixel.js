// 픽셀 아트 렌더러 (16x16 스프라이트를 캐시해 확대해서 그림)
(function (root) {
  const N = 16;
  const cache = new Map();
  const pad = (rows) => rows.map((r) => (r + '................').slice(0, N));

  const SPR = {
    player: pad([
      '................',
      '.....kkkkkk.....',
      '....kbbbbbbk....',
      '...kbbbbbbbbk...',
      '...kkkkkkkkkk...',
      '....khsssshk....',
      '....ksessesk....',
      '....ksssssk.....',
      '.....ksmmsk.....',
      '......kkkk......',
      '....kccccccck...',
      '...kccaccccack..',
      '...kcccccccck...',
      '....kcck.kcck...',
      '....kppk.kppk...',
      '....kkk...kkk...',
    ]),
    body: pad([
      '................',
      '.....kkkkkk.....',
      '....khhhhhhk....',
      '...khhhhhhhhk...',
      '...khssssssk....',
      '...kssssssssk...',
      '...kssssssssk...',
      '....ksssssk.....',
      '.....kkkkk......',
      '...kuuuuuuuuk...',
      '..kuuuuuuuuuuk..',
      '..kuuuwuuwuuuk..',
      '..kuuuuuuuuuuk..',
      '...kuuk..kuuk...',
      '...kddk..kddk...',
      '...kkk....kkk...',
    ]),
    cap: pad([
      '................',
      '....kkkkkkkk....',
      '...kuuuuyuuuk...',
      '..kuuuuuuuuuuk..',
      '..kkkkkkkkkkkk..',
    ]),
    statue: pad([
      '................',
      '......gggg......',
      '.....gwwwwg.....',
      '....gwwwwwwg....',
      '....gwwlwwlg....',
      '....gwwwwwwg....',
      '.....gwwwwg.....',
      '......gwwg......',
      '....ggwwwwgg....',
      '...gwwwwwwwwg...',
      '..gwwwwwwwwwwg..',
      '..gwwwwwwwwwwg..',
      '...gggggggggg...',
      '...gllllllllg...',
      '...gggggggggg...',
      '................',
    ]),
    door: pad([
      '................',
      '..kkkkkkkkkkkk..',
      '..kffffffffffk..',
      '..kfggggggggfk..',
      '..kfgllllllgfk..',
      '..kfgllllllgfk..',
      '..kfggggggggfk..',
      '..kfggggggggfk..',
      '..kfgggggggyfk..',
      '..kfggggggggfk..',
      '..kfggggggggfk..',
      '..kfgllllllgfk..',
      '..kfgllllllgfk..',
      '..kfggggggggfk..',
      '..kffffffffffk..',
      '..kkkkkkkkkkkk..',
    ]),
    foot: pad([
      '................',
      '................',
      '....pp..........',
      '...pppp.........',
      '...pppp...pp....',
      '...pppp..pppp...',
      '....pp...pppp...',
      '.........pppp...',
      '....pp....pp....',
      '...pppp.........',
      '...pppp...pp....',
      '....pp...pppp...',
      '.........pppp...',
      '..........pp....',
      '................',
      '................',
    ]),
  };

  function rotate(rows, times) {
    let r = rows;
    for (let t = 0; t < times; t++) {
      const out = [];
      for (let x = 0; x < N; x++) { let line = ''; for (let y = N - 1; y >= 0; y--) line += r[y][x]; out.push(line); }
      r = out;
    }
    return r;
  }

  function sprite(key, rows, pal) {
    const ck = key + '|' + JSON.stringify(pal);
    if (cache.has(ck)) return cache.get(ck);
    const cv = document.createElement('canvas'); cv.width = N; cv.height = N;
    const c = cv.getContext('2d');
    rows.forEach((row, y) => { for (let x = 0; x < N; x++) { const ch = row[x]; if (ch !== '.' && pal[ch]) { c.fillStyle = pal[ch]; c.fillRect(x, y, 1, 1); } } });
    cache.set(ck, cv);
    return cv;
  }

  function procedural(key, fn) {
    if (cache.has(key)) return cache.get(key);
    const cv = document.createElement('canvas'); cv.width = N; cv.height = N;
    fn(cv.getContext('2d'));
    cache.set(key, cv);
    return cv;
  }

  function blit(c, img, x, y, S, alpha) {
    c.save(); c.imageSmoothingEnabled = false; if (alpha !== undefined) c.globalAlpha = alpha;
    c.drawImage(img, Math.round(x), Math.round(y), Math.ceil(S), Math.ceil(S)); c.restore();
  }

  const P = {
    floor(c, x, y, S, col, dark) {
      blit(c, procedural('floor' + col + ((x * 7 + y * 3) % 4), (g) => {
        g.fillStyle = col; g.fillRect(0, 0, N, N);
        g.fillStyle = dark;
        const seed = (x * 7 + y * 3) % 4;
        for (let i = 0; i < 6; i++) g.fillRect((i * 5 + seed * 3) % 15, (i * 7 + seed * 5) % 15, 1, 1);
        g.fillRect(0, 15, 16, 1); g.fillRect(15, 0, 1, 16);
      }), x * S, y * S, S);
    },
    wall(c, x, y, S, col, line) {
      blit(c, procedural('wall' + col + line + ((x + y) % 2), (g) => {
        g.fillStyle = col; g.fillRect(0, 0, N, N);
        g.fillStyle = line;
        for (let r = 0; r < 4; r++) {
          g.fillRect(0, r * 4 + 3, N, 1);
          const off = (r + x + y) % 2 ? 4 : 0;
          g.fillRect((off + 0) % N, r * 4, 1, 3); g.fillRect((off + 8) % N, r * 4, 1, 3);
        }
      }), x * S, y * S, S);
    },
    pool(c, x, y, S, col, t) {
      blit(c, procedural('pool' + col + (Math.floor(t / 400) % 2), (g) => {
        const wob = Math.floor(t / 400) % 2;
        g.fillStyle = col;
        for (let yy = 0; yy < N; yy++) for (let xx = 0; xx < N; xx++) {
          const dx = (xx - 7.5) / (6.5 + wob * 0.5), dy = (yy - 8) / (5 - wob * 0.4);
          if (dx * dx + dy * dy < 1) g.fillRect(xx, yy, 1, 1);
        }
        g.fillStyle = 'rgba(255,255,255,.7)'; g.fillRect(5, 5, 3, 1); g.fillRect(4, 6, 2, 1);
        g.fillStyle = 'rgba(0,0,0,.18)';
        for (let xx = 3; xx < 13; xx++) g.fillRect(xx, 12, 1, 1);
      }), x * S, y * S, S);
    },
    wash(c, x, y, S, bg, blue) {
      blit(c, procedural('wash' + bg + blue, (g) => {
        g.fillStyle = bg; g.fillRect(1, 1, 14, 14);
        g.fillStyle = blue;
        const drop = ['.......b........', '......bbb.......', '.....bbbbb......', '....bbbbbbb.....', '....bbwbbbb.....', '....bwbbbbb.....', '.....bbbbb......', '......bbb.......'];
        drop.forEach((r, yy) => { for (let xx = 0; xx < 16; xx++) if (r[xx] === 'b') g.fillRect(xx, yy + 4, 1, 1); });
        g.fillStyle = '#fff'; g.fillRect(5, 8, 1, 2);
      }), x * S, y * S, S);
    },
    door(c, x, y, S) { blit(c, sprite('door', SPR.door, { k: '#1d2b23', f: '#7a5a3a', g: '#3d7d58', l: '#55a077', y: '#f2c230' }), x * S, y * S, S); },
    foot(c, cx, cy, S, dir, col, alpha, scale) {
      const rot = [0, 1, 2, 3][dir] || 0;
      const img = sprite('foot' + rot, rotate(SPR.foot, rot), { p: col });
      const s = S * (scale || 1);
      blit(c, img, cx - s / 2, cy - s / 2, s, alpha);
    },
    splat(c, cx, cy, S, col, alpha, scale) {
      const img = procedural('splat' + col, (g) => {
        g.fillStyle = col;
        for (let yy = 0; yy < N; yy++) for (let xx = 0; xx < N; xx++) {
          const dx = xx - 7.5, dy = yy - 7.5, d = Math.sqrt(dx * dx + dy * dy);
          const ang = Math.atan2(dy, dx);
          const rr = 4.2 + 2.2 * Math.max(0, Math.sin(ang * 5 + 1)) + 1.2 * Math.max(0, Math.cos(ang * 3));
          if (d < rr) g.fillRect(xx, yy, 1, 1);
        }
        [[1, 2], [14, 4], [2, 13], [13, 13], [8, 0]].forEach(([a, b]) => g.fillRect(a, b, 1, 1));
        g.fillStyle = 'rgba(255,255,255,.6)'; g.fillRect(6, 5, 2, 1);
      });
      const s = S * (scale || 1);
      blit(c, img, cx - s / 2, cy - s / 2, s, alpha);
    },
    sight(c, x, y, S, col) {
      c.save(); c.fillStyle = col;
      const p = S / 8;
      for (let yy = 0; yy < 8; yy++) for (let xx = 0; xx < 8; xx++) if ((xx + yy) % 2 === 0) c.fillRect(Math.round(x * S + xx * p), Math.round(y * S + yy * p), Math.ceil(p), Math.ceil(p));
      c.restore();
    },
    statue(c, cx, cy, S) { blit(c, sprite('statue', SPR.statue, { g: '#6f6a62', w: '#f3f1ea', l: '#cfcac0' }), cx - S / 2, cy - S / 2, S); },
    person(c, cx, cy, S, kind, facing, blind) {
      const pal = kind === 'aide'
        ? { k: '#1d1d1b', h: '#5a3b26', s: '#f0c8a0', u: '#4f8a68', w: '#e8efe9', d: '#2b2b2b' }
        : { k: '#1d1d1b', h: '#2b2b2b', s: '#e9bd93', u: '#2f4559', w: '#f2c230', d: '#1b1b1b', y: '#f2c230' };
      const x0 = cx - S / 2, y0 = cy - S / 2;
      blit(c, sprite('body' + kind, SPR.body, pal), x0, y0, S);
      if (kind === 'guard') blit(c, sprite('cap', SPR.cap, pal), x0, y0, S);
      const px = S / N;
      const eyes = facing === 2 ? [[5, 6], [9, 6]] : facing === 1 ? [[8, 6], [10, 6]] : facing === 3 ? [[4, 6], [6, 6]] : [];
      if (facing === 0) { c.fillStyle = pal.h; c.fillRect(Math.round(x0 + 4 * px), Math.round(y0 + 4 * px), Math.ceil(8 * px), Math.ceil(3 * px)); }
      c.fillStyle = '#111';
      for (const [ex, ey] of eyes) c.fillRect(Math.round(x0 + ex * px), Math.round(y0 + ey * px), Math.ceil(px), Math.ceil(px * 2));
      if (blind) {
        c.fillStyle = '#e0453b';
        c.fillRect(Math.round(x0 + 3 * px), Math.round(y0 + 5 * px), Math.ceil(10 * px), Math.ceil(3 * px));
        c.fillRect(Math.round(x0 + 5 * px), Math.round(y0 + 8 * px), Math.ceil(px), Math.ceil(px * 2));
        c.fillRect(Math.round(x0 + 10 * px), Math.round(y0 + 8 * px), Math.ceil(px), Math.ceil(px * 3));
      }
    },
    player(c, cx, cy, S, shoe) {
      blit(c, sprite('player', SPR.player, { k: '#1d1d1b', b: '#2a2522', h: '#3b2a1e', s: '#f0c8a0', e: '#111', m: '#c0614f', c: '#f4f1ea', a: '#efbd25', p: shoe }), cx - S / 2, cy - S / 2, S);
    },
  };
  root.PixelArt = P;
})(this);
