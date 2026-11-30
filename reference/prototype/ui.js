{
const G = window.Game;
const LV = window.LEVELS;
const PAR = [22, 11, 5, 22, 13, 16];
const PA = window.PixelArt;
const NAMES = { Y: '노랑', R: '빨강', B: '파랑' };
const $ = (id) => document.getElementById(id);
const canvas = $('board'), ctx = canvas.getContext('2d');
const artCanvas = $('art'), actx = artCanvas.getContext('2d');
const REDUCE = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
let li = 0, L = null, hist = [], cur = null, toastTimer = null, aiming = false;
let best = {}, soundOn = true, artStyle = 'sketch';
try { best = JSON.parse(localStorage.getItem('mdt-best') || '{}'); soundOn = localStorage.getItem('mdt-sound') !== 'off'; artStyle = localStorage.getItem('mdt-style') === 'pixel' ? 'pixel' : 'sketch'; } catch (e) { best = {}; }

const probe = document.createElement('span'); probe.style.display = 'none'; document.body.appendChild(probe);
let colorCache = {};
function css(name) {
  if (colorCache[name]) return colorCache[name];
  probe.style.color = ''; probe.style.color = `var(${name})`;
  return (colorCache[name] = getComputedStyle(probe).color);
}
function paintColor(c) { return c === 'Y' ? css('--yellow') : c === 'R' ? css('--red') : css('--blue'); }
const clamp01 = (v) => Math.max(0, Math.min(1, v));
const easeOut = (t) => 1 - Math.pow(1 - t, 3);
const now = () => performance.now();

/* ---------- sound (Web Audio, 합성음) ---------- */
let AC = null;
function audio() {
  if (!soundOn) return null;
  try { if (!AC) AC = new (window.AudioContext || window.webkitAudioContext)(); if (AC.state === 'suspended') AC.resume(); } catch (e) { AC = null; }
  return AC;
}
function tone(freq, dur, type, vol, slide, delay) {
  const a = audio(); if (!a) return;
  const t = a.currentTime + (delay || 0);
  const o = a.createOscillator(), g = a.createGain();
  o.type = type || 'sine'; o.frequency.setValueAtTime(freq, t);
  if (slide) o.frequency.exponentialRampToValueAtTime(Math.max(40, freq + slide), t + dur);
  g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(vol || 0.1, t + 0.01);
  g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
  o.connect(g).connect(a.destination); o.start(t); o.stop(t + dur + 0.02);
}
function noise(dur, vol, freq, delay) {
  const a = audio(); if (!a) return;
  const t = a.currentTime + (delay || 0);
  const len = Math.floor(a.sampleRate * dur), buf = a.createBuffer(1, len, a.sampleRate), d = buf.getChannelData(0);
  for (let i = 0; i < len; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / len, 2);
  const src = a.createBufferSource(), f = a.createBiquadFilter(), g = a.createGain();
  src.buffer = buf; f.type = 'lowpass'; f.frequency.value = freq || 1200; g.gain.value = vol || 0.1;
  src.connect(f).connect(g).connect(a.destination); src.start(t);
}
const SFX = {
  step() { noise(0.06, 0.12, 1600); tone(180 + Math.random() * 60, 0.06, 'triangle', 0.05); },
  stamp() { noise(0.05, 0.1, 900, 0.03); tone(320, 0.07, 'sine', 0.05, -120, 0.03); },
  splash() { noise(0.32, 0.22, 900); tone(420, 0.2, 'sine', 0.06, -260); },
  wash() { noise(0.25, 0.12, 2600); tone(900, 0.08, 'sine', 0.06, 400, 0.1); },
  dry() { tone(1500 + Math.random() * 300, 0.04, 'sine', 0.025); },
  alert() { tone(880, 0.08, 'square', 0.05); tone(1320, 0.12, 'square', 0.05, 0, 0.08); },
  lost() { [523, 659, 784, 1047].forEach((f, i) => tone(f, 0.12, 'triangle', 0.08, 0, i * 0.07)); },
  whoosh() { noise(0.22, 0.08, 3200); },
  splat() { noise(0.22, 0.3, 700); tone(200, 0.18, 'sine', 0.1, -120); },
  caught() { tone(220, 0.4, 'sawtooth', 0.08, -120); noise(0.15, 0.08, 500); },
  bump() { tone(110, 0.07, 'sine', 0.1); },
  push() { noise(0.18, 0.12, 400); tone(90, 0.15, 'triangle', 0.08); },
  win() { [523, 659, 784, 1047, 1319].forEach((f, i) => tone(f, 0.16, 'triangle', 0.09, 0, i * 0.08)); },
  star(i) { tone(784 + i * 196, 0.14, 'triangle', 0.12); tone(1568 + i * 392, 0.1, 'sine', 0.05, 0, 0.03); },
  paint() { tone(500 + Math.random() * 400, 0.05, 'sine', 0.04); },
};

/* ---------- effects state ---------- */
let anim = null, particles = [], pops = [], shake = 0, flash = 0, projectile = null, stamp = null, badgePop = {}, raf = 0, lastFrame = 0;
function kick() { if (!raf) raf = requestAnimationFrame(frame); }
function later(ms, fn) { setTimeout(() => { fn(); kick(); }, REDUCE ? 0 : ms); }
function clearFx() { anim = null; particles = []; pops = []; shake = 0; flash = 0; projectile = null; stamp = null; badgePop = {}; }
function burst(x, y, col, n, speed, size, grav) {
  if (REDUCE) n = Math.ceil(n / 4);
  for (let i = 0; i < n; i++) {
    const a = Math.random() * Math.PI * 2, v = speed * (0.4 + Math.random() * 0.8);
    particles.push({ x, y, vx: Math.cos(a) * v, vy: Math.sin(a) * v - speed * 0.3, g: grav === undefined ? 900 : grav, life: 0, max: 0.35 + Math.random() * 0.35, r: size * (0.5 + Math.random() * 0.7), col });
  }
}
function pop(text, x, y, col, size, dur) { pops.push({ text, x, y, col, size, start: now(), dur: dur || 900 }); }
function center(x, y) { return [x * S + S / 2, y * S + S / 2]; }

function load(i) {
  li = i; L = G.parseLevel(LV[i]); aiming = false; document.body.classList.remove('aiming'); $('throw').classList.remove('on');
  cur = G.createState(L); hist = [cur]; clearFx();
  $('floor').textContent = LV[i].floor;
  $('room').textContent = LV[i].title;
  $('tip').textContent = LV[i].tip;
  $('par').textContent = PAR[i];
  hideOverlay();
  renderDots(); fit(); update();
}

function renderDots() {
  $('dots').innerHTML = LV.map((d, i) =>
    `<button class="dot${i === li ? ' on' : ''}" data-i="${i}" aria-label="${d.floor} ${d.title}">${i + 1}${best[i] ? '<span>' + '★'.repeat(best[i]) + '</span>' : ''}</button>`).join('');
}

function stars(moves) { const p = PAR[li]; return moves <= p ? 3 : moves <= Math.ceil(p * 1.5) ? 2 : 1; }

function setAim(on) {
  aiming = on && cur && cur.tubes > 0;
  $('throw').classList.toggle('on', aiming);
  document.body.classList.toggle('aiming', aiming);
  if (aiming) toast('던질 방향을 고르세요');
  kick();
}

function act(a) {
  if (!cur || cur.status !== 'play') return;
  if (aiming && a < 4) { a = a + 5; setAim(false); }
  else if (aiming && a === 4) { setAim(false); return; }
  const n = G.step(L, cur, a, true);
  if (!n) { nudge(); SFX.bump(); if (a >= 5) toast('거기로는 못 던져요'); return; }
  const prev = cur;
  hist.push(n); cur = n;
  const t = now();
  // finish any running animation instantly, then start the new one
  const gDelay = n.lastThrow && !REDUCE ? 320 : 0;
  anim = { start: t, dur: REDUCE ? 1 : 150, gDelay, prev, next: n };
  const moved = prev.px !== n.px || prev.py !== n.py;
  const [cx, cy] = center(n.px, n.py);
  const tile = G.tileAt(L, n.px, n.py);

  if (moved) {
    SFX.step();
    const pushed = prev.statues.some((s, i) => s[0] !== n.statues[i][0] || s[1] !== n.statues[i][1]);
    if (pushed) { SFX.push(); shake = Math.max(shake, 3); later(120, () => { const s = n.statues.find((s2, i) => s2[0] !== prev.statues[i][0] || s2[1] !== prev.statues[i][1]); if (s) { const [sx, sy] = center(s[0], s[1]); burst(sx, sy + S * 0.3, css('--ink-soft'), 10, 120, S * 0.05, 300); } }); }
    if ('YRB'.includes(tile)) {
      later(120, () => { burst(cx, cy, paintColor(tile), 22, 260, S * 0.09); SFX.splash(); pop('첨벙!', cx, cy - S * 0.5, paintColor(tile), S * 0.42); shake = Math.max(shake, 4); });
    } else if (tile === 'W') {
      later(120, () => { burst(cx, cy, css('--blue'), 16, 200, S * 0.06, 200); SFX.wash(); pop('뽀득', cx, cy - S * 0.5, css('--blue'), S * 0.36); });
    } else if (n.color) {
      stamp = { key: n.px + ',' + n.py, start: t + 110 };
      later(110, () => { burst(cx, cy + S * 0.1, paintColor(n.color), 7, 140, S * 0.045); SFX.stamp(); });
    }
  }
  // drying puffs
  for (const k in prev.paint) {
    const p = prev.paint[k];
    if (prev.turn < p.d && !(n.turn < p.d) && n.paint[k] === p) {
      const [x, y] = k.split(',').map(Number); const [px, py] = center(x, y);
      later(170, () => { burst(px, py, css('--ink-soft'), 5, 60, S * 0.04, -80); SFX.dry(); });
    }
  }
  // throw
  if (n.lastThrow) {
    const lt = n.lastThrow;
    projectile = { from: center(lt.from[0], lt.from[1]), to: center(lt.to[0], lt.to[1]), start: t, dur: REDUCE ? 1 : 300, hit: lt.hit, keys: (n.lastSplash || [lt.to]).map((q) => q.join(',')) };
    SFX.whoosh();
    later(300, () => {
      const [tx, ty] = projectile ? projectile.to : center(lt.to[0], lt.to[1]);
      projectile = null;
      burst(tx, ty, css('--red'), 34, 360, S * 0.1); SFX.splat(); shake = Math.max(shake, 9);
      (n.lastSplash || []).slice(1).forEach(([qx, qy]) => { const [bx2, by2] = center(qx, qy); burst(bx2, by2, css('--red'), 10, 200, S * 0.07); });
      pop(lt.hit >= 0 ? '철퍽! 명중' : '철퍽!', tx, ty - S * 0.55, css('--red'), S * 0.48, 1000);
    });
  }
  // guard events
  n.guards.forEach((g, i) => {
    const pg = prev.guards[i];
    if (g.type !== 'aide' || pg.mode === g.mode) return;
    const [gx, gy] = center(g.x, g.y);
    if (g.mode === 'approach' || (g.mode === 'track' && pg.mode === 'patrol')) {
      badgePop[i] = t + 150 + gDelay;
      later(150 + gDelay, () => { SFX.alert(); pop('발견!', gx, gy - S * 0.75, css('--red'), S * 0.4); shake = Math.max(shake, 3); });
    } else if (g.mode === 'lost') {
      badgePop[i] = t + 150 + gDelay;
      later(160 + gDelay, () => { SFX.lost(); pop('따돌림!', gx, gy - S * 0.8, css('--exit'), S * 0.55, 1300); burst(gx, gy - S * 0.4, css('--yellow'), 18, 220, S * 0.06, 400); });
    }
  });
  if (prev.color !== n.color) toast(n.color ? `신발이 ${NAMES[n.color]} 물감으로 (${G.DRY[n.color]}턴 후 마름)` : '신발을 씻었다. 이제 발자국이 안 남는다');
  if (n.status === 'caught') {
    later(150 + gDelay, () => { SFX.caught(); shake = 12; flash = 0.5; const g = n.guards[n.caughtBy]; if (g) { const [gx, gy] = center(g.x, g.y); pop('들켰다!', gx, gy - S * 0.7, css('--red'), S * 0.55, 1200); } });
    setTimeout(showCaught, REDUCE ? 50 : 650 + gDelay);
  }
  if (n.status === 'win') {
    later(150, () => { SFX.win(); burst(cx, cy, css('--yellow'), 30, 300, S * 0.08); burst(cx, cy, css('--red'), 16, 260, S * 0.07); burst(cx, cy, css('--blue'), 16, 260, S * 0.07); });
    setTimeout(showWin, REDUCE ? 50 : 650);
  }
  update();
}

function undo() { if (hist.length > 1) { hist.pop(); cur = hist[hist.length - 1]; clearFx(); hideOverlay(); update(); } }
function restart() { load(li); }

function update() {
  $('moves').textContent = cur.moves;
  const chip = $('shoe');
  if (cur.color) { chip.style.setProperty('--c', paintColor(cur.color)); chip.textContent = `${NAMES[cur.color]} · ${G.DRY[cur.color]}턴`; chip.classList.remove('clean'); }
  else { chip.textContent = '깨끗함'; chip.classList.add('clean'); }
  $('undo').disabled = hist.length <= 1;
  $('tubes').textContent = cur.tubes;
  $('throw').disabled = cur.tubes <= 0;
  $('throwwrap').hidden = !(LV[li].tubes > 0);
  if (cur.tubes <= 0 && aiming) setAim(false);
  kick();
}

function nudge() { canvas.classList.remove('shake'); void canvas.offsetWidth; canvas.classList.add('shake'); }
function toast(msg) {
  const t = $('toast'); t.textContent = msg; t.classList.add('show');
  clearTimeout(toastTimer); toastTimer = setTimeout(() => t.classList.remove('show'), 1800);
}

/* ---------- drawing ---------- */
let S = 40;
function fit() {
  const wrap = $('boardwrap');
  const maxW = wrap.clientWidth;
  const maxH = Math.max(260, window.innerHeight * 0.58);
  S = Math.floor(Math.min(maxW / L.w, maxH / L.h, 64));
  const dpr = window.devicePixelRatio || 1;
  canvas.style.width = S * L.w + 'px'; canvas.style.height = S * L.h + 'px';
  canvas.width = Math.round(S * L.w * dpr); canvas.height = Math.round(S * L.h * dpr);
  ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  kick();
}

function hatch(c, x, y, s, col) {
  c.save(); c.beginPath(); c.rect(x, y, s, s); c.clip();
  c.strokeStyle = col; c.lineWidth = 1;
  for (let i = -s; i < s; i += 6) { c.beginPath(); c.moveTo(x + i, y + s); c.lineTo(x + i + s, y); c.stroke(); }
  c.restore();
}

function foot(c, cx, cy, s, dir, col, alpha, scale) {
  const ang = [0, Math.PI / 2, Math.PI, -Math.PI / 2][dir] || 0;
  c.save(); c.translate(cx, cy); c.rotate(ang); if (scale) c.scale(scale, scale); c.globalAlpha = alpha; c.fillStyle = col;
  const w = s * 0.11, h = s * 0.2;
  for (const side of [-1, 1]) {
    const ox = side * s * 0.13, oy = side * s * 0.07;
    c.beginPath(); c.ellipse(ox, oy, w, h, 0, 0, Math.PI * 2); c.fill();
    c.beginPath(); c.ellipse(ox, oy - h * 1.25, w * 0.75, w * 0.6, 0, 0, Math.PI * 2); c.fill();
  }
  c.restore();
}

function splat(c, cx, cy, s, col, alpha, scale) {
  c.save(); c.globalAlpha = alpha; c.fillStyle = col; c.translate(cx, cy); if (scale) c.scale(scale, scale);
  c.beginPath(); c.arc(0, 0, s * 0.24, 0, Math.PI * 2); c.fill();
  for (let i = 0; i < 7; i++) {
    const ang = i * 0.9 + 0.4, d = s * (0.28 + (i % 3) * 0.05), r = s * (0.05 + (i % 2) * 0.03);
    c.beginPath(); c.arc(Math.cos(ang) * d, Math.sin(ang) * d, r, 0, Math.PI * 2); c.fill();
  }
  c.restore();
}

function frame(ts) {
  raf = 0;
  const dt = Math.min(0.05, lastFrame ? (ts - lastFrame) / 1000 : 0.016); lastFrame = ts;
  for (const p of particles) { p.life += dt; p.vy += p.g * dt; p.x += p.vx * dt; p.y += p.vy * dt; p.vx *= 0.96; }
  particles = particles.filter((p) => p.life < p.max);
  pops = pops.filter((p) => ts - p.start < p.dur);
  shake *= 0.82; if (shake < 0.2) shake = 0;
  flash *= 0.9; if (flash < 0.02) flash = 0;
  draw(ts);
  const animating = (anim && ts - anim.start < anim.dur + (anim.gDelay || 0)) || particles.length || pops.length || shake || flash || projectile ||
    (stamp && ts - stamp.start < 220) || Object.values(badgePop).some((b) => ts - b < 400);
  if (animating) kick(); else lastFrame = 0;
}

function draw(ts) {
  if (!L || !cur) return;
  ts = ts || now();
  colorCache = {};
  const c = ctx, ink = css('--ink'), paper = css('--paper'), line = css('--line'), wall = css('--wall');
  const e = anim ? easeOut(clamp01((ts - anim.start) / anim.dur)) : 1;
  const raw = anim ? clamp01((ts - anim.start) / anim.dur) : 1;
  const prev = anim && raw < 1 ? anim.prev : null;
  const gRaw = anim ? clamp01((ts - anim.start - (anim.gDelay || 0)) / Math.max(1, anim.dur)) : 1;
  const eG = easeOut(gRaw), prevG = anim && gRaw < 1 ? anim.prev : null;
  c.save();
  c.clearRect(0, 0, S * L.w, S * L.h);
  if (shake && !REDUCE) c.translate((Math.random() - 0.5) * shake, (Math.random() - 0.5) * shake);
  // tiles
  if (artStyle === 'pixel') {
    for (let y = 0; y < L.h; y++) for (let x = 0; x < L.w; x++) {
      const t = L.tiles[y][x];
      if (t === '#') { PA.wall(c, x, y, S, wall, css('--ink-soft')); continue; }
      PA.floor(c, x, y, S, paper, css('--wall'));
      if ('YRB'.includes(t)) PA.pool(c, x, y, S, paintColor(t), ts);
      else if (t === 'W') PA.wash(c, x, y, S, css('--wash'), css('--blue'));
      else if (t === 'E') PA.door(c, x, y, S);
    }
  } else {
  for (let y = 0; y < L.h; y++) for (let x = 0; x < L.w; x++) {
    const t = L.tiles[y][x], px = x * S, py = y * S;
    if (t === '#') { c.fillStyle = wall; c.fillRect(px, py, S, S); hatch(c, px, py, S, line); continue; }
    c.fillStyle = paper; c.fillRect(px, py, S, S);
    c.strokeStyle = line; c.lineWidth = 1; c.strokeRect(px + 0.5, py + 0.5, S - 1, S - 1);
    if ('YRB'.includes(t)) {
      const wob = 1 + Math.sin(ts / 500 + x + y) * 0.03;
      c.fillStyle = paintColor(t); c.beginPath();
      c.ellipse(px + S / 2, py + S / 2, S * 0.36 * wob, S * 0.28 / wob, 0.3, 0, Math.PI * 2); c.fill();
      c.globalAlpha = 0.55; c.fillStyle = '#fff'; c.beginPath(); c.ellipse(px + S * 0.42, py + S * 0.4, S * 0.08, S * 0.05, 0.3, 0, Math.PI * 2); c.fill(); c.globalAlpha = 1;
    } else if (t === 'W') {
      c.fillStyle = css('--wash'); c.fillRect(px + 3, py + 3, S - 6, S - 6);
      c.fillStyle = css('--blue'); c.beginPath();
      c.moveTo(px + S / 2, py + S * 0.22); c.quadraticCurveTo(px + S * 0.75, py + S * 0.55, px + S / 2, py + S * 0.74);
      c.quadraticCurveTo(px + S * 0.25, py + S * 0.55, px + S / 2, py + S * 0.22); c.fill();
    } else if (t === 'E') {
      c.fillStyle = css('--exit'); c.fillRect(px + S * 0.18, py + S * 0.1, S * 0.64, S * 0.82);
      c.fillStyle = paper; c.beginPath(); c.arc(px + S * 0.68, py + S * 0.55, S * 0.05, 0, Math.PI * 2); c.fill();
      c.fillStyle = paper; c.font = `700 ${Math.round(S * 0.22)}px 'Noto Sans KR',sans-serif`; c.textAlign = 'center'; c.fillText('출구', px + S / 2, py + S * 0.42);
    }
  }
  }
  // paint
  for (const a of cur.art) {
    if (!a.c) continue;
    const k = a.x + ',' + a.y, p = cur.paint[k];
    if (!p || p.t !== a.t) continue;
    if (projectile && a.splat && projectile.keys.includes(k)) continue;
    const wet = cur.turn < p.d;
    const frac = wet ? (p.d - cur.turn) / G.DRY[a.c] : 0;
    let sc = 1, al = wet ? 0.55 + 0.42 * frac : 0.28;
    if (stamp && stamp.key === k && p.t === cur.turn - 1) {
      const st = (ts - stamp.start) / 200;
      if (st < 0) continue;
      if (st < 1) { sc = 1.6 - 0.6 * easeOut(st); al *= clamp01(st * 2); }
    }
    const [px, py] = center(a.x, a.y);
    if (a.small) sc *= 0.65;
    if (artStyle === 'pixel') { if (a.splat) PA.splat(c, px, py, S, paintColor(a.c), al, sc); else PA.foot(c, px, py, S, a.d, paintColor(a.c), al, sc); }
    else if (a.splat) splat(c, px, py, S, paintColor(a.c), al, sc); else foot(c, px, py, S, a.d, paintColor(a.c), al, sc);
    if (wet && artStyle === 'pixel') {
      c.fillStyle = ink; c.font = `700 ${Math.round(S * 0.22)}px 'Noto Sans KR',sans-serif`; c.textAlign = 'right';
      c.fillText(String(p.d - cur.turn), a.x * S + S - 4, a.y * S + S - 5);
    } else if (wet) {
      c.globalAlpha = 0.35 + 0.3 * Math.sin(ts / 260 + a.x * 2 + a.y);
      c.fillStyle = '#fff'; c.beginPath(); c.ellipse(px - S * 0.12, py - S * 0.12, S * 0.07, S * 0.035, -0.6, 0, Math.PI * 2); c.fill();
      c.globalAlpha = 1;
      c.fillStyle = ink; c.font = `700 ${Math.round(S * 0.22)}px 'Noto Sans KR',sans-serif`; c.textAlign = 'right';
      c.fillText(String(p.d - cur.turn), a.x * S + S - 4, a.y * S + S - 5);
    }
  }
  // vision (after the move settles)
  c.globalAlpha = prevG ? gRaw : 1;
  for (const g of cur.guards) {
    c.fillStyle = css('--sight');
    for (const [vx, vy] of G.visionTiles(L, cur, g)) { if (artStyle === 'pixel') PA.sight(c, vx, vy, S, css('--sight-px')); else c.fillRect(vx * S + 2, vy * S + 2, S - 4, S - 4); }
  }
  c.globalAlpha = 1;
  // aim preview
  if (aiming) {
    c.strokeStyle = css('--red'); c.setLineDash([4, 4]); c.lineWidth = 2;
    for (let d = 0; d < 4; d++) {
      let x = cur.px, y = cur.py;
      for (let i = 0; i < 3; i++) { const nx = x + G.DX[d], ny = y + G.DY[d]; if (G.tileAt(L, nx, ny) === '#' || G.statueAt(cur, nx, ny) >= 0) break; x = nx; y = ny; if (cur.guards.some((g) => g.x === nx && g.y === ny)) break; }
      if (x === cur.px && y === cur.py) continue;
      c.strokeRect(x * S + 6, y * S + 6, S - 12, S - 12);
    }
    c.setLineDash([]);
  }
  // statues
  cur.statues.forEach(([sx, sy], i) => {
    let fx = sx, fy = sy;
    if (prev) { const ps = prev.statues[i]; fx = ps[0] + (sx - ps[0]) * e; fy = ps[1] + (sy - ps[1]) * e; }
    const cx = fx * S + S / 2, cy = fy * S + S / 2;
    if (artStyle === 'pixel') { PA.statue(c, cx, cy, S); return; }
    c.fillStyle = 'rgba(0,0,0,.12)'; c.beginPath(); c.ellipse(cx, cy + S * 0.37, S * 0.3, S * 0.07, 0, 0, Math.PI * 2); c.fill();
    c.fillStyle = css('--plaster'); c.strokeStyle = ink; c.lineWidth = 1.5;
    c.beginPath(); c.moveTo(cx - S * 0.28, cy + S * 0.36); c.lineTo(cx + S * 0.28, cy + S * 0.36); c.lineTo(cx + S * 0.18, cy + S * 0.08); c.lineTo(cx - S * 0.18, cy + S * 0.08); c.closePath(); c.fill(); c.stroke();
    c.beginPath(); c.ellipse(cx, cy - S * 0.1, S * 0.16, S * 0.2, 0, 0, Math.PI * 2); c.fill(); c.stroke();
  });
  // guards
  cur.guards.forEach((g, i) => {
    let fx = g.x, fy = g.y;
    if (prevG && prevG.guards[i]) { const pg = prevG.guards[i]; fx = pg.x + (g.x - pg.x) * eG; fy = pg.y + (g.y - pg.y) * eG; }
    const hop = prevG && (prevG.guards[i].x !== g.x || prevG.guards[i].y !== g.y) ? Math.sin(Math.PI * gRaw) * S * 0.1 : 0;
    const cx = fx * S + S / 2, cy = fy * S + S / 2 - hop, r = S * 0.32;
    if (artStyle === 'pixel') PA.person(c, cx, Math.round(cy / (S / 16)) * (S / 16), S, g.type, g.facing, g.blind > 0);
    else {
    c.fillStyle = 'rgba(0,0,0,.15)'; c.beginPath(); c.ellipse(fx * S + S / 2, fy * S + S / 2 + r * 0.95, r * 0.8, r * 0.22, 0, 0, Math.PI * 2); c.fill();
    c.fillStyle = g.type === 'aide' ? css('--aide') : css('--guard');
    c.beginPath(); c.arc(cx, cy, r, 0, Math.PI * 2); c.fill();
    if (g.type === 'guard') { c.fillStyle = css('--ink'); c.fillRect(cx - r * 0.8, cy - r * 1.05, r * 1.6, r * 0.35); }
    const dx = G.DX[g.facing], dy = G.DY[g.facing];
    c.fillStyle = '#fff';
    for (const s of [-1, 1]) { c.beginPath(); c.arc(cx + dx * r * 0.45 + dy * s * r * 0.35, cy + dy * r * 0.45 - dx * s * r * 0.35, r * 0.2, 0, Math.PI * 2); c.fill(); }
    c.fillStyle = '#111';
    for (const s of [-1, 1]) { c.beginPath(); c.arc(cx + dx * r * 0.6 + dy * s * r * 0.35, cy + dy * r * 0.6 - dx * s * r * 0.35, r * 0.09, 0, Math.PI * 2); c.fill(); }
    if (g.blind > 0) {
      c.fillStyle = css('--red'); c.globalAlpha = 0.92;
      c.beginPath(); c.ellipse(cx + dx * r * 0.45, cy + dy * r * 0.45, r * 0.66, r * 0.34, g.facing % 2 ? Math.PI / 2 : 0, 0, Math.PI * 2); c.fill();
      for (let k = 0; k < 3; k++) { c.beginPath(); c.arc(cx + dx * r * 0.45 + (k - 1) * r * 0.3, cy + dy * r * 0.45 + r * 0.45 + k * 2, r * 0.08, 0, Math.PI * 2); c.fill(); }
      c.globalAlpha = 1;
    }
    }
    const badge = g.mode === 'approach' || g.mode === 'track' ? '!' : g.mode === 'lost' ? '?' : '';
    if (badge) {
      let bs = 1, rot = 0;
      if (badgePop[i]) { const bt = (ts - badgePop[i]) / 350; if (bt < 0) bs = 0; else if (bt < 1) { bs = bt < 0.4 ? easeOut(bt / 0.4) * 1.6 : 1.6 - 0.6 * easeOut((bt - 0.4) / 0.6); rot = g.mode === 'lost' ? (1 - bt) * Math.PI * 2 : 0; } }
      c.save(); c.translate(cx + r * 0.9, cy - r * 0.85); c.rotate(rot); c.scale(bs, bs);
      c.fillStyle = g.mode === 'lost' ? css('--ink-soft') : css('--red');
      c.font = `900 ${Math.round(S * 0.38)}px 'Noto Sans KR',sans-serif`; c.textAlign = 'center'; c.textBaseline = 'middle';
      c.fillText(badge, 0, 0); c.restore(); c.textBaseline = 'alphabetic';
    }
  });
  // player
  {
    let fx = cur.px, fy = cur.py, hop = 0, sq = 1;
    if (prev) {
      fx = prev.px + (cur.px - prev.px) * e; fy = prev.py + (cur.py - prev.py) * e;
      const moved = prev.px !== cur.px || prev.py !== cur.py;
      hop = moved ? Math.sin(Math.PI * raw) * S * 0.22 : Math.sin(Math.PI * raw) * S * 0.05;
      sq = raw > 0.75 ? 1 - 0.18 * Math.sin(Math.PI * (raw - 0.75) / 0.25) : 1 + 0.08 * Math.sin(Math.PI * raw);
    }
    const bx = fx * S + S / 2, by = fy * S + S / 2, r = S * 0.3;
    if (artStyle === 'pixel') { const px = S / 16; PA.player(c, bx, Math.round((by - hop) / px) * px, S, cur.color ? paintColor(cur.color) : '#f4f1ea'); }
    else {
    c.fillStyle = 'rgba(0,0,0,.15)'; c.beginPath(); c.ellipse(bx, by + r * 1.1, r * (0.9 - hop / S), r * 0.22, 0, 0, Math.PI * 2); c.fill();
    c.save(); c.translate(bx, by - hop + r); c.scale(1 / Math.sqrt(sq), sq); c.translate(0, -r);
    c.fillStyle = cur.color ? paintColor(cur.color) : css('--paper');
    c.beginPath(); c.ellipse(0, r * 0.85, r * 0.9, r * 0.32, 0, 0, Math.PI * 2); c.fill();
    c.strokeStyle = ink; c.lineWidth = 1; c.stroke();
    c.fillStyle = css('--hero'); c.beginPath(); c.arc(0, 0, r, 0, Math.PI * 2); c.fill();
    c.fillStyle = css('--beret'); c.beginPath(); c.ellipse(-r * 0.15, -r * 0.75, r * 0.75, r * 0.32, -0.2, 0, Math.PI * 2); c.fill();
    c.strokeStyle = ink; c.lineWidth = 2; c.beginPath(); c.arc(0, 0, r, 0, Math.PI * 2); c.stroke();
    c.restore();
    }
  }
  // projectile
  if (projectile) {
    const pt = clamp01((ts - projectile.start) / projectile.dur);
    const [x0, y0] = projectile.from, [x1, y1] = projectile.to;
    const x = x0 + (x1 - x0) * pt, y = y0 + (y1 - y0) * pt - Math.sin(Math.PI * pt) * S * 0.9;
    c.save(); c.translate(x, y); c.rotate(pt * Math.PI * 4);
    c.fillStyle = css('--plaster'); c.strokeStyle = ink; c.lineWidth = 1.5;
    c.fillRect(-S * 0.16, -S * 0.07, S * 0.26, S * 0.14); c.strokeRect(-S * 0.16, -S * 0.07, S * 0.26, S * 0.14);
    c.fillStyle = css('--red'); c.fillRect(S * 0.1, -S * 0.05, S * 0.08, S * 0.1);
    c.restore();
  }
  // particles
  for (const p of particles) {
    c.globalAlpha = clamp01(1 - p.life / p.max); c.fillStyle = p.col;
    if (artStyle === 'pixel') { const q = S / 16; const sz = Math.max(q, Math.round(p.r * 1.6 / q) * q); c.fillRect(Math.round(p.x / q) * q, Math.round(p.y / q) * q, sz, sz); }
    else { c.beginPath(); c.arc(p.x, p.y, p.r, 0, Math.PI * 2); c.fill(); }
  }
  c.globalAlpha = 1;
  // pop texts
  for (const p of pops) {
    const pt = (ts - p.start) / p.dur;
    const sc = pt < 0.15 ? easeOut(pt / 0.15) * 1.3 : pt < 0.3 ? 1.3 - 0.3 * ((pt - 0.15) / 0.15) : 1;
    c.save(); c.translate(p.x, p.y - pt * S * 0.5); c.scale(sc, sc);
    c.globalAlpha = pt > 0.7 ? 1 - (pt - 0.7) / 0.3 : 1;
    c.font = `900 ${Math.round(p.size)}px 'Gaegu','Noto Sans KR',sans-serif`; c.textAlign = 'center'; c.textBaseline = 'middle';
    c.lineWidth = Math.max(3, p.size * 0.18); c.strokeStyle = paper; c.lineJoin = 'round'; c.strokeText(p.text, 0, 0);
    c.fillStyle = p.col; c.fillText(p.text, 0, 0);
    c.restore();
  }
  c.textBaseline = 'alphabetic';
  if (flash) { c.fillStyle = css('--red'); c.globalAlpha = flash; c.fillRect(-20, -20, S * L.w + 40, S * L.h + 40); c.globalAlpha = 1; }
  c.restore();
}

/* ---------- overlays ---------- */
const LINES = { aide: ['"과제 다 했어요?"', '"여기 발자국 누구 거예요?"', '"교수님이 찾으세요."'], guard: ['"학생, 지금 몇 시인 줄 알아?"', '"건물 문 닫았어요."'] };
let replayTimer = null;
function showCaught() {
  if (cur.status !== 'caught') return;
  const g = cur.guards[cur.caughtBy];
  const arr = LINES[g ? g.type : 'aide'];
  $('ovTitle').textContent = g && g.type === 'guard' ? '경비에게 들켰다' : '조교에게 들켰다';
  $('ovLine').textContent = arr[(cur.moves + li) % arr.length];
  artCanvas.hidden = true; $('ovStars').innerHTML = '';
  $('ovMain').textContent = '한 수 되돌리기'; $('ovMain').onclick = undo;
  $('ovAlt').textContent = '처음부터'; $('ovAlt').onclick = restart;
  $('overlay').hidden = false;
}
function showWin() {
  if (cur.status !== 'win') return;
  const st = stars(cur.moves);
  if (!best[li] || best[li] < st) { best[li] = st; try { localStorage.setItem('mdt-best', JSON.stringify(best)); } catch (e) {} }
  $('ovTitle').textContent = `${LV[li].title} 탈출`;
  $('ovLine').textContent = `${cur.moves}수 · 최소 ${PAR[li]}수 · 당신의 동선이 남긴 작품`;
  $('ovStars').innerHTML = [0, 1, 2].map((i) => `<span class="${i < st ? 'got' : 'no'}">${i < st ? '★' : '☆'}</span>`).join('');
  artCanvas.hidden = false;
  const last = li >= LV.length - 1;
  $('ovMain').textContent = last ? '처음 방부터 다시' : '다음 방으로'; $('ovMain').onclick = () => load(last ? 0 : li + 1);
  $('ovAlt').textContent = '이 방 다시 하기'; $('ovAlt').onclick = restart;
  $('overlay').hidden = false; renderDots();
  // replay: footprints re-stamped in order, then stars
  clearInterval(replayTimer);
  const total = cur.art.length; let k = REDUCE ? total : 1;
  drawArt(k);
  const stepMs = Math.max(45, Math.min(110, 1500 / total));
  replayTimer = setInterval(() => {
    k++; drawArt(k);
    const a = cur.art[k - 1]; if (a && a.c) SFX.paint();
    if (k >= total) {
      clearInterval(replayTimer);
      document.querySelectorAll('#ovStars span').forEach((sp, i) => setTimeout(() => { sp.classList.add('show'); if (sp.classList.contains('got')) SFX.star(i); }, 180 + i * 260));
    }
  }, stepMs);
  if (REDUCE) document.querySelectorAll('#ovStars span').forEach((sp) => sp.classList.add('show'));
}
function hideOverlay() { $('overlay').hidden = true; clearInterval(replayTimer); }

function drawArt(count) {
  const s = Math.floor(Math.min(300 / L.w, 300 / L.h));
  const dpr = window.devicePixelRatio || 1;
  if (artCanvas.width !== s * L.w * dpr) {
    artCanvas.style.width = s * L.w + 'px'; artCanvas.style.height = s * L.h + 'px';
    artCanvas.width = s * L.w * dpr; artCanvas.height = s * L.h * dpr;
  }
  actx.setTransform(dpr, 0, 0, dpr, 0, 0);
  actx.fillStyle = '#fbf8f1'; actx.fillRect(0, 0, s * L.w, s * L.h);
  for (let y = 0; y < L.h; y++) for (let x = 0; x < L.w; x++)
    if (L.tiles[y][x] === '#') { actx.fillStyle = 'rgba(40,40,40,0.06)'; actx.fillRect(x * s, y * s, s, s); }
  const shown = cur.art.slice(0, count === undefined ? cur.art.length : count);
  const pts = shown.filter((a) => !a.splat);
  for (let i = 1; i < pts.length; i++) {
    const a = pts[i - 1], b = pts[i];
    if (Math.abs(a.x - b.x) + Math.abs(a.y - b.y) !== 1) continue;
    if (b.c) { actx.strokeStyle = paintColor(b.c); actx.globalAlpha = 0.55; actx.lineWidth = s * 0.42; }
    else { actx.strokeStyle = '#3a3631'; actx.globalAlpha = 0.6; actx.lineWidth = Math.max(2, s * 0.07); }
    actx.lineCap = 'round';
    actx.beginPath(); actx.moveTo(a.x * s + s / 2, a.y * s + s / 2); actx.lineTo(b.x * s + s / 2, b.y * s + s / 2); actx.stroke();
  }
  actx.globalAlpha = 1;
  for (const a of shown) {
    if (!a.c) continue;
    const ax = a.x * s + s / 2, ay = a.y * s + s / 2, sc = a.small ? 0.65 : 1;
    if (artStyle === 'pixel') { if (a.splat) PA.splat(actx, ax, ay, s, paintColor(a.c), 0.95, sc); else PA.foot(actx, ax, ay, s, a.d, paintColor(a.c), 0.95); }
    else if (a.splat) splat(actx, ax, ay, s, paintColor(a.c), 0.95, sc); else foot(actx, ax, ay, s, a.d, paintColor(a.c), 0.95);
  }
}

/* ---------- input ---------- */
document.addEventListener('keydown', (e) => {
  if (!$('overlay').hidden) { if (e.key === 'Enter') $('ovMain').click(); else if (e.key.toLowerCase() === 'z') undo(); return; }
  const k = e.key.toLowerCase();
  const map = { arrowup: 0, w: 0, arrowright: 1, d: 1, arrowdown: 2, s: 2, arrowleft: 3, a: 3, ' ': 4, '.': 4 };
  if (k in map) { e.preventDefault(); act(map[k]); }
  else if (k === 'z' || k === 'backspace') { e.preventDefault(); undo(); }
  else if (k === 'r') restart();
  else if (k === 't' || k === 'f') setAim(!aiming);
  else if (k === 'escape') setAim(false);
});
let t0 = null;
canvas.addEventListener('touchstart', (e) => { const t = e.changedTouches[0]; t0 = [t.clientX, t.clientY]; audio(); }, { passive: true });
canvas.addEventListener('touchmove', (e) => { e.preventDefault(); }, { passive: false });
canvas.addEventListener('touchend', (e) => {
  if (!t0) return; const t = e.changedTouches[0];
  const dx = t.clientX - t0[0], dy = t.clientY - t0[1]; t0 = null;
  if (Math.max(Math.abs(dx), Math.abs(dy)) < 22) return;
  act(Math.abs(dx) > Math.abs(dy) ? (dx > 0 ? 1 : 3) : (dy > 0 ? 2 : 0));
});
document.querySelectorAll('[data-a]').forEach((b) => b.addEventListener('click', () => act(Number(b.dataset.a))));
$('undo').addEventListener('click', undo);
$('throw').addEventListener('click', () => setAim(!aiming));
$('restart').addEventListener('click', restart);
function soundLabel() { $('sound').textContent = soundOn ? '소리 끄기' : '소리 켜기'; $('sound').setAttribute('aria-pressed', String(soundOn)); }
$('sound').addEventListener('click', () => { soundOn = !soundOn; try { localStorage.setItem('mdt-sound', soundOn ? 'on' : 'off'); } catch (e) {} soundLabel();
function styleLabel() { $('style').textContent = artStyle === 'pixel' ? '아트: 픽셀' : '아트: 스케치북'; document.body.dataset.style = artStyle; }
$('style').addEventListener('click', () => { artStyle = artStyle === 'pixel' ? 'sketch' : 'pixel'; try { localStorage.setItem('mdt-style', artStyle); } catch (e) {} styleLabel(); kick(); });
styleLabel(); if (soundOn) SFX.star(0); });
soundLabel();
$('dots').addEventListener('click', (e) => { const b = e.target.closest('.dot'); if (b) load(Number(b.dataset.i)); });
const ro = new ResizeObserver(() => fit());
ro.observe($('boardwrap'));
const mq = window.matchMedia('(prefers-color-scheme: dark)');
if (mq.addEventListener) mq.addEventListener('change', () => kick());
new MutationObserver(() => kick()).observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] });
// 웅덩이 출렁임과 젖은 발자국 반짝임을 위한 느린 재그리기
setInterval(() => { if (REDUCE || !L || !cur) return; if (L.tiles.some((r) => r.some((t) => 'YRB'.includes(t))) || Object.keys(cur.paint).some((k) => cur.turn < cur.paint[k].d)) kick(); }, 100);
load(0);
}
