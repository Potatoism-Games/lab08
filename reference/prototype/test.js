const G = require('./logic.js');
const LEVELS = require('./levels.js');
const names = ['↑', '→', '↓', '←', '·', 'T↑', 'T→', 'T↓', 'T←'];
const only = process.argv[2] !== undefined ? [Number(process.argv[2])] : LEVELS.map((_, i) => i);
for (const i of only) {
  const def = LEVELS[i];
  const L = G.parseLevel(def);
  let t = Date.now();
  const sol = G.solve(L, 70, 4000000);
  const out = Array.isArray(sol) ? `${sol.length} moves: ${sol.map((a) => names[a]).join('')}` : JSON.stringify(sol);
  console.log(`L${i + 1} ${def.title}: ${out} (${Date.now() - t}ms)`);
  // variant checks
  if (def.checkClean) {
    const d2 = JSON.parse(JSON.stringify(def));
    d2.startColor = null; d2.map = d2.map.map((r) => r.replace(/[YRBW]/g, '.'));
    const s2 = G.solve(G.parseLevel(d2), 70, 4000000);
    console.log(`   clean-shoes variant: ${Array.isArray(s2) ? s2.length + ' moves ' + s2.map((a) => names[a]).join('') : JSON.stringify(s2)}`);
  }
  if (def.checkNoBlue) {
    const d4 = JSON.parse(JSON.stringify(def));
    d4.map = d4.map.map((r) => r.replace(/[B]/g, '.'));
    const s4 = G.solve(G.parseLevel(d4), 70, 4000000);
    console.log(`   no-blue variant: ${Array.isArray(s4) ? s4.length + ' moves ' + s4.map((a) => names[a]).join('') : JSON.stringify(s4)}`);
  }
  if (def.checkNoTube) {
    const d5 = JSON.parse(JSON.stringify(def)); d5.tubes = 0;
    const s5 = G.solve(G.parseLevel(d5), 70, 4000000);
    console.log(`   no-tube variant: ${Array.isArray(s5) ? s5.length + ' moves' : JSON.stringify(s5)}`);
  }
  if (def.checkNoWash) {
    const d3 = JSON.parse(JSON.stringify(def));
    d3.map = d3.map.map((r) => r.replace(/[W]/g, '.'));
    const s3 = G.solve(G.parseLevel(d3), 70, 4000000);
    console.log(`   no-wash variant: ${Array.isArray(s3) ? s3.length + ' moves ' + s3.map((a) => names[a]).join('') : JSON.stringify(s3)}`);
  }
}
