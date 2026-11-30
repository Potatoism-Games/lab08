// 미대 탈출 프로토타입 - 게임 규칙 (브라우저와 Node 공용)
(function (root) {
  const DX = [0, 1, 0, -1];
  const DY = [-1, 0, 1, 0];
  const DRY = { Y: 4, R: 8, B: 2 };
  const VISION = { aide: 3, guard: 3, lost: 2, track: 1 };
  const POOLS = 'YRB';

  function parseLevel(def) {
    const h = def.map.length, w = def.map[0].length;
    const tiles = [];
    let start = null; const statues = [];
    for (let y = 0; y < h; y++) {
      const row = [];
      for (let x = 0; x < w; x++) {
        let ch = def.map[y][x];
        if (ch === 'S') { start = [x, y]; ch = '.'; }
        if (ch === 'O') { statues.push([x, y]); ch = '.'; }
        row.push(ch);
      }
      tiles.push(row);
    }
    return { def, w, h, tiles, start, statues };
  }

  function createState(level) {
    const L = level;
    const guards = L.def.guards.map((g) => {
      if (g.type === 'aide') {
        const path = g.path;
        let facing = g.facing;
        if (facing === undefined) facing = dirTo(path[0], path[1]);
        return { type: 'aide', x: path[0][0], y: path[0][1], facing, mode: 'patrol', idx: 0, stepDir: 1, last: -1, blind: 0 };
      }
      return { type: 'guard', x: g.x, y: g.y, facing: g.facing, mode: 'rotate', blind: 0 };
    });
    return {
      turn: 0,
      px: L.start[0], py: L.start[1],
      color: L.def.startColor === undefined ? 'Y' : L.def.startColor,
      statues: L.statues.map((s) => s.slice()),
      guards,
      paint: {},
      art: [{ x: L.start[0], y: L.start[1], c: null, t: -1, d: 0 }],
      tubes: L.def.tubes || 0,
      status: 'play',
      moves: 0,
      lastGuardTrigger: null,
    };
  }

  function dirTo(a, b) {
    for (let d = 0; d < 4; d++) if (a[0] + DX[d] === b[0] && a[1] + DY[d] === b[1]) return d;
    return 2;
  }

  function clone(s) {
    const p = {};
    for (const k in s.paint) p[k] = s.paint[k];
    return {
      turn: s.turn, px: s.px, py: s.py, color: s.color,
      statues: s.statues.map((a) => a.slice()),
      guards: s.guards.map((g) => Object.assign({}, g)),
      paint: p, art: s.art, status: s.status, moves: s.moves, tubes: s.tubes,
    };
  }

  const tileAt = (L, x, y) => (x < 0 || y < 0 || x >= L.w || y >= L.h) ? '#' : L.tiles[y][x];
  const statueAt = (s, x, y) => s.statues.findIndex((a) => a[0] === x && a[1] === y);
  const guardAt = (s, x, y, except) => s.guards.findIndex((g, i) => i !== except && g.x === x && g.y === y);
  const isWet = (s, k) => { const p = s.paint[k]; return !!p && s.turn < p.d; };

  function visionTiles(L, s, g) {
    if (g.blind > 0) return [];
    const r = g.mode === 'lost' ? VISION.lost : g.mode === 'track' ? VISION.track : (g.type === 'guard' ? VISION.guard : VISION.aide);
    const out = [];
    let x = g.x, y = g.y;
    for (let i = 0; i < r; i++) {
      x += DX[g.facing]; y += DY[g.facing];
      if (tileAt(L, x, y) === '#' || statueAt(s, x, y) >= 0) break;
      out.push([x, y]);
    }
    return out;
  }

  function seenBy(L, s) {
    for (let i = 0; i < s.guards.length; i++) {
      const g = s.guards[i];
      if (g.x === s.px && g.y === s.py) return i;
      for (const t of visionTiles(L, s, g)) if (t[0] === s.px && t[1] === s.py) return i;
    }
    return -1;
  }

  function passableForGuard(L, s, x, y, gi) {
    const t = tileAt(L, x, y);
    if (t === '#') return false;
    if (statueAt(s, x, y) >= 0) return false;
    if (guardAt(s, x, y, gi) >= 0) return false;
    return true;
  }

  function bestTrail(L, s, g, gi) {
    let best = null;
    for (let d = 0; d < 4; d++) {
      const nx = g.x + DX[d], ny = g.y + DY[d];
      const k = nx + ',' + ny;
      if (!isWet(s, k)) continue;
      const p = s.paint[k];
      if (p.t <= g.last) continue;
      if (!passableForGuard(L, s, nx, ny, gi)) continue;
      if (!best || p.t > best.t) best = { d, nx, ny, t: p.t };
    }
    return best;
  }

  function aideAct(L, s, g, gi) {
    if (g.mode === 'patrol' || g.mode === 'lost') {
      // 1) 자기 칸의 젖은 발자국
      const own = g.x + ',' + g.y;
      if (isWet(s, own) && s.paint[own].t > g.last) {
        g.mode = 'track'; g.last = s.paint[own].t; s.lastGuardTrigger = gi;
      } else {
        // 2) 시야 안의 가장 가까운 젖은 발자국
        for (const [vx, vy] of visionTiles(L, s, g)) {
          const k = vx + ',' + vy;
          if (isWet(s, k) && s.paint[k].t > g.last) {
            g.mode = 'approach'; g.tx = vx; g.ty = vy; s.lastGuardTrigger = gi;
            break;
          }
        }
      }
    }
    if (g.mode === 'approach') {
      const nx = g.x + DX[g.facing], ny = g.y + DY[g.facing];
      if (!passableForGuard(L, s, nx, ny, gi)) { g.mode = 'lost'; g.facing = (g.facing + 1) % 4; return; }
      g.x = nx; g.y = ny;
      if (nx === g.tx && ny === g.ty) {
        const p = s.paint[nx + ',' + ny];
        g.mode = 'track'; g.last = p ? p.t : g.last;
      }
      return;
    }
    if (g.mode === 'track') {
      const b = bestTrail(L, s, g, gi);
      if (b) { g.facing = b.d; g.x = b.nx; g.y = b.ny; g.last = b.t; return; }
      g.mode = 'lost';
      g.facing = (g.facing + 1) % 4;
      return;
    }
    if (g.mode === 'lost') { g.facing = (g.facing + 1) % 4; return; }
    // patrol
    const path = L.def.guards[gi].path;
    if (path.length < 2) return;
    let ni = g.idx + g.stepDir;
    if (ni < 0 || ni >= path.length) { g.stepDir = -g.stepDir; ni = g.idx + g.stepDir; }
    const [tx, ty] = path[ni];
    if (!passableForGuard(L, s, tx, ty, gi)) {
      g.stepDir = -g.stepDir;
      const bi = g.idx + g.stepDir;
      if (bi >= 0 && bi < path.length) g.facing = dirTo(path[g.idx], path[bi]);
      return;
    }
    g.x = tx; g.y = ty; g.idx = ni;
    let nn = ni + g.stepDir;
    if (nn < 0 || nn >= path.length) nn = ni - g.stepDir;
    g.facing = dirTo(path[ni], path[nn]);
  }

  // action: 0 up, 1 right, 2 down, 3 left, 4 wait. Returns new state or null if invalid.
  function step(L, s, a, keepArt) {
    if (s.status !== 'play') return null;
    const n = clone(s);
    n.lastGuardTrigger = null;
    if (a >= 5 && a <= 8) {
      const d = a - 5;
      if (n.tubes <= 0) return null;
      let lx = n.px, ly = n.py, hit = -1;
      for (let i = 0; i < 3; i++) {
        const tx = lx + DX[d], ty = ly + DY[d];
        if (tileAt(L, tx, ty) === '#' || statueAt(n, tx, ty) >= 0) break;
        lx = tx; ly = ty;
        const gi = guardAt(n, tx, ty, -1);
        if (gi >= 0) { hit = gi; break; }
      }
      if (lx === n.px && ly === n.py) return null;
      n.tubes--;
      // 착지 칸 + 상하좌우로 물감이 퍼짐 (벽·석고상·웅덩이·세면대·던진 사람 칸 제외)
      const tiles = [[lx, ly, true]];
      for (let k = 0; k < 4; k++) {
        const sx = lx + DX[k], sy = ly + DY[k];
        const st = tileAt(L, sx, sy);
        if (st === '#' || 'YRBW'.includes(st) || statueAt(n, sx, sy) >= 0) continue;
        if (sx === n.px && sy === n.py) continue;
        tiles.push([sx, sy, false]);
      }
      const blinded = [];
      for (const [sx, sy, main] of tiles) {
        n.paint[sx + ',' + sy] = { c: 'R', t: n.turn, d: n.turn + DRY.R };
        if (keepArt) n.art = n.art.concat([{ x: sx, y: sy, c: 'R', t: n.turn, d, splat: true, small: !main }]);
        const gi = guardAt(n, sx, sy, -1);
        if (gi >= 0) { n.guards[gi] = Object.assign({}, n.guards[gi], { blind: 2 }); blinded.push(gi); }
      }
      if (hit < 0 && blinded.length) hit = blinded[0];
      n.lastSplash = tiles.map((t) => [t[0], t[1]]);
      n.lastThrow = { from: [n.px, n.py], to: [lx, ly], hit };
    } else if (a < 4) {
      const nx = n.px + DX[a], ny = n.py + DY[a];
      if (tileAt(L, nx, ny) === '#') return null;
      const si = statueAt(n, nx, ny);
      if (si >= 0) {
        const bx = nx + DX[a], by = ny + DY[a];
        const bt = tileAt(L, bx, by);
        if (bt !== '.' || statueAt(n, bx, by) >= 0 || guardAt(n, bx, by, -1) >= 0) return null;
        n.statues[si] = [bx, by];
      }
      n.px = nx; n.py = ny;
      const t = tileAt(L, nx, ny);
      if (POOLS.includes(t)) n.color = t;
      else if (t === 'W') n.color = null;
      if (n.color && !POOLS.includes(t) && t !== 'W') {
        const k = nx + ',' + ny;
        n.paint[k] = { c: n.color, t: n.turn, d: n.turn + DRY[n.color] };
        if (keepArt) n.art = n.art.concat([{ x: nx, y: ny, c: n.color, t: n.turn, d: a }]);
      } else if (keepArt) n.art = n.art.concat([{ x: nx, y: ny, c: null, t: n.turn, d: a }]);
    }
    n.moves++;
    let who = seenBy(L, n);
    if (who >= 0) { n.status = 'caught'; n.caughtBy = who; return n; }
    if (tileAt(L, n.px, n.py) === 'E') { n.status = 'win'; return n; }
    for (let i = 0; i < n.guards.length; i++) {
      const g = n.guards[i];
      if (g.blind > 0) { g.blind--; continue; }
      if (g.type === 'aide') aideAct(L, n, g, i);
      else g.facing = (g.facing + 1) % 4;
    }
    n.turn++;
    who = seenBy(L, n);
    if (who >= 0) { n.status = 'caught'; n.caughtBy = who; }
    return n;
  }

  function stateKey(s) {
    const parts = [s.px, s.py, s.color || '-', s.tubes];
    parts.push(s.statues.map((a) => a.join(':')).sort().join('|'));
    for (const g of s.guards) {
      parts.push([g.x, g.y, g.facing, g.mode, g.idx, g.stepDir, g.last >= 0 ? g.last - s.turn : 'n', g.mode === 'approach' ? g.tx + '.' + g.ty : '', g.blind].join(':'));
    }
    const wet = [];
    for (const k in s.paint) {
      const p = s.paint[k];
      if (s.turn < p.d) wet.push(k + ':' + (p.t - s.turn) + ':' + (p.d - s.turn));
    }
    wet.sort();
    parts.push(wet.join('|'));
    return parts.join(';');
  }

  // BFS solver: returns array of actions or null
  function solve(L, maxDepth, maxStates) {
    maxDepth = maxDepth || 80; maxStates = maxStates || 3000000;
    const s0 = createState(L);
    const seen = new Map();
    seen.set(stateKey(s0), null);
    let frontier = [{ s: s0, key: stateKey(s0) }];
    const parent = new Map();
    for (let depth = 0; depth < maxDepth; depth++) {
      const next = [];
      for (const node of frontier) {
        const nAct = node.s.tubes > 0 ? 9 : 5;
        for (let a = 0; a < nAct; a++) {
          const ns = step(L, node.s, a, false);
          if (!ns || ns.status === 'caught') continue;
          const k = stateKey(ns);
          if (ns.status === 'win') {
            const actions = [a];
            let cur = node.key;
            while (parent.has(cur)) { const p = parent.get(cur); actions.push(p.a); cur = p.k; }
            return actions.reverse();
          }
          if (seen.has(k)) continue;
          seen.set(k, true);
          parent.set(k, { k: node.key, a });
          next.push({ s: ns, key: k });
          if (seen.size > maxStates) return { overflow: true, depth };
        }
      }
      if (!next.length) return null;
      frontier = next;
    }
    return { overflow: true, depth: maxDepth };
  }

  const api = { DX, DY, DRY, VISION, parseLevel, createState, step, visionTiles, isWet, tileAt, statueAt, solve, stateKey };
  if (typeof module !== 'undefined' && module.exports) module.exports = api;
  else root.Game = api;
})(this);
