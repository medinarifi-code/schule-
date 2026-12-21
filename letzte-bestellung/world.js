// =====================================================================
//  Welt: Texturen, Figuren, Restaurant, Schule
// =====================================================================
import * as THREE from '../lava-rush-3d/three.min.js';

// ---------- Pixel-Texturen (mit Canvas gemalt) ----------
function canvasTex(size, draw, rep = [1, 1]) {
  const c = document.createElement('canvas'); c.width = c.height = size;
  const g = c.getContext('2d'); draw(g, size);
  const t = new THREE.CanvasTexture(c);
  t.magFilter = THREE.NearestFilter; t.minFilter = THREE.NearestFilter; t.generateMipmaps = false;
  t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(rep[0], rep[1]);
  t.colorSpace = THREE.SRGBColorSpace;
  return t;
}
function speckle(g, s, base, amt, n = 400) {
  g.fillStyle = base; g.fillRect(0, 0, s, s);
  for (let i = 0; i < n; i++) {
    const v = (Math.random() - 0.5) * amt;
    g.fillStyle = v > 0 ? `rgba(255,255,255,${v})` : `rgba(0,0,0,${-v})`;
    g.fillRect((Math.random() * s) | 0, (Math.random() * s) | 0, 1, 1);
  }
}
const TEX = {};
function makeTextures() {
  TEX.tile = canvasTex(32, (g, s) => {
    for (let y = 0; y < 2; y++) for (let x = 0; x < 2; x++) {
      g.fillStyle = (x + y) % 2 ? '#8c9a7c' : '#c8c7a6'; g.fillRect(x * 16, y * 16, 16, 16);
    }
    speckle(g, 0, '#0000', 0); for (let i = 0; i < 260; i++) { g.fillStyle = `rgba(0,0,0,${Math.random() * 0.12})`; g.fillRect(Math.random() * s | 0, Math.random() * s | 0, 1, 1); }
    g.fillStyle = 'rgba(0,0,0,.25)'; g.fillRect(0, 0, s, 1); g.fillRect(0, 0, 1, s); g.fillRect(0, 16, s, 1); g.fillRect(16, 0, 1, s);
  });
  TEX.wall = canvasTex(32, (g, s) => { speckle(g, s, '#9fb08a', 0.12, 300); });
  TEX.wallLow = canvasTex(32, (g, s) => { speckle(g, s, '#5f7255', 0.15, 300); g.fillStyle = 'rgba(0,0,0,.2)'; g.fillRect(0, 0, s, 2); });
  TEX.kitchenTile = canvasTex(32, (g, s) => {
    speckle(g, s, '#d8dccb', 0.1, 200); g.fillStyle = 'rgba(60,70,60,.35)';
    for (let i = 0; i < s; i += 8) { g.fillRect(0, i, s, 1); g.fillRect(i, 0, 1, s); }
  });
  TEX.wood = canvasTex(32, (g, s) => {
    speckle(g, s, '#7a5434', 0.15, 300);
    g.fillStyle = 'rgba(0,0,0,.3)'; for (let y = 0; y < s; y += 8) g.fillRect(0, y, s, 1);
    g.fillStyle = 'rgba(255,220,160,.08)'; for (let i = 0; i < 20; i++) g.fillRect(Math.random() * s | 0, Math.random() * s | 0, 6, 1);
  });
  TEX.metal = canvasTex(32, (g, s) => { speckle(g, s, '#9aa39c', 0.18, 300); });
  TEX.ceil = canvasTex(32, (g, s) => { speckle(g, s, '#b9bda8', 0.1, 200); g.fillStyle = 'rgba(0,0,0,.25)'; g.fillRect(0, 0, s, 1); g.fillRect(0, 0, 1, s); });
  TEX.street = canvasTex(32, (g, s) => { speckle(g, s, '#3a3d3a', 0.2, 500); });
  TEX.brick = canvasTex(32, (g, s) => {
    g.fillStyle = '#6b3b2a'; g.fillRect(0, 0, s, s); g.fillStyle = '#3a2418';
    for (let y = 0; y < s; y += 8) { g.fillRect(0, y, s, 1); for (let x = (y / 8) % 2 ? 0 : 8; x < s; x += 16) g.fillRect(x, y, 1, 8); }
    speckle(g, 0, '#0000', 0);
  });
  TEX.locker = canvasTex(32, (g, s) => {
    speckle(g, s, '#4f6b8a', 0.12, 200); g.fillStyle = '#2b3b4c'; g.fillRect(15, 0, 2, s);
    g.fillStyle = '#1b2733'; for (let y = 4; y < 12; y += 2) { g.fillRect(4, y, 8, 1); g.fillRect(20, y, 8, 1); }
  });
  TEX.schoolFloor = canvasTex(32, (g, s) => { speckle(g, s, '#8a8170', 0.15, 400); g.fillStyle = 'rgba(0,0,0,.15)'; g.fillRect(0, 0, s, 1); g.fillRect(0, 0, 1, s); });
  TEX.frost = canvasTex(32, (g, s) => { speckle(g, s, '#a9c4cc', 0.25, 500); });
}

const matCache = new Map();
export function mat(color, map, rep, extra = {}) {
  const key = color + '|' + (map || '') + '|' + (rep ? rep.join(',') : '') + JSON.stringify(extra);
  if (matCache.has(key)) return matCache.get(key);
  const o = { color, ...extra };
  if (map) { const t = TEX[map].clone(); t.needsUpdate = true; if (rep) t.repeat.set(rep[0], rep[1]); o.map = t; }
  const m = new THREE.MeshLambertMaterial(o);
  matCache.set(key, m);
  return m;
}

// ---------- Welt-Container ----------
export class World {
  constructor(scene) {
    this.scene = scene;
    this.colliders = [];     // {x0,x1,z0,z1,on}
    this.interact = [];      // {obj, label(), use(), hold, on}
    makeTextures();
  }
  box(parent, w, h, d, m, x, y, z, collide = false) {
    const mesh = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), m);
    mesh.position.set(x, y + h / 2, z);
    parent.add(mesh);
    if (collide) mesh.userData.col = this.col(x - w / 2, x + w / 2, z - d / 2, z + d / 2);
    return mesh;
  }
  col(x0, x1, z0, z1) { const c = { x0, x1, z0, z1, on: true }; this.colliders.push(c); return c; }
  // Wand entlang X (bei z), von x0 bis x1, mit Öffnungen [a,b,top]
  wallX(p, z, x0, x1, h, m, holes = [], t = 0.2) {
    const parts = []; let cur = x0;
    holes.sort((a, b) => a[0] - b[0]);
    for (const [a, b, top, bottom] of holes) {
      if (a > cur) parts.push(this.box(p, a - cur, h, t, m, (cur + a) / 2, 0, z, true));
      if (top < h) parts.push(this.box(p, b - a, h - top, t, m, (a + b) / 2, top, z));
      if (bottom) parts.push(this.box(p, b - a, bottom, t, m, (a + b) / 2, 0, z, true));
      cur = b;
    }
    if (x1 > cur) parts.push(this.box(p, x1 - cur, h, t, m, (cur + x1) / 2, 0, z, true));
    return parts;
  }
  wallZ(p, x, z0, z1, h, m, holes = [], t = 0.2) {
    const parts = []; let cur = z0;
    holes.sort((a, b) => a[0] - b[0]);
    for (const [a, b, top, bottom] of holes) {
      if (a > cur) parts.push(this.box(p, t, h, a - cur, m, x, 0, (cur + a) / 2, true));
      if (top < h) parts.push(this.box(p, t, h - top, b - a, m, x, top, (a + b) / 2));
      if (bottom) parts.push(this.box(p, t, bottom, b - a, m, x, 0, (a + b) / 2, true));
      cur = b;
    }
    if (z1 > cur) parts.push(this.box(p, t, h, z1 - cur, m, x, 0, (cur + z1) / 2, true));
    return parts;
  }
  addIA(obj, label, use, hold = 0) {
    const ia = { obj, label, use, hold, on: true };
    obj.traverse(o => { o.userData.ia = ia; });
    this.interact.push(ia);
    return ia;
  }
  removeIA(ia) { if (!ia) return; ia.on = false; const i = this.interact.indexOf(ia); if (i >= 0) this.interact.splice(i, 1); }
  // Freie Sicht zwischen zwei Punkten (2D, gegen Wände)
  los(ax, az, bx, bz) {
    for (const c of this.colliders) {
      if (!c.on || c.thin) continue;
      if (segBox(ax, az, bx, bz, c.x0 - 0.05, c.x1 + 0.05, c.z0 - 0.05, c.z1 + 0.05)) return false;
    }
    return true;
  }
}
function segBox(ax, az, bx, bz, x0, x1, z0, z1) {
  let t0 = 0, t1 = 1; const dx = bx - ax, dz = bz - az;
  const p = [-dx, dx, -dz, dz], q = [ax - x0, x1 - ax, az - z0, z1 - az];
  for (let i = 0; i < 4; i++) {
    if (p[i] === 0) { if (q[i] < 0) return false; }
    else { const r = q[i] / p[i]; if (p[i] < 0) { if (r > t1) return false; if (r > t0) t0 = r; } else { if (r < t0) return false; if (r < t1) t1 = r; } }
  }
  return true;
}

// ---------- Gesichter ----------
export function faceTex(style = 'normal', skin = '#c99a74', opts = {}) {
  if (style === 'monster') return canvasTex(32, (g) => {
    g.fillStyle = '#b8b4a4'; g.fillRect(0, 0, 32, 32);
    // Adern & Flecken
    g.fillStyle = 'rgba(40,20,30,.45)'; for (const [x, y, l] of [[3, 2, 9], [26, 4, 8], [8, 22, 6], [22, 20, 7], [15, 1, 5]]) for (let i = 0; i < l; i++) g.fillRect(x + ((i * 7) % 3) - 1, y + i, 1, 1);
    // riesige leere Augenhöhlen
    g.fillStyle = '#000'; g.fillRect(4, 8, 9, 9); g.fillRect(19, 8, 9, 9); g.fillRect(5, 7, 7, 1); g.fillRect(20, 7, 7, 1); g.fillRect(5, 17, 7, 1); g.fillRect(20, 17, 7, 1);
    // winzige glühende Pupillen
    g.fillStyle = '#ff2a1a'; g.fillRect(8, 12, 2, 2); g.fillRect(22, 12, 2, 2); g.fillStyle = '#ffd0c0'; g.fillRect(8, 12, 1, 1); g.fillRect(22, 12, 1, 1);
    // schwarze Tränen
    g.fillStyle = '#0a0000'; g.fillRect(6, 18, 1, 6); g.fillRect(10, 18, 1, 4); g.fillRect(21, 18, 1, 5); g.fillRect(26, 18, 1, 7);
    // Mund bis zu den Ohren
    g.fillStyle = '#000'; g.fillRect(2, 23, 28, 6); g.fillRect(1, 22, 2, 2); g.fillRect(29, 22, 2, 2);
    g.fillStyle = '#3a0000'; g.fillRect(4, 25, 24, 3);
    g.fillStyle = '#e8e0b8'; for (let x = 3; x < 29; x += 2) { g.fillRect(x, 23, 1, 2); g.fillRect(x + 1, 27, 1, 2); }
    g.fillStyle = '#7a0000'; g.fillRect(9, 29, 1, 3); g.fillRect(20, 29, 1, 2);
  });
  return canvasTex(16, (g) => {
    g.fillStyle = skin; g.fillRect(0, 0, 16, 16);
    if (style === 'blank') return;
    if (style === 'dark') {
      g.fillStyle = '#000'; g.fillRect(3, 5, 4, 4); g.fillRect(9, 5, 4, 4);
      g.fillStyle = '#e6ffd0'; g.fillRect(4, 6, 1, 1); g.fillRect(11, 6, 1, 1);
      g.fillStyle = '#000'; g.fillRect(3, 11, 10, 3); g.fillStyle = '#d8d0b0'; for (let x = 4; x < 12; x += 2) g.fillRect(x, 11, 1, 1);
      g.fillStyle = '#0a0000'; g.fillRect(4, 9, 1, 3); g.fillRect(11, 9, 1, 3);
      return;
    }
    const eye = opts.eye || '#1a120c';
    g.fillStyle = '#f1f1e6'; g.fillRect(3, 6, 3, 2); g.fillRect(10, 6, 3, 2);
    g.fillStyle = eye; g.fillRect(4, 6, 2, 2); g.fillRect(10, 6, 2, 2);
    g.fillStyle = 'rgba(0,0,0,.25)'; g.fillRect(7, 8, 2, 2);
    g.fillStyle = style === 'sad' ? '#5a2a20' : '#7a3a2a';
    if (style === 'smile') { g.fillRect(5, 11, 6, 1); g.fillRect(4, 10, 1, 1); g.fillRect(11, 10, 1, 1); }
    else if (style === 'sad') { g.fillRect(5, 11, 6, 1); g.fillRect(4, 12, 1, 1); g.fillRect(11, 12, 1, 1); }
    else g.fillRect(5, 11, 6, 1);
    if (opts.brows) { g.fillStyle = opts.brows; g.fillRect(3, 4, 3, 1); g.fillRect(10, 4, 3, 1); }
    if (opts.lash) { g.fillStyle = '#000'; g.fillRect(2, 5, 1, 1); g.fillRect(13, 5, 1, 1); }
  });
}

// ---------- Figuren ----------
// opts: skin, hair, hairStyle(short|buzz|long|bun|ponytail|none), shirt, pants, shoes, face, hat(chef|cap|fedora), apron, coat, scale
export function makePerson(o = {}) {
  const skin = o.skin || '#c99a74', shirt = o.shirt || '#4a6a8a', pants = o.pants || '#2a2f3a', hair = o.hair || '#2a1a10';
  const S = o.scale || 1;
  const root = new THREE.Group(); const body = new THREE.Group(); root.add(body); body.scale.setScalar(S);
  const L = (c) => new THREE.MeshLambertMaterial({ color: c });
  const mSkin = L(skin), mShirt = L(shirt), mPants = L(pants), mShoe = L(o.shoes || '#1b1b1b'), mHair = L(hair);
  const mk = (w, h, d, m, x, y, z, par = body) => { const b = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), m); b.position.set(x, y, z); par.add(b); return b; };
  // Beine
  const legs = [];
  for (const s of [-1, 1]) {
    const pivot = new THREE.Group(); pivot.position.set(s * 0.1, 0.82, 0); body.add(pivot);
    mk(0.16, 0.74, 0.18, mPants, 0, -0.37, 0, pivot);
    mk(0.17, 0.09, 0.26, mShoe, 0, -0.78, 0.04, pivot);
    legs.push(pivot);
  }
  // Körper
  const torsoM = o.coat ? L(o.coat) : mShirt;
  const torso = mk(0.42, 0.62, 0.24, torsoM, 0, 1.13, 0);
  if (o.coat) mk(0.44, 0.45, 0.26, L(o.coat), 0, 0.72, 0);
  if (o.apron) { mk(0.36, 0.7, 0.02, L(o.apronColor || '#e9e9df'), 0, 0.95, 0.13); }
  // Arme
  const arms = [];
  for (const s of [-1, 1]) {
    const pivot = new THREE.Group(); pivot.position.set(s * 0.29, 1.4, 0); body.add(pivot);
    mk(0.13, 0.5, 0.15, torsoM, 0, -0.24, 0, pivot);
    mk(0.12, 0.14, 0.13, mSkin, 0, -0.56, 0, pivot);
    arms.push(pivot);
  }
  // Kopf (Vorderseite = +Z mit Gesichtstextur)
  const headG = new THREE.Group(); headG.position.set(0, 1.47, 0); body.add(headG);
  const fMat = new THREE.MeshLambertMaterial({ map: faceTex(o.face || 'normal', skin, o.faceOpts || {}) });
  const head = new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.3, 0.3), [mSkin, mSkin, mSkin, mSkin, fMat, mSkin]);
  head.position.y = 0.15; headG.add(head);
  const hs = o.hairStyle || 'short';
  if (hs !== 'none') {
    mk(0.32, hs === 'buzz' ? 0.05 : 0.09, 0.32, mHair, 0, 0.31, -0.005, headG);
    if (hs !== 'buzz') mk(0.32, 0.22, 0.06, mHair, 0, 0.2, -0.14, headG);
    if (hs === 'long') { mk(0.34, 0.42, 0.08, mHair, 0, 0.06, -0.15, headG); mk(0.05, 0.3, 0.26, mHair, -0.16, 0.12, -0.02, headG); mk(0.05, 0.3, 0.26, mHair, 0.16, 0.12, -0.02, headG); }
    if (hs === 'bun') mk(0.14, 0.14, 0.14, mHair, 0, 0.36, -0.12, headG);
    if (hs === 'ponytail') { mk(0.1, 0.32, 0.08, mHair, 0, 0.05, -0.2, headG); }
    if (hs === 'short' || hs === 'curly') { mk(0.32, 0.06, 0.04, mHair, 0, 0.27, 0.14, headG); }
    if (hs === 'curly') { mk(0.36, 0.12, 0.36, mHair, 0, 0.33, 0, headG); }
  }
  if (o.hat === 'chef') { mk(0.3, 0.06, 0.3, L('#f2f2ea'), 0, 0.33, 0, headG); mk(0.26, 0.2, 0.26, L('#f2f2ea'), 0, 0.46, 0, headG); }
  if (o.hat === 'cap') { mk(0.32, 0.1, 0.32, L(o.hatColor || '#7a1a1a'), 0, 0.33, 0, headG); mk(0.3, 0.03, 0.14, L(o.hatColor || '#7a1a1a'), 0, 0.29, 0.2, headG); }
  if (o.hat === 'fedora') { mk(0.46, 0.03, 0.46, L('#151515'), 0, 0.31, 0, headG); mk(0.3, 0.14, 0.3, L('#151515'), 0, 0.38, 0, headG); }
  if (o.beanie) mk(0.33, 0.13, 0.33, L(o.beanie), 0, 0.33, 0, headG);
  if (o.glasses) { const gm = L(o.glasses); mk(0.1, 0.06, 0.02, gm, -0.07, 0.17, 0.16, headG); mk(0.1, 0.06, 0.02, gm, 0.07, 0.17, 0.16, headG); mk(0.04, 0.02, 0.02, gm, 0, 0.18, 0.16, headG); }
  if (o.beard) mk(0.26, 0.1, 0.04, mHair, 0, 0.04, 0.15, headG);
  root.userData = { legs, arms, headG, head, fMat, body, torso, walkT: Math.random() * 10, skin };
  return root;
}
// Macht aus einer Figur ein Monster: länger, dünner, lange Arme, schwarze Hände
export function monsterize(p) {
  const u = p.userData; u.monster = true;
  u.body.scale.set(0.86, 1.2, 0.86);
  u.arms.forEach(a => { a.scale.set(0.8, 1.55, 0.8); a.traverse(o => { if (o.isMesh) o.material = new THREE.MeshLambertMaterial({ color: '#0a0a0a' }); }); });
  u.headG.scale.set(1.08, 1.18, 1.08);
  p.userData.monsterFace = true;
  setFace(p, 'monster');
}
// Zuckender Kopf & schiefe Haltung
export function twitch(p, t) {
  const u = p.userData; if (!u.monster) return;
  const k = Math.sin(t * 23) > 0.93 ? 1 : 0;
  u.headG.rotation.z = 0.35 + k * (Math.random() - 0.5) * 0.9;
  u.headG.rotation.x = -0.15 + k * (Math.random() - 0.5) * 0.5;
  u.arms.forEach((a, i) => { a.rotation.x = -0.15 + Math.sin(t * 1.3 + i) * 0.08; a.rotation.z = (i ? -1 : 1) * 0.08; });
}
export function setFace(p, style, opts) {
  const u = p.userData; u.fMat.map = faceTex(style, u.skin, opts || {}); u.fMat.needsUpdate = true;
}
// Laufanimation: speed 0 = stehen
export function animPerson(p, dt, speed, sitting = false) {
  const u = p.userData;
  if (sitting) {
    u.legs.forEach(l => { l.rotation.x = -Math.PI / 2; });
    u.arms.forEach(a => { a.rotation.x = -0.6; });
    u.body.position.y = -0.36;
    return;
  }
  u.body.position.y = 0;
  u.walkT += dt * speed * 5.5;
  const a = speed > 0.05 ? Math.sin(u.walkT) * 0.55 : 0;
  u.legs[0].rotation.x += (a - u.legs[0].rotation.x) * Math.min(1, dt * 12);
  u.legs[1].rotation.x += (-a - u.legs[1].rotation.x) * Math.min(1, dt * 12);
  if (!u.armsFixed) {
    u.arms[0].rotation.x += (-a * 0.8 - u.arms[0].rotation.x) * Math.min(1, dt * 12);
    u.arms[1].rotation.x += (a * 0.8 - u.arms[1].rotation.x) * Math.min(1, dt * 12);
  }
}

// ---------- Essen ----------
export function makeDish(name, dirty = false) {
  const g = new THREE.Group();
  const L = (c) => new THREE.MeshLambertMaterial({ color: c });
  const plate = new THREE.Mesh(new THREE.CylinderGeometry(0.17, 0.14, 0.03, 10), L(dirty ? '#b9b49a' : '#efefe6'));
  plate.position.y = 0.015; g.add(plate);
  const cyl = (r, h, c, y) => { const m = new THREE.Mesh(new THREE.CylinderGeometry(r, r, h, 8), L(c)); m.position.y = y; g.add(m); return m; };
  if (dirty) { const s = cyl(0.06, 0.005, '#6a4a2a', 0.033); s.position.x = 0.04; return g; }
  if (name === 'Burger') { cyl(0.09, 0.03, '#c98a3a', 0.05); cyl(0.095, 0.02, '#3a7a2a', 0.075); cyl(0.09, 0.035, '#5a2f18', 0.1); cyl(0.09, 0.045, '#d9993f', 0.14); }
  else if (name === 'Suppe') { const b = cyl(0.11, 0.07, '#e4e0d0', 0.065); cyl(0.095, 0.01, '#c4642a', 0.1); }
  else if (name === 'Pommes') { const b = new THREE.Mesh(new THREE.BoxGeometry(0.12, 0.08, 0.08), L('#c22a1a')); b.position.y = 0.07; g.add(b);
    for (let i = 0; i < 6; i++) { const f = new THREE.Mesh(new THREE.BoxGeometry(0.015, 0.09, 0.015), L('#f2c94c')); f.position.set(-0.04 + i * 0.016, 0.13, (i % 2) * 0.02 - 0.01); g.add(f); } }
  else if (name === 'Pizza') { cyl(0.16, 0.025, '#d9a35a', 0.04); cyl(0.14, 0.01, '#c23a1a', 0.055);
    for (let i = 0; i < 5; i++) { const m = cyl(0.022, 0.01, '#f0e0a0', 0.062); m.position.x = Math.cos(i * 1.3) * 0.08; m.position.z = Math.sin(i * 1.3) * 0.08; } }
  else if (name === 'Dions Suppe') { cyl(0.11, 0.07, '#d8d4c0', 0.065); cyl(0.095, 0.01, '#7a2a1a', 0.1); }
  else if (name === 'burnt') { cyl(0.09, 0.06, '#1a1410', 0.06); }
  return g;
}

// ---------- Schrift-Schild (Sprite) ----------
export function textSprite(text, color = '#e8eedd', bg = 'rgba(0,0,0,.75)', scale = 0.45) {
  const c = document.createElement('canvas'); c.width = 64; c.height = 32;
  const t = new THREE.CanvasTexture(c); t.magFilter = THREE.NearestFilter; t.minFilter = THREE.NearestFilter; t.colorSpace = THREE.SRGBColorSpace;
  const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: t, depthTest: true, transparent: true, fog: false }));
  sp.scale.set(scale, scale / 2, 1);
  sp.raycast = () => {};
  sp.userData.set = (txt, col = color, b = bg) => {
    const g = c.getContext('2d'); g.clearRect(0, 0, 64, 32);
    g.fillStyle = b; g.fillRect(4, 4, 56, 22);
    g.fillStyle = col; g.font = 'bold 14px monospace'; g.textAlign = 'center'; g.textBaseline = 'middle';
    g.fillText(txt, 32, 16); t.needsUpdate = true;
  };
  sp.userData.set(text);
  return sp;
}
// Fläche mit Text (Schilder, Speisekarte)
export function textPlane(w, h, lines, opts = {}) {
  const px = opts.px || 64, c = document.createElement('canvas');
  c.width = Math.round(w * px); c.height = Math.round(h * px);
  const t = new THREE.CanvasTexture(c); t.magFilter = THREE.NearestFilter; t.minFilter = THREE.NearestFilter; t.colorSpace = THREE.SRGBColorSpace;
  const m = new THREE.MeshLambertMaterial({ map: t, emissive: opts.glow ? new THREE.Color(opts.glow) : new THREE.Color(0), emissiveMap: opts.glow ? t : null });
  const mesh = new THREE.Mesh(new THREE.PlaneGeometry(w, h), m);
  mesh.userData.draw = (ls, o2 = {}) => {
    const g = c.getContext('2d'); const oo = { ...opts, ...o2 };
    g.fillStyle = oo.bg || '#1e2a1e'; g.fillRect(0, 0, c.width, c.height);
    if (oo.border) { g.strokeStyle = oo.border; g.lineWidth = 2; g.strokeRect(2, 2, c.width - 4, c.height - 4); }
    g.fillStyle = oo.fg || '#e8eedd'; g.textAlign = 'center'; g.textBaseline = 'middle';
    const fs = oo.fs || Math.floor(c.height / (ls.length + 1));
    g.font = `bold ${fs}px monospace`;
    ls.forEach((l, i) => g.fillText(l, c.width / 2, (i + 1) * c.height / (ls.length + 1)));
    t.needsUpdate = true;
  };
  mesh.userData.draw(lines);
  return mesh;
}

// ---------- Spiegel (selbstgebaute Spiegelung) ----------
export class Mirror {
  constructor(w, h, res = 160) {
    this.rt = new THREE.WebGLRenderTarget(res, Math.round(res * h / w));
    this.cam = new THREE.PerspectiveCamera();
    this.cam.layers.enable(1);
    this.tm = new THREE.Matrix4();
    this.mesh = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.ShaderMaterial({
      uniforms: { tex: { value: this.rt.texture }, tm: { value: this.tm } },
      vertexShader: `uniform mat4 tm; varying vec4 vP; void main(){ vec4 wp = modelMatrix*vec4(position,1.0); vP = tm*wp; gl_Position = projectionMatrix*viewMatrix*wp; }`,
      fragmentShader: `uniform sampler2D tex; varying vec4 vP; void main(){ vec2 uv = vP.xy/vP.w; vec3 c = texture2D(tex, uv).rgb; gl_FragColor = vec4(c*0.82 + vec3(0.02,0.035,0.03), 1.0); }`,
    }));
    this.n = new THREE.Vector3(); this.p = new THREE.Vector3();
  }
  update(renderer, scene, cam) {
    const m = this.mesh; m.updateMatrixWorld();
    this.p.setFromMatrixPosition(m.matrixWorld);
    this.n.set(0, 0, 1).applyQuaternion(m.getWorldQuaternion(new THREE.Quaternion()));
    const cp = cam.getWorldPosition(new THREE.Vector3());
    const dv = cp.clone().sub(this.p);
    if (dv.dot(this.n) < 0 || dv.length() > 9) return false;
    const refl = (v) => v.sub(this.n.clone().multiplyScalar(2 * v.clone().sub(this.p).dot(this.n)));
    const dir = new THREE.Vector3(0, 0, -1).applyQuaternion(cam.getWorldQuaternion(new THREE.Quaternion()));
    const up = new THREE.Vector3(0, 1, 0).applyQuaternion(cam.getWorldQuaternion(new THREE.Quaternion()));
    const vpos = refl(cp.clone());
    const target = refl(cp.clone().add(dir));
    const vup = up.clone().sub(this.n.clone().multiplyScalar(2 * up.dot(this.n)));
    this.cam.position.copy(vpos); this.cam.up.copy(vup); this.cam.lookAt(target);
    this.cam.projectionMatrix.copy(cam.projectionMatrix);
    this.cam.updateMatrixWorld();
    this.cam.far = cam.far;
    this.tm.set(0.5, 0, 0, 0.5, 0, 0.5, 0, 0.5, 0, 0, 0.5, 0.5, 0, 0, 0, 1);
    this.tm.multiply(this.cam.projectionMatrix).multiply(this.cam.matrixWorldInverse);
    // Schräge Near-Plane: alles hinter dem Spiegel wird abgeschnitten (wie bei THREE.Reflector)
    const plane = new THREE.Plane().setFromNormalAndCoplanarPoint(this.n, this.p);
    plane.applyMatrix4(this.cam.matrixWorldInverse);
    const clip = new THREE.Vector4(plane.normal.x, plane.normal.y, plane.normal.z, plane.constant);
    const pm = this.cam.projectionMatrix, e = pm.elements, q = new THREE.Vector4();
    q.x = (Math.sign(clip.x) + e[8]) / e[0]; q.y = (Math.sign(clip.y) + e[9]) / e[5]; q.z = -1; q.w = (1 + e[10]) / e[14];
    clip.multiplyScalar(2 / clip.dot(q));
    e[2] = clip.x; e[6] = clip.y; e[10] = clip.z + 1 - 0.003; e[14] = clip.w;
    this.cam.projectionMatrixInverse.copy(pm).invert();
    m.visible = false;
    const old = renderer.getRenderTarget();
    renderer.setRenderTarget(this.rt); renderer.clear(); renderer.render(scene, this.cam);
    renderer.setRenderTarget(old);
    m.visible = true;
    return true;
  }
}

// =====================================================================
//  RESTAURANT „SONNE“
//  Gastraum x -5..5, z 0..8 · Küche x -5..5, z -6..0 · Bad x -8..-5, z 4..8
//  Anbau x 5..12, z 0..8 · Kühlraum x 5..8, z -6..-1
// =====================================================================
export function buildRestaurant(W) {
  const R = new THREE.Group(); W.scene.add(R);
  const H = 3;
  const mWall = mat('#ffffff', 'wall', [3, 1.2]), mLow = mat('#ffffff', 'wallLow', [3, 0.5]);
  const mKWall = mat('#ffffff', 'kitchenTile', [4, 2]);
  const mWood = mat('#ffffff', 'wood'), mMetal = mat('#ffffff', 'metal'), mDark = mat('#2a2f2a');
  const mCounter = mat('#5d6e52'), mWhite = mat('#e4e6da');
  const refs = { lights: [], tables: [], appliances: {}, R };

  // Böden & Decken
  const floor = (x0, x1, z0, z1, m, y = 0) => {
    const f = new THREE.Mesh(new THREE.PlaneGeometry(x1 - x0, z1 - z0), m);
    f.rotation.x = -Math.PI / 2; f.position.set((x0 + x1) / 2, y, (z0 + z1) / 2); R.add(f); return f;
  };
  const ceil = (x0, x1, z0, z1, m) => { const c = floor(x0, x1, z0, z1, m, H); c.rotation.x = Math.PI / 2; return c; };
  refs.diningFloor = floor(-5, 5, 0, 8, mat('#ffffff', 'tile', [10, 8]));
  refs.floorTile = refs.diningFloor.material; refs.floorWood = mat('#d8b890', 'wood', [12, 10]);
  refs.mWall = mWall; refs.mLow = mLow;
  floor(-5, 5, -6, 0, mat('#ffffff', 'kitchenTile', [10, 6]));
  floor(-8, -5, 4, 8, mat('#ffffff', 'kitchenTile', [3, 4]));
  const anbauFloor = floor(5, 12, 0, 8, mat('#ffffff', 'tile', [7, 8]));
  floor(5, 8, -6, -1, mat('#ffffff', 'frost', [3, 5]));
  ceil(-8, 12, -6, 8, mat('#ffffff', 'ceil', [20, 14]));
  // Straße draußen
  floor(-40, 40, 8, 40, mat('#ffffff', 'street', [40, 16]), -0.02);
  const sidewalk = floor(-40, 40, 8, 11, mat('#8a8a80', 'street', [40, 2]), 0.0);
  floor(-40, 40, 19, 21.2, mat('#8a8a80', 'street', [40, 2]), 0.0);

  // ---- Wände ----
  // Außenwand Süd (Eingang z=8) mit Tür und 2 Fenstern
  const front = W.wallX(R, 8, -8, 12, H, mWall, [[-0.6, 0.6, 2.3], [-4.2, -2.2, 2.2, 0.9], [2.2, 4.2, 2.2, 0.9], [6.5, 10.5, 2.2, 0.9]]);
  // Unterputz-Streifen innen
  W.box(R, 4.3, 0.9, 0.02, mLow, -2.85, 0, 7.88); W.box(R, 4.3, 0.9, 0.02, mLow, 2.85, 0, 7.88); // Sockel, Türöffnung frei
  // Fensterglas
  const glassM = new THREE.MeshLambertMaterial({ color: '#2a3a3a', emissive: '#0c1814', transparent: true, opacity: 0.55 });
  for (const x of [-3.2, 3.2, 8.5]) { const gl = new THREE.Mesh(new THREE.PlaneGeometry(x === 8.5 ? 4 : 2, 1.3), glassM); gl.position.set(x, 1.55, 8); R.add(gl); }
  refs.windowAnbau = R.children[R.children.length - 1];
  // Nord-Außenwand Küche
  W.wallX(R, -6, -5, 8, H, mKWall);
  // West-Außenwand Küche (mit Hintertür z -4.6..-3.6)
  W.wallZ(R, -5, -6, 0, H, mKWall, [[-4.6, -3.6, 2.2]]);
  // Bad-Außenwände
  W.wallZ(R, -8, 4, 8, H, mKWall);
  W.wallX(R, 4, -8, -5, H, mKWall);
  // Gastraum West (zum Bad, Tür z 4.6..5.6), Teil z 0..4
  W.wallZ(R, -5, 0, 8, H, mWall, [[4.6, 5.6, 2.2]]);
  // Wand Gastraum/Küche (z=0) mit Durchreiche x 0.2..2.2 und Küchentür x 3.6..4.6
  W.wallX(R, 0, -5, 5, H, mKWall, [[0.2, 2.2, 1.9, 1.0], [3.6, 4.6, 2.2]]);
  // Ost-Wand Gastraum (x=5) – zum Anbau. Vor dem Umbau geschlossen.
  refs.anbauWall = W.wallZ(R, 5, 0, 8, H, mWall);
  refs.anbauOpen = new THREE.Group(); R.add(refs.anbauOpen);
  // (Öffnung wird später erzeugt)
  // Anbau-Außenwände
  W.wallZ(R, 12, 0, 8, H, mWall);
  W.wallX(R, 0, 5, 12, H, mWall);
  // Kühlraum: Wand x=5 (Küche) mit Tür z -4.5..-3.5, Wand x=8, Wand z=-1
  W.wallZ(R, 5, -6, -1, H, mKWall, [[-4.5, -3.5, 2.2]]);
  W.wallZ(R, 8, -6, -1, H, mat('#ffffff', 'frost', [3, 2]));
  W.wallX(R, -1, 5, 8, H, mat('#ffffff', 'frost', [3, 2]));
  W.wallZ(R, 5, -1, 0, H, mKWall);

  // ---- Eingangstür ----
  const doorPivot = new THREE.Group(); doorPivot.position.set(-0.6, 0, 8); R.add(doorPivot);
  // Glastür mit Alurahmen
  const doorM = mat('#9aa09a'), brass = mat('#d8b860');
  W.box(doorPivot, 0.1, 2.3, 0.06, doorM, 0.05, 0, 0); W.box(doorPivot, 0.1, 2.3, 0.06, doorM, 1.15, 0, 0);
  W.box(doorPivot, 1.2, 0.1, 0.06, doorM, 0.6, 2.2, 0); W.box(doorPivot, 1.2, 0.12, 0.06, doorM, 0.6, 0, 0);
  const pane = new THREE.Mesh(new THREE.PlaneGeometry(1.02, 2.08), new THREE.MeshLambertMaterial({ color: '#a8c8c8', emissive: '#0a1410', transparent: true, opacity: 0.22, side: THREE.DoubleSide, depthWrite: false }));
  pane.position.set(0.6, 1.16, 0); doorPivot.add(pane);
  // Druckstange innen, Griff außen
  W.box(doorPivot, 0.04, 0.5, 0.04, brass, 1.0, 0.8, -0.09); for (const hy of [0.85, 1.25]) W.box(doorPivot, 0.04, 0.04, 0.07, brass, 1.0, hy, -0.055);
  W.box(doorPivot, 0.04, 0.5, 0.04, brass, 1.0, 0.8, 0.09); for (const hy of [0.85, 1.25]) W.box(doorPivot, 0.04, 0.04, 0.07, brass, 1.0, hy, 0.055);
  refs.door = doorPivot;
  // Holz-Türrahmen
  const frameM = mat('#a87a4a', 'wood');
  W.box(R, 0.1, 2.4, 0.3, frameM, -0.65, 0, 8); W.box(R, 0.1, 2.4, 0.3, frameM, 0.65, 0, 8); W.box(R, 1.4, 0.12, 0.3, frameM, 0, 2.3, 8);
  W.box(R, 1.4, 0.03, 0.32, mat('#6a6a62'), 0, 0, 8); // Schwelle
  // Türglocke über der Tür (innen)
  const bellG = new THREE.Group(); bellG.position.set(0.35, 2.22, 7.84); R.add(bellG); refs.doorBell = bellG;
  W.box(bellG, 0.02, 0.1, 0.02, brass, 0, 0, 0);
  const bl = new THREE.Mesh(new THREE.ConeGeometry(0.06, 0.1, 6, 1, true), brass); bl.position.y = -0.04; bellG.add(bl);
  // Fußmatten
  const matIn = textPlane(1.3, 0.7, ['WILLKOMMEN'], { bg: '#5a1a14', fg: '#d8b880', border: '#3a0a08', fs: 11, px: 96 });
  matIn.rotation.x = -Math.PI / 2; matIn.position.set(0, 0.006, 7.45); R.add(matIn);
  const matOut = new THREE.Mesh(new THREE.PlaneGeometry(1.2, 0.6), mat('#3a3a32')); matOut.rotation.x = -Math.PI / 2; matOut.position.set(0, 0.01, 8.5); R.add(matOut);
  // Markise über dem Eingang
  { const c = document.createElement('canvas'); c.width = 16; c.height = 4; const g = c.getContext('2d');
    for (let i = 0; i < 16; i++) { g.fillStyle = i % 4 < 2 ? '#a82a22' : '#efe6d0'; g.fillRect(i, 0, 1, 4); }
    const t = new THREE.CanvasTexture(c); t.magFilter = THREE.NearestFilter; t.colorSpace = THREE.SRGBColorSpace; refs.awningTex = t;
    const am = new THREE.MeshLambertMaterial({ map: t, side: THREE.DoubleSide });
    const aw = new THREE.Mesh(new THREE.PlaneGeometry(2.4, 1.15), am); aw.position.set(0, 2.2, 8.55); aw.rotation.x = -Math.PI / 2 + 0.45; R.add(aw);
    const val = new THREE.Mesh(new THREE.PlaneGeometry(2.4, 0.16), am); val.position.set(0, 1.88, 9.07); R.add(val);
    for (const ax of [-1.15, 1.15]) W.box(R, 0.03, 0.03, 1.1, mDark, ax, 2.0, 8.55).rotation.x = -0.45; }
  // Wandlampen neben der Tür
  for (const lx of [-0.95, 0.95]) { W.box(R, 0.12, 0.05, 0.14, mDark, lx, 2.0, 8.16); W.box(R, 0.1, 0.18, 0.1, new THREE.MeshBasicMaterial({ color: '#ffe0a0' }), lx, 1.82, 8.2); }
  // Kundenstopper (Aufsteller) auf dem Bürgersteig
  { const st = new THREE.Group(); st.position.set(1.7, 0, 8.85); st.rotation.y = -0.3; R.add(st);
    const board = textPlane(0.55, 0.75, ['HEUTE', 'SUPPE', '6 €', 'BURGER', '9 €'], { bg: '#1a221a', fg: '#e8eedd', border: '#8a6a3a', fs: 7, px: 64 });
    for (const sgn of [1, -1]) { const b = board.clone(); b.position.set(0, 0.42, sgn * 0.12); b.rotation.x = sgn * 0.25; if (sgn < 0) b.rotation.y = Math.PI; st.add(b); }
    W.col(1.4, 2.0, 8.6, 9.1); }
  // Schild OPEN/CLOSED: hängt an einer Kordel, zwei Seiten, wird umgedreht
  const signPivot = new THREE.Group(); signPivot.position.set(0.6, 1.72, 0); doorPivot.add(signPivot);
  const sIn = textPlane(0.5, 0.25, ['GESCHLOSSEN'], { bg: '#2a1a1a', fg: '#ff5a4a', border: '#c9c4a0', fs: 14, px: 192 });
  sIn.position.set(0, 0, -0.06); sIn.rotation.y = Math.PI; signPivot.add(sIn);
  const sOut = textPlane(0.5, 0.25, ['GESCHLOSSEN'], { bg: '#2a1a1a', fg: '#ff5a4a', border: '#c9c4a0', fs: 14, px: 192 });
  sOut.position.set(0, 0, 0.06); signPivot.add(sOut);
  for (const sx of [-0.17, 0.17]) for (const zz of [-0.06, 0.06]) { const c = W.box(signPivot, 0.01, 0.2, 0.01, mDark, sx * 0.6, 0.11, zz); c.rotation.z = -sx * 1.6; }
  W.box(doorPivot, 0.04, 0.04, 0.16, mat('#c9c4a0'), 0.6, 1.95, 0);
  signPivot.userData.draw = (lines, o) => { sIn.userData.draw(lines, o); sOut.userData.draw(lines, o); };
  refs.sign = signPivot;
  // Tür blockiert, solange sie zu ist
  refs.doorBlock = W.col(-0.7, 0.7, 7.9, 8.1);
  // Draußen: Grenzen (Bürgersteig + Straße vor dem Laden)
  W.col(-40, -30, 8, 40); W.col(30, 40, 8, 40); W.col(-40, 40, 20.9, 40);
  W.col(-40, -8.1, -20, 8.1); W.col(12.1, 40, -20, 8.1);
  // Bordstein
  W.box(R, 80, 0.12, 0.2, mat('#6a6a62'), 0, 0, 11.05); W.box(R, 80, 0.12, 0.2, mat('#6a6a62'), 0, 0, 18.95);

  // ---- Lichtschalter neben der Tür ----
  const sw = W.box(R, 0.12, 0.18, 0.04, mWhite, 1.1, 1.25, 7.87);
  refs.lightSwitch = sw;

  // ---- Theke + Kasse ----
  // Theke steht frei: rechts (bei x -1.5) kommt man dahinter
  W.box(R, 3.4, 1.0, 0.6, mCounter, -3.3, 0, 1.52, true);
  W.box(R, 3.5, 0.06, 0.72, mWood, -3.3, 1.0, 1.52);
  // ---- BAR hinter der Theke: Unterschrank mit Getränkekühlung, Regale mit Flaschen ----
  const bar = new THREE.Group(); R.add(bar); refs.bar = bar;
  W.box(bar, 3.2, 0.95, 0.28, mat('#3a2a1e'), -3.4, 0, 0.25); W.col(-5, -1.8, 0.1, 0.39);
  W.box(bar, 3.24, 0.04, 0.32, mWood, -3.4, 0.95, 0.25);
  const coolM = new THREE.MeshLambertMaterial({ color: '#9ad8ff', emissive: '#1a4a5a' });
  const cool = new THREE.Mesh(new THREE.PlaneGeometry(1.1, 0.7), coolM); cool.position.set(-4.3, 0.47, 0.395); bar.add(cool);
  const bottleCols = ['#c22a1a', '#2a7a2a', '#e8a82a', '#1a1a1a', '#e8e8e0', '#7a2a6a', '#2a4a8a'];
  for (let i = 0; i < 9; i++) W.box(bar, 0.07, 0.2, 0.07, mat(bottleCols[i % 7]), -4.75 + i * 0.11, 0.12 + (i % 2) * 0.28, 0.37);
  // Zapfhahn / Limo-Spender und Kaffeemaschine auf dem Unterschrank
  const disp = new THREE.Group(); disp.position.set(-3.2, 0.99, 0.27); bar.add(disp);
  W.box(disp, 0.5, 0.45, 0.25, mat('#b9bcb4'), 0, 0, 0);
  for (let i = 0; i < 3; i++) { W.box(disp, 0.04, 0.08, 0.06, mat(['#c22a1a', '#e8a82a', '#2a7a2a'][i]), -0.14 + i * 0.14, 0.2, 0.15); }
  const coffee = new THREE.Group(); coffee.position.set(-2.25, 0.99, 0.27); bar.add(coffee); refs.coffee = coffee;
  W.box(coffee, 0.35, 0.5, 0.3, mat('#2a2a2a'), 0, 0, 0); W.box(coffee, 0.2, 0.04, 0.12, mMetal, 0, 0.12, 0.12);
  W.box(coffee, 0.1, 0.06, 0.02, new THREE.MeshBasicMaterial({ color: '#7aff9a' }), 0, 0.38, 0.155);
  coffee.visible = false;
  // Gläser
  for (let i = 0; i < 5; i++) { const gl = new THREE.Mesh(new THREE.CylinderGeometry(0.035, 0.03, 0.1, 6), new THREE.MeshLambertMaterial({ color: '#cfe8e8', transparent: true, opacity: 0.6 })); gl.position.set(-4.6 + i * 0.09, 1.04, 0.3); bar.add(gl); }
  // Wandregale mit Flaschen
  for (const y of [1.3, 1.62]) {
    W.box(bar, 2.9, 0.04, 0.2, mWood, -3.45, y, 0.2);
    for (let i = 0; i < 16; i++) { const b = W.box(bar, 0.06, 0.2 + (i % 3) * 0.04, 0.06, mat(bottleCols[(i * 3 + (y > 1.4 ? 1 : 0)) % 7]), -4.75 + i * 0.175, y + 0.04, 0.2); }
  }
  const barSign = textPlane(0.7, 0.2, ['BAR'], { bg: '#1a0a0a', fg: '#ffb27a', fs: 16, glow: '#ffffff' });
  barSign.position.set(-4.35, 2.1, 0.12); R.add(barSign);
  // Wandtelefon am Ende der Bar
  const wph = new THREE.Group(); wph.position.set(-1.65, 1.35, 0.14); R.add(wph); refs.wallPhone = wph;
  W.box(wph, 0.2, 0.3, 0.08, mat('#c9b88a'), 0, 0, 0);
  const hset = W.box(wph, 0.06, 0.26, 0.07, mat('#a8986a'), -0.04, 0.02, 0.07); refs.handset = hset;
  W.box(wph, 0.12, 0.1, 0.01, mat('#3a3a32'), 0.03, 0.12, 0.045);
  const reg = new THREE.Group(); reg.position.set(-3.3, 1.06, 1.52); R.add(reg);
  W.box(reg, 0.5, 0.18, 0.4, mat('#cfcab0'), 0, 0, 0);
  W.box(reg, 0.42, 0.14, 0.08, mat('#cfcab0'), 0, 0.18, -0.12);
  const regScreen = textPlane(0.36, 0.1, ['0.00'], { bg: '#061006', fg: '#4aff7a', fs: 18, glow: '#ffffff' });
  regScreen.position.set(0, 0.26, -0.165); regScreen.rotation.y = Math.PI; reg.add(regScreen);
  const regScreen2 = new THREE.Mesh(regScreen.geometry, regScreen.material); regScreen2.position.set(0, 0.26, -0.075); reg.add(regScreen2);
  refs.register = reg; refs.regScreen = regScreen;
  // Papas Zettel
  const noteM = new THREE.Mesh(new THREE.PlaneGeometry(0.22, 0.28), mat('#ece6c8'));
  noteM.rotation.x = -Math.PI / 2; noteM.rotation.z = 0.3; noteM.position.set(-2.4, 1.065, 1.62); R.add(noteM);
  refs.note = noteM;
  // Speisekarte an der Wand
  const menuBoard = textPlane(1.6, 0.9, ['SPEISEKARTE', 'Suppe   6 €', 'Burger  9 €'], { bg: '#1a221a', fg: '#e8eedd', border: '#8a7a4a' });
  menuBoard.position.set(-2.55, 2.3, 0.11); R.add(menuBoard); refs.menuBoard = menuBoard;
  // Durchreiche-Bord
  W.box(R, 2.0, 0.05, 0.7, mMetal, 1.2, 1.0, 0);
  refs.passSpots = [new THREE.Vector3(0.6, 1.05, 0), new THREE.Vector3(1.2, 1.05, 0), new THREE.Vector3(1.8, 1.05, 0)];
  refs.passZone = W.box(R, 2.0, 0.6, 0.7, new THREE.MeshBasicMaterial({ visible: false }), 1.2, 1.05, 0);
  // Klingel
  const bell = new THREE.Mesh(new THREE.SphereGeometry(0.05, 6, 4, 0, Math.PI * 2, 0, Math.PI / 2), mat('#c9b25a'));
  bell.position.set(2.05, 1.05, 0.2); R.add(bell);

  // ---- Tische ----
  const tableSlots = [[-3.4, 3.6], [0, 3.6], [-1.7, 5.9], [3.4, 3.6], [1.7, 5.9], [7, 3.4], [10.2, 3.4], [8.6, 5.9], [-3.6, 9.45], [3.4, 9.45], [8.4, 9.45]];
  refs.cloths = []; refs.flowers = [];
  tableSlots.forEach(([x, z], i) => {
    const g = new THREE.Group(); g.position.set(x, 0, z); R.add(g);
    W.box(g, 1.0, 0.05, 1.0, mWood, 0, 0.72, 0);
    W.box(g, 0.1, 0.72, 0.1, mDark, 0, 0, 0);
    W.box(g, 0.5, 0.03, 0.5, mDark, 0, 0, 0);
    for (const s of [-1, 1]) {
      W.box(g, 0.42, 0.05, 0.42, mat('#6a2a22'), 0, 0.44, s * 0.75);
      W.box(g, 0.42, 0.5, 0.05, mat('#6a2a22'), 0, 0.47, s * 0.95);
      for (const lx of [-0.17, 0.17]) for (const lz of [-0.17, 0.17]) W.box(g, 0.04, 0.44, 0.04, mDark, lx, 0, s * 0.75 + lz);
    }
    const tname = [1, 2, 3, 4, 5, 6, 8, 9, 10, 11, 12][i]; // es gibt keinen Tisch 7 …
    const cloth = new THREE.Mesh(new THREE.BoxGeometry(1.08, 0.012, 1.08), mat('#e8dcc8')); cloth.position.y = 0.776; cloth.visible = false; g.add(cloth); refs.cloths.push(cloth);
    const vase = new THREE.Group(); vase.position.set(0.25, 0.775, -0.25); vase.visible = false; g.add(vase); refs.flowers.push(vase);
    W.box(vase, 0.06, 0.12, 0.06, mat('#3a6a8a'), 0, 0, 0);
    for (let k = 0; k < 3; k++) { const fl = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.05, 0.05), mat(['#e83a5a', '#ffd24a', '#e8e8ff'][k])); fl.position.set(-0.03 + k * 0.03, 0.2 + (k % 2) * 0.04, 0); vase.add(fl); W.box(vase, 0.01, 0.1, 0.01, mat('#3a7a3a'), -0.03 + k * 0.03, 0.1, 0); }
    if (i >= 8) { // Terrasse: Sonnenschirm
      W.box(g, 0.05, 2.2, 0.05, mWhite, 0, 0, 0);
      const um = new THREE.Mesh(new THREE.ConeGeometry(1.1, 0.4, 8), mat(i % 2 ? '#a83a2a' : '#e8d8b0')); um.position.y = 2.25; g.add(um);
    }
    const num = textSprite('T' + tname, '#e8eedd', 'rgba(0,0,0,0)', 0.3); num.position.set(0, 0.82, 0); g.add(num);
    const c = W.col(x - 0.55, x + 0.55, z - 0.98, z + 0.98); c.on = false; c.thin = true; // Tisch + beide Stühle
    g.visible = false;
    refs.tables.push({ i, name: tname, g, x, z, col: c, seat: new THREE.Vector3(x, 0, z + 0.75), seat2: new THREE.Vector3(x, 0, z - 0.75), cust: null, dirty: null, active: false, num });
  });
  // Tisch 7 (gibt es eigentlich nicht …)
  {
    const g = new THREE.Group(); g.position.set(0, 0, 5.9); R.add(g);
    W.box(g, 1.0, 0.05, 1.0, mat('#3a2418'), 0, 0.72, 0);
    W.box(g, 0.1, 0.72, 0.1, mDark, 0, 0, 0);
    W.box(g, 0.42, 0.05, 0.42, mat('#3a1a16'), 0, 0.44, -0.75);
    W.box(g, 0.42, 0.5, 0.05, mat('#3a1a16'), 0, 0.47, -0.95);
    const cloth = new THREE.Mesh(new THREE.PlaneGeometry(1.1, 1.1), mat('#e8e0d0')); cloth.rotation.x = -Math.PI / 2; cloth.position.y = 0.775; g.add(cloth);
    const num = textSprite('T7', '#ff5a4a', 'rgba(0,0,0,0)', 0.3); num.position.set(0, 0.85, 0); g.add(num);
    g.visible = false; refs.table7 = g;
  }

  // ---- Küche ----
  const app = (key, x, label, color, dishes) => {
    const g = new THREE.Group(); g.position.set(x, 0, -5.6); R.add(g);
    W.box(g, 1.2, 0.9, 0.7, mat(color), 0, 0, 0, false);
    W.col(x - 0.6, x + 0.6, -5.95, -5.25);
    const top = W.box(g, 1.2, 0.04, 0.7, mat('#3a3a3a'), 0, 0.9, 0);
    const smoke = new THREE.Group(); smoke.position.y = 1.1; g.add(smoke);
    for (let i = 0; i < 5; i++) { const s = new THREE.Mesh(new THREE.BoxGeometry(0.12, 0.12, 0.12), new THREE.MeshBasicMaterial({ color: '#cfd8c8', transparent: true, opacity: 0.4 })); smoke.add(s); }
    smoke.visible = false;
    const lbl = textSprite(label, '#e8eedd', 'rgba(0,0,0,.6)', 0.5); lbl.position.set(0, 1.55, 0.1); g.add(lbl);
    const prog = textSprite('', '#ffe27a', 'rgba(0,0,0,0)', 0.5); prog.position.set(0, 1.3, 0.2); g.add(prog);
    refs.appliances[key] = { key, g, x, label, dishes, smoke, prog, state: null, front: new THREE.Vector3(x, 0, -4.8), dishSpot: new THREE.Vector3(x, 0.95, -5.45), on: true };
    return g;
  };
  const stove = app('stove', -2, 'HERD', '#8a8f88', ['Burger', 'Suppe']);
  for (const bx of [-0.25, 0.25]) for (const bz of [-0.15, 0.15]) { const b = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.11, 0.02, 8), mat('#1a1a1a')); b.position.set(bx, 0.95, bz); stove.add(b); }
  const fryer = app('fryer', -0.6, 'FRITTEUSE', '#9a9f96', ['Pommes']);
  W.box(fryer, 0.8, 0.05, 0.4, mat('#c9a43a'), 0, 0.92, 0);
  const oven = app('oven', 0.9, 'PIZZAOFEN', '#7a3a2a', ['Pizza']);
  W.box(oven, 1.1, 0.7, 0.6, mat('#5a2a1a'), 0, 0.94, 0);
  W.box(oven, 0.6, 0.3, 0.02, mat('#110805'), 0, 1.1, 0.31);
  refs.appliances.fryer.g.visible = false; refs.appliances.fryer.on = false;
  refs.appliances.oven.g.visible = false; refs.appliances.oven.on = false;
  // Kühlschrank, Spüle, Arbeitsinsel, Abzugshaube
  W.box(R, 0.9, 2.0, 0.7, mat('#d9dccd'), -4.4, 0, -5.55, true);
  W.box(R, 0.04, 0.6, 0.04, mMetal, -4.0, 1.0, -5.18);
  const sink = new THREE.Group(); sink.position.set(3, 0, -5.6); R.add(sink);
  W.box(sink, 1.4, 0.9, 0.7, mat('#8a8f88'), 0, 0, 0); W.col(2.3, 3.7, -5.95, -5.25);
  W.box(sink, 0.7, 0.05, 0.45, mat('#2a3a3a'), 0, 0.88, 0);
  W.box(sink, 0.05, 0.35, 0.05, mMetal, 0, 0.9, -0.25); W.box(sink, 0.05, 0.05, 0.2, mMetal, 0, 1.22, -0.15);
  refs.sink = sink;
  const stream = new THREE.Mesh(new THREE.BoxGeometry(0.03, 0.3, 0.03), new THREE.MeshLambertMaterial({ color: '#9ad8ff', emissive: '#1a3a4a', transparent: true, opacity: 0.7 }));
  stream.position.set(0, 1.05, -0.05); stream.visible = false; sink.add(stream); refs.sinkStream = stream;
  W.box(R, 1.8, 0.9, 0.9, mat('#8a8f88'), -3.3, 0, -2.6, true);
  W.box(R, 1.8, 0.05, 0.9, mWood, -3.3, 0.9, -2.6);
  W.box(R, 3.2, 0.5, 0.8, mMetal, -0.5, 2.3, -5.6);
  // ---- Küche realistischer ----
  W.box(R, 0.5, 0.2, 0.5, mMetal, -0.5, 2.8, -5.7); // Abluftrohr zur Decke
  const mCab = mat('#c8ccc0'), mTop = mat('#5a5e58'), mHandle = mat('#2a2a2a');
  // Arbeitsflächen zwischen den Geräten (Unterschränke mit Griffen)
  const counter = (x0, x1, extra) => {
    const w = x1 - x0, cx = (x0 + x1) / 2;
    W.box(R, w, 0.88, 0.66, mCab, cx, 0, -5.62); W.box(R, w + 0.02, 0.04, 0.7, mTop, cx, 0.88, -5.6); W.col(x0, x1, -5.95, -5.27);
    for (let i = 0; i < Math.max(1, Math.round(w / 0.5)); i++) W.box(R, 0.18, 0.03, 0.03, mHandle, x0 + (i + 0.5) * w / Math.max(1, Math.round(w / 0.5)), 0.72, -5.28);
  };
  counter(-3.95, -2.6); counter(1.5, 2.3); counter(3.7, 4.25);
  // Hängeschränke
  const upper = (x0, x1) => { const w = x1 - x0, cx = (x0 + x1) / 2; W.box(R, w, 0.62, 0.36, mCab, cx, 1.68, -5.8); for (let i = 0; i < Math.max(1, Math.round(w / 0.55)); i++) W.box(R, 0.03, 0.14, 0.03, mHandle, x0 + (i + 0.5) * w / Math.max(1, Math.round(w / 0.55)), 1.74, -5.61); };
  upper(-3.95, -2.6); upper(1.6, 4.25);
  // Messerleiste + Kochlöffel an der Wand
  W.box(R, 0.6, 0.04, 0.02, mDark, -3.25, 1.3, -5.97);
  for (let i = 0; i < 5; i++) W.box(R, 0.025, 0.22, 0.008, mat(i < 3 ? '#d8d8d0' : '#6a4a2a'), -3.48 + i * 0.11, 1.12, -5.955);
  // Schneidebrett mit Gemüse und Messer
  W.box(R, 0.5, 0.03, 0.32, mat('#b8915a'), -3.3, 0.92, -5.5);
  for (const [x, c] of [[-3.42, '#c8321e'], [-3.32, '#c8321e'], [-3.17, '#4a8a2a']]) { const v = new THREE.Mesh(new THREE.SphereGeometry(0.05, 6, 4), mat(c)); v.position.set(x, 0.99, -5.5); R.add(v); }
  W.box(R, 0.22, 0.01, 0.03, mat('#d8d8d0'), -3.5, 0.955, -5.42);
  // Mikrowelle
  const mw = new THREE.Group(); mw.position.set(1.9, 0.92, -5.6); R.add(mw);
  W.box(mw, 0.5, 0.3, 0.36, mat('#e0e0d8'), 0, 0, 0); W.box(mw, 0.32, 0.22, 0.01, mat('#1a2020'), -0.06, 0.04, 0.18); W.box(mw, 0.06, 0.03, 0.01, new THREE.MeshBasicMaterial({ color: '#7aff9a' }), 0.17, 0.22, 0.185);
  // Teller-Stapel und Abtropfgestell neben der Spüle
  for (let i = 0; i < 6; i++) { const p = new THREE.Mesh(new THREE.CylinderGeometry(0.15, 0.13, 0.02, 10), mat('#efefe6')); p.position.set(3.98, 0.93 + i * 0.025, -5.55); R.add(p); }
  W.box(R, 0.5, 0.02, 0.35, mMetal, 3.0, 1.32, -5.82);
  for (let i = 0; i < 5; i++) { const p = new THREE.Mesh(new THREE.CylinderGeometry(0.13, 0.13, 0.015, 10), mat('#efefe6')); p.rotation.x = Math.PI / 2 - 0.25; p.position.set(2.82 + i * 0.09, 1.45, -5.8); R.add(p); }
  // Topf mit Deckel + Pfanne auf dem Herd
  { const st = refs.appliances.stove.g;
    const pot = new THREE.Mesh(new THREE.CylinderGeometry(0.13, 0.12, 0.18, 10), mMetal); pot.position.set(-0.25, 1.03, -0.15); st.add(pot);
    const lid = new THREE.Mesh(new THREE.CylinderGeometry(0.135, 0.135, 0.02, 10), mat('#9aa09a')); lid.position.set(-0.25, 1.13, -0.15); st.add(lid);
    W.box(st, 0.03, 0.03, 0.03, mDark, -0.25, 1.14, -0.15);
    const pan = new THREE.Mesh(new THREE.CylinderGeometry(0.14, 0.12, 0.04, 10), mat('#2a2a2a')); pan.position.set(0.25, 0.96, -0.15); st.add(pan);
    W.box(st, 0.26, 0.025, 0.04, mat('#2a2a2a'), 0.5, 0.97, -0.15); }
  // Töpfe/Pfannen hängen an einer Stange über der Kücheninsel
  W.box(R, 1.6, 0.03, 0.03, mMetal, -3.3, 2.15, -2.6);
  for (const ox of [-0.55, -0.15, 0.25, 0.6]) { W.box(R, 0.01, 0.25, 0.01, mDark, -3.3 + ox, 1.9, -2.6); const pn = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.1, 0.05, 8), mat(ox > 0 ? '#8a5a3a' : '#3a3a3a')); pn.rotation.x = Math.PI / 2; pn.position.set(-3.3 + ox, 1.8, -2.6); R.add(pn); }
  for (let i = 0; i < 2; i++) W.box(R, 0.02, 0.85, 0.02, mMetal, -4.0 + i * 1.4, 2.15, -2.6);
  // Insel: Schüsseln, Salz & Pfeffer, Ölflasche
  const bowl = new THREE.Mesh(new THREE.CylinderGeometry(0.14, 0.08, 0.09, 10), mat('#d8d8d0')); bowl.position.set(-3.8, 0.995, -2.75); R.add(bowl);
  W.box(R, 0.04, 0.1, 0.04, mat('#efefe6'), -2.75, 0.95, -2.45); W.box(R, 0.04, 0.1, 0.04, mat('#2a2a2a'), -2.68, 0.95, -2.45);
  W.box(R, 0.06, 0.25, 0.06, mat('#c8a832'), -2.62, 0.95, -2.8);
  // Wandregal mit Vorräten (West-Wand, über Kopfhöhe)
  for (const y of [1.75, 2.15]) { W.box(R, 0.28, 0.03, 1.3, mWood, -4.84, y, -2.6);
    for (let i = 0; i < 5; i++) W.box(R, 0.18, 0.2 + (i % 2) * 0.06, 0.18, mat(['#c8b888', '#8a3a2a', '#e8e0c8', '#4a6a3a', '#b87a3a'][(i + (y > 2 ? 2 : 0)) % 5]), -4.84, y + 0.03, -3.1 + i * 0.25); }
  // Bestell-Bonschiene über der Durchreiche (Küchenseite) + Wärmelampen
  W.box(R, 2.0, 0.03, 0.05, mMetal, 1.2, 1.97, -0.14);
  refs.ticketRail = new THREE.Group(); R.add(refs.ticketRail);
  for (const x of [0.6, 1.8]) { W.box(R, 0.5, 0.08, 0.16, mDark, x, 1.78, 0.02); W.box(R, 0.44, 0.02, 0.12, new THREE.MeshBasicMaterial({ color: '#ff8a3a' }), x, 1.77, 0.02); }
  // Gummimatten vor Herd und Spüle, Bodenablauf
  for (const [x, w] of [[-1.0, 3.4], [3.0, 1.5]]) { const mt = new THREE.Mesh(new THREE.PlaneGeometry(w, 0.7), mat('#1e2220')); mt.rotation.x = -Math.PI / 2; mt.position.set(x, 0.008, -4.85); R.add(mt); }
  const drain = new THREE.Mesh(new THREE.PlaneGeometry(0.25, 0.25), mat('#2a2e2a')); drain.rotation.x = -Math.PI / 2; drain.position.set(1.4, 0.009, -3.4); R.add(drain);
  // Küchenuhr (Wand zur Gaststube, Küchenseite)
  { const cg = new THREE.Group(); cg.position.set(-2.0, 2.35, -0.11); cg.rotation.y = Math.PI; R.add(cg); refs.clock = cg;
    const face = new THREE.Mesh(new THREE.CircleGeometry(0.2, 16), mat('#efefe6')); cg.add(face);
    const rim = new THREE.Mesh(new THREE.RingGeometry(0.2, 0.23, 16), mat('#2a2a2a')); cg.add(rim);
    for (let i = 0; i < 12; i++) { const t = new THREE.Mesh(new THREE.PlaneGeometry(0.015, i % 3 ? 0.03 : 0.05), mat('#2a2a2a')); t.position.set(Math.sin(i * Math.PI / 6) * 0.17, Math.cos(i * Math.PI / 6) * 0.17, 0.002); t.rotation.z = -i * Math.PI / 6; cg.add(t); }
    const hand = (len, w, z) => { const p = new THREE.Group(); p.position.z = z; const m = new THREE.Mesh(new THREE.PlaneGeometry(w, len), mat('#1a1a1a')); m.position.y = len / 2 - 0.02; p.add(m); cg.add(p); return p; };
    refs.clockH = hand(0.1, 0.02, 0.004); refs.clockM = hand(0.15, 0.012, 0.006); }
  // Mülleimer
  const bin = W.box(R, 0.45, 0.7, 0.45, mat('#2f4a2f'), 4.5, 0, -5.55, true); // in der Ecke neben der Spüle
  refs.bin = bin;
  // Abstellkammer / Mopp
  const mopG = new THREE.Group(); mopG.position.set(4.75, 0, -2.2); R.add(mopG);
  W.box(mopG, 0.05, 1.3, 0.05, mWood, 0, 0.05, 0);
  W.box(mopG, 0.3, 0.12, 0.12, mat('#c9c4a0'), 0, 0, 0);
  W.box(mopG, 0.4, 0.3, 0.4, mat('#c9b22a'), 0, 0, 0.35);
  refs.mop = mopG; W.col(4.55, 4.95, -2.45, -1.6);
  // Haken mit Dions Jacke
  const jacket = new THREE.Group(); jacket.position.set(4.85, 1.2, -1.2); R.add(jacket);
  W.box(jacket, 0.1, 0.7, 0.45, mat('#e9e9df'), 0, 0, 0); jacket.visible = false;
  refs.jacket = jacket;
  // Sicherungskasten
  const fuse = W.box(R, 0.1, 0.55, 0.4, mat('#6a6f5a'), -4.85, 1.2, -1.6);
  refs.fuse = fuse;
  // Hintertür (Feierabend)
  const back = W.box(R, 0.08, 2.2, 1.0, mat('#4a3a2a'), -4.95, 0, -4.1, true);
  const exitSign = textPlane(0.5, 0.18, ['AUSGANG'], { bg: '#0a3a1a', fg: '#7aff9a', fs: 12, glow: '#ffffff' });
  exitSign.position.set(-4.88, 2.45, -4.1); exitSign.rotation.y = Math.PI / 2; R.add(exitSign);
  refs.backDoor = back;
  // Kühlraumtür
  const coldPivot = new THREE.Group(); coldPivot.position.set(5, 0, -4.5); R.add(coldPivot);
  W.box(coldPivot, 0.12, 2.2, 1.0, mat('#b9c4c4'), 0, 0, 0.5);
  W.box(coldPivot, 0.06, 0.08, 0.3, mMetal, -0.09, 1.1, 0.8);
  refs.coldDoor = coldPivot; refs.coldCol = W.col(4.9, 5.1, -4.5, -3.5);
  const coldSign = textPlane(0.6, 0.18, ['KÜHLRAUM'], { bg: '#2a3a4a', fg: '#cfe8ff', fs: 12 });
  coldSign.position.set(4.88, 2.4, -4); coldSign.rotation.y = -Math.PI / 2; R.add(coldSign);
  // Kühlraum-Inhalt
  W.box(R, 0.5, 2, 2.5, mMetal, 7.6, 0, -3.5, true);
  for (let i = 0; i < 4; i++) W.box(R, 0.4, 0.3, 0.4, mat(i % 2 ? '#b9b4a0' : '#8a6a5a'), 7.6, 0.5 + i * 0.4, -4.4 + i * 0.5);
  const diary = new THREE.Mesh(new THREE.BoxGeometry(0.2, 0.04, 0.28), mat('#5a3a22')); diary.position.set(7.4, 2.02, -3.0); R.add(diary);
  refs.diary = diary;
  const potatoes = new THREE.Group(); potatoes.position.set(6, 0, -5.5); R.add(potatoes);
  W.box(potatoes, 0.5, 0.4, 0.4, mat('#8a6a3a'), 0, 0, 0);
  for (let i = 0; i < 4; i++) { const p = new THREE.Mesh(new THREE.SphereGeometry(0.06, 5, 4), mat('#c9a46a')); p.position.set(-0.12 + i * 0.08, 0.43, 0); potatoes.add(p); }
  refs.potatoes = potatoes;
  // Kräuter (im Anbau, später)
  const herbs = new THREE.Group(); herbs.position.set(10.2, 0.77, 3.4); R.add(herbs);
  for (let i = 0; i < 5; i++) { const h = new THREE.Mesh(new THREE.BoxGeometry(0.03, 0.15, 0.03), mat('#3a8a3a')); h.position.set(-0.06 + i * 0.03, 0.07, 0); h.rotation.z = (i - 2) * 0.2; herbs.add(h); }
  herbs.visible = false; refs.herbs = herbs;
  // Rezeptkarte (im Bad)
  const recipe = new THREE.Mesh(new THREE.PlaneGeometry(0.2, 0.14), mat('#efe8c8')); recipe.rotation.x = -Math.PI / 2; recipe.position.set(-7.6, 0.92, 6.0); R.add(recipe);
  recipe.visible = false; refs.recipe = recipe;

  // ---- Verschönerung (im Laden kaufbar) ----
  refs.pics = new THREE.Group(); R.add(refs.pics); refs.pics.visible = false;
  const paint = (w, h, cols) => { const c = document.createElement('canvas'); c.width = 32; c.height = 24; const g = c.getContext('2d');
    cols.forEach((col, i) => { g.fillStyle = col; g.fillRect(0, i * 24 / cols.length, 32, 24 / cols.length + 1); });
    g.fillStyle = '#ffd24a'; g.beginPath(); g.arc(22, 6, 3, 0, 7); g.fill();
    const t = new THREE.CanvasTexture(c); t.magFilter = THREE.NearestFilter; t.colorSpace = THREE.SRGBColorSpace;
    const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshLambertMaterial({ map: t })); return m; };
  for (const [x, y, z, ry, cols] of [[-1.42, 1.9, 7.88, Math.PI, ['#8ac8e8', '#3a8ab8', '#e8d8a0']], [1.75, 1.95, 7.88, Math.PI, ['#f0a86a', '#c85a3a', '#3a2a2a']], [2.9, 1.8, 0.12, 0, ['#9ad8a8', '#4a8a4a', '#2a5a2a']]]) {
    const p = paint(0.6, 0.45, cols); p.position.set(x, y, z); p.rotation.y = ry; refs.pics.add(p);
    const fr = W.box(refs.pics, 0.7, 0.55, 0.03, mat('#5a3a1a'), x, y - 0.275, z + (ry ? 0.02 : -0.02)); fr.renderOrder = -1;
  }
  // Lichterkette unter der Decke
  refs.fairy = new THREE.Group(); R.add(refs.fairy); refs.fairy.visible = false;
  const fcol = ['#ffd27a', '#ff8a6a', '#aaffaa', '#8ad0ff'];
  for (let i = 0; i <= 40; i++) {
    const t = i / 40, x = -4.8 + t * 9.6, y = 2.78 - Math.abs(Math.sin(t * Math.PI * 5)) * 0.18;
    for (const z of [0.3, 7.7]) { const b = new THREE.Mesh(new THREE.SphereGeometry(0.03, 4, 3), new THREE.MeshBasicMaterial({ color: fcol[i % 4] })); b.position.set(x, y, z); refs.fairy.add(b); }
  }

  // ---- Neue Deko (im Laden kaufbar) ----
  // Kronleuchter
  refs.chand = new THREE.Group(); R.add(refs.chand); refs.chand.visible = false;
  for (const [x, z] of [[-1.7, 4.7], [1.7, 4.7], [8.6, 4.6]]) {
    const g = new THREE.Group(); g.position.set(x, 2.25, z); refs.chand.add(g); if (x > 5) g.userData.anbau = true;
    W.box(g, 0.02, 0.6, 0.02, mat('#c9a44a'), 0, 0.15, 0);
    const ring = new THREE.Mesh(new THREE.TorusGeometry(0.32, 0.025, 4, 12), mat('#c9a44a')); ring.rotation.x = Math.PI / 2; ring.position.y = 0.12; g.add(ring);
    for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3; const bl = new THREE.Mesh(new THREE.SphereGeometry(0.05, 5, 4), new THREE.MeshBasicMaterial({ color: '#fff0c0' })); bl.position.set(Math.cos(a) * 0.32, 0.18, Math.sin(a) * 0.32); g.add(bl); }
    for (let i = 0; i < 8; i++) { const cr = new THREE.Mesh(new THREE.OctahedronGeometry(0.035), new THREE.MeshLambertMaterial({ color: '#e8f4ff', emissive: '#3a4a5a' })); cr.position.set(Math.cos(i * 0.785) * 0.2, -0.02, Math.sin(i * 0.785) * 0.2); g.add(cr); }
  }
  // Aquarium an der linken Wand
  refs.aqua = new THREE.Group(); R.add(refs.aqua); refs.aqua.visible = false;
  { const ax = -4.78, az = 6.6;
    W.box(refs.aqua, 0.36, 0.85, 1.2, mat('#3a2a1e'), ax + 0.02, 0, az);
    const water = new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.55, 1.1), new THREE.MeshLambertMaterial({ color: '#3a9ad8', emissive: '#0a3a5a', transparent: true, opacity: 0.7 })); water.position.set(ax, 1.15, az); refs.aqua.add(water);
    W.box(refs.aqua, 0.34, 0.06, 1.16, mat('#2a2a2a'), ax, 1.42, az);
    for (let i = 0; i < 5; i++) W.box(refs.aqua, 0.04, 0.12 + (i % 3) * 0.06, 0.04, mat('#3a8a3a'), ax, 0.88, az - 0.45 + i * 0.22);
    refs.fish = [];
    for (let i = 0; i < 4; i++) { const fi = new THREE.Mesh(new THREE.BoxGeometry(0.03, 0.05, 0.1), new THREE.MeshBasicMaterial({ color: ['#ff8a2a', '#ffd24a', '#ff5a8a', '#7affea'][i] })); fi.position.set(ax + 0.05, 1.0 + i * 0.1, az); refs.aqua.add(fi); refs.fish.push(fi); }
    refs.aquaCol = W.col(-5, -4.58, az - 0.62, az + 0.62); refs.aquaCol.on = false; refs.aquaCol.thin = true; }
  // Vorhänge an den Fenstern
  refs.curtains = new THREE.Group(); R.add(refs.curtains); refs.curtains.visible = false;
  for (const [x0, x1, anb] of [[-4.2, -2.2], [2.2, 4.2], [6.5, 10.5, true]]) {
    for (const [cx, w] of [[x0 + 0.2, 0.45], [x1 - 0.2, 0.45]]) { const c = W.box(refs.curtains, w, 1.6, 0.05, mat('#8a1a2a'), cx, 0.75, 7.82); if (anb) c.userData.anbau = true; }
    const top = W.box(refs.curtains, x1 - x0 + 0.3, 0.18, 0.08, mat('#6a1220'), (x0 + x1) / 2, 2.27, 7.82); if (anb) top.userData.anbau = true;
  }
  // Teppiche
  refs.rugs = new THREE.Group(); R.add(refs.rugs); refs.rugs.visible = false;
  { const rc = document.createElement('canvas'); rc.width = 32; rc.height = 16; const g = rc.getContext('2d');
    g.fillStyle = '#7a1a1a'; g.fillRect(0, 0, 32, 16); g.fillStyle = '#c9a44a'; g.fillRect(1, 1, 30, 1); g.fillRect(1, 14, 30, 1); g.fillRect(1, 1, 1, 14); g.fillRect(30, 1, 1, 14);
    g.fillStyle = '#3a2a5a'; for (let i = 0; i < 5; i++) { g.fillRect(4 + i * 5.5, 6, 3, 4); }
    const t = new THREE.CanvasTexture(rc); t.magFilter = THREE.NearestFilter; t.colorSpace = THREE.SRGBColorSpace;
    for (const [x, z, w, d] of [[-1.7, 4.7, 6.2, 3.6], [8.6, 4.6, 5.2, 3.4]]) { const r = new THREE.Mesh(new THREE.PlaneGeometry(w, d), new THREE.MeshLambertMaterial({ map: t })); r.rotation.x = -Math.PI / 2; r.position.set(x, 0.007, z); if (x > 5) r.userData.anbau = true; refs.rugs.add(r); } }
  // Polster auf den Stühlen
  refs.cushions = new THREE.Group(); R.add(refs.cushions); refs.cushions.visible = false;
  tableSlots.forEach(([x, z], i) => { for (const s of [-1, 1]) { const c = W.box(refs.cushions, 0.38, 0.05, 0.38, mat('#c8a04a'), x, 0.49, z + s * 0.75); c.userData.slot = i; const b = W.box(refs.cushions, 0.36, 0.3, 0.03, mat('#c8a04a'), x, 0.62, z + s * 0.92); b.userData.slot = i; } });

  // ---- Bad ----
  W.box(R, 0.5, 0.85, 0.6, mWhite, -7.7, 0, 6.0, true);
  W.box(R, 0.35, 0.06, 0.4, mat('#9ab0b0'), -7.7, 0.85, 6.0);
  const mirror = new Mirror(0.9, 1.0);
  mirror.mesh.position.set(-7.88, 1.7, 6.0); mirror.mesh.rotation.y = Math.PI / 2; R.add(mirror.mesh);
  W.box(R, 0.03, 1.08, 0.98, mDark, -7.9, 1.16, 6.0);
  refs.mirror = mirror;
  const toilet = new THREE.Group(); toilet.position.set(-6.0, 0, 4.4); R.add(toilet);
  W.box(toilet, 0.4, 0.42, 0.55, mWhite, 0, 0, 0.1); W.box(toilet, 0.45, 0.5, 0.18, mWhite, 0, 0.3, -0.2);
  W.col(-6.25, -5.75, 4.15, 4.75);
  refs.toilet = toilet;

  // ---- Deko ----
  refs.decor = new THREE.Group(); R.add(refs.decor); refs.decorCols = [];
  for (const [x, z] of [[-4.65, 7.55], [4.6, 7.55]]) {
    const dc = W.col(x - 0.3, x + 0.3, z - 0.3, z + 0.3); dc.on = false; dc.thin = true; refs.decorCols.push(dc);
    W.box(refs.decor, 0.4, 0.4, 0.4, mat('#7a4a2a'), x, 0, z);
    const leaf = new THREE.Mesh(new THREE.IcosahedronGeometry(0.35, 0), mat('#3a7a3a', null, null, { flatShading: true })); leaf.position.set(x, 0.75, z); refs.decor.add(leaf);
  }
  const pic = textPlane(1.0, 0.7, ['SEIT', '2001'], { bg: '#3a2a1a', fg: '#e8d0a0', border: '#c9a44a' }); pic.position.set(-4.88, 1.8, 2.6); pic.rotation.y = Math.PI / 2; refs.decor.add(pic);
  refs.decor.visible = false;
  // Musikbox
  const juke = new THREE.Group(); juke.position.set(4.6, 0, 5.6); R.add(juke);
  W.box(juke, 0.7, 1.4, 0.6, mat('#7a1a2a'), 0, 0, 0);
  W.box(juke, 0.5, 0.4, 0.02, new THREE.MeshLambertMaterial({ color: '#ffd27a', emissive: '#7a5a1a' }), 0, 0.85, -0.31);
  juke.rotation.y = Math.PI / 2; juke.visible = false; refs.juke = juke;
  refs.jukeCol = W.col(4.3, 4.9, 5.25, 5.95); refs.jukeCol.on = false;
  // Radio in der Küche
  const radio = new THREE.Group(); radio.position.set(-3.0, 0.95, -2.6); R.add(radio);
  W.box(radio, 0.36, 0.2, 0.14, mat('#4a3a2a'), 0, 0, 0);
  W.box(radio, 0.12, 0.12, 0.01, mat('#1a1a1a'), -0.08, 0.04, 0.075);
  refs.radio = radio;
  // Zeitung (taucht an Tag 6 auf)
  const paper = new THREE.Mesh(new THREE.PlaneGeometry(0.35, 0.25), mat('#d8d4c4')); paper.rotation.x = -Math.PI / 2; paper.visible = false; R.add(paper);
  refs.newspaper = paper;

  buildTown(W, R, refs, mDark);

  // ---- Lichter ----
  const tube = (x, z, w = 1.2) => { const m = new THREE.Mesh(new THREE.BoxGeometry(w, 0.05, 0.14), new THREE.MeshBasicMaterial({ color: '#f4ffe8' })); m.position.set(x, H - 0.03, z); R.add(m); return m; };
  const L = (name, x, y, z, color, intensity, dist, tubes) => {
    const l = new THREE.PointLight(color, intensity, dist, 1.4); l.position.set(x, y, z); R.add(l);
    const o = { name, light: l, base: intensity, tubes: tubes || [], on: true, flick: 0, group: name.split(':')[0] };
    refs.lights.push(o); return o;
  };
  L('main:a', -2.2, 2.7, 3.2, '#e8ffd8', 5, 9, [tube(-2.2, 2.6), tube(-2.2, 5.4)]);
  L('main:b', 2.2, 2.7, 4.6, '#e8ffd8', 5, 9, [tube(2.2, 2.6), tube(2.2, 5.4)]);
  L('kitchen:a', 0, 2.7, -3, '#f0ffe8', 6, 10, [tube(-2, -3), tube(2, -3)]);
  L('bath:a', -6.5, 2.6, 6, '#d8ffd8', 2.5, 6, [tube(-6.5, 6, 0.8)]);
  L('anbau:a', 8.5, 2.7, 4, '#e8ffd8', 5, 9, [tube(7, 4), tube(10, 4)]);
  L('cold:a', 6.5, 2.6, -3.5, '#a8d8ff', 2, 6, [tube(6.5, -3.5, 0.8)]);
  L('street:a', 4.7, 3.55, 11.3, '#ffcf8a', 6, 14, []);
  // Schatten vermeiden wir (Leistung), dafür Umgebungslicht:
  refs.amb = new THREE.AmbientLight('#4a5a4a', 0.5); R.add(refs.amb);
  refs.hemi = new THREE.HemisphereLight('#8aa088', '#1a1f1a', 0.35); R.add(refs.hemi);
  return refs;
}

// =====================================================================
//  STADT draußen + gestaltbare Fassade
// =====================================================================
export const LOGOS = ['sonne', 'besteck', 'muetze', 'herz', 'stern', 'pizza', 'tasse', 'mond'];
export const LOGO_NAMES = { sonne: 'Sonne', besteck: 'Besteck', muetze: 'Kochmütze', herz: 'Herz', stern: 'Stern', pizza: 'Pizza', tasse: 'Tasse', mond: 'Mond' };
export const SIGN_SCHEMES = [
  { name: 'Gold', bg: '#1a1a0a', fg: '#ffd27a' }, { name: 'Blau', bg: '#0a1a2a', fg: '#7ad8ff' }, { name: 'Rot', bg: '#2a0a0a', fg: '#ff6a5a' },
  { name: 'Grün', bg: '#0a200a', fg: '#8aff7a' }, { name: 'Hell', bg: '#efe6d0', fg: '#3a2a1a' }, { name: 'Pink', bg: '#1a0a2a', fg: '#ff8aff' },
];
export const FACADE_COLS = [
  { name: 'Grau', col: '#b8bcae' }, { name: 'Creme', col: '#f0e2c0' }, { name: 'Hellblau', col: '#b8d4e8' }, { name: 'Mint', col: '#bfe8c8' },
  { name: 'Rosa', col: '#f0c4c4' }, { name: 'Ocker', col: '#e0b060' }, { name: 'Ziegel', col: '#ffffff', brick: true }, { name: 'Dunkel', col: '#4a4e4a' },
];
export const AWNING_COLS = [
  { name: 'Rot', col: '#a82a22' }, { name: 'Grün', col: '#2a7a3a' }, { name: 'Blau', col: '#2a4a9a' }, { name: 'Gelb', col: '#d8a82a' }, { name: 'Schwarz', col: '#222222' },
];

export function drawLogo(g, id, x, y, s, col) {
  g.save(); g.translate(x, y); g.fillStyle = col; g.strokeStyle = col; g.lineWidth = Math.max(2, s * 0.08);
  const c = s / 2;
  if (id === 'sonne') {
    g.beginPath(); g.arc(c, c, s * 0.22, 0, 7); g.fill();
    for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4; g.beginPath(); g.moveTo(c + Math.cos(a) * s * 0.3, c + Math.sin(a) * s * 0.3); g.lineTo(c + Math.cos(a) * s * 0.45, c + Math.sin(a) * s * 0.45); g.stroke(); }
  } else if (id === 'besteck') {
    g.fillRect(c - s * 0.25, s * 0.12, s * 0.06, s * 0.76); for (let i = 0; i < 3; i++) g.fillRect(c - s * 0.33 + i * s * 0.08, s * 0.12, s * 0.04, s * 0.25);
    g.fillRect(c - s * 0.33, s * 0.33, s * 0.22, s * 0.05);
    g.beginPath(); g.moveTo(c + s * 0.15, s * 0.88); g.lineTo(c + s * 0.15, s * 0.12); g.quadraticCurveTo(c + s * 0.38, s * 0.3, c + s * 0.22, s * 0.55); g.lineTo(c + s * 0.22, s * 0.88); g.fill();
  } else if (id === 'muetze') {
    g.beginPath(); g.arc(c - s * 0.18, s * 0.4, s * 0.17, 0, 7); g.arc(c, s * 0.3, s * 0.2, 0, 7); g.arc(c + s * 0.18, s * 0.4, s * 0.17, 0, 7); g.fill();
    g.fillRect(c - s * 0.26, s * 0.45, s * 0.52, s * 0.3); g.fillRect(c - s * 0.3, s * 0.75, s * 0.6, s * 0.1);
  } else if (id === 'herz') {
    g.beginPath(); g.moveTo(c, s * 0.85); g.bezierCurveTo(-s * 0.1, s * 0.45, c - s * 0.2, s * 0.05, c, s * 0.3); g.bezierCurveTo(c + s * 0.2, s * 0.05, s * 1.1, s * 0.45, c, s * 0.85); g.fill();
  } else if (id === 'stern') {
    g.beginPath(); for (let i = 0; i < 10; i++) { const a = -Math.PI / 2 + i * Math.PI / 5, r = i % 2 ? s * 0.19 : s * 0.44; g.lineTo(c + Math.cos(a) * r, c + Math.sin(a) * r); } g.fill();
  } else if (id === 'pizza') {
    g.beginPath(); g.moveTo(c, s * 0.88); g.lineTo(s * 0.12, s * 0.18); g.quadraticCurveTo(c, s * 0.02, s * 0.88, s * 0.18); g.closePath(); g.fill();
    g.fillStyle = 'rgba(0,0,0,.45)'; for (const [px, py] of [[0.4, 0.3], [0.6, 0.35], [0.5, 0.55]]) { g.beginPath(); g.arc(px * s, py * s, s * 0.06, 0, 7); g.fill(); }
  } else if (id === 'tasse') {
    g.fillRect(s * 0.2, s * 0.4, s * 0.45, s * 0.42); g.beginPath(); g.arc(s * 0.68, s * 0.58, s * 0.12, -1.5, 1.5); g.stroke();
    for (let i = 0; i < 3; i++) { g.beginPath(); g.moveTo(s * (0.3 + i * 0.12), s * 0.32); g.quadraticCurveTo(s * (0.36 + i * 0.12), s * 0.22, s * (0.3 + i * 0.12), s * 0.12); g.stroke(); }
  } else if (id === 'mond') {
    g.beginPath(); g.arc(c, c, s * 0.38, 0, 7); g.fill(); g.globalCompositeOperation = 'destination-out';
    g.beginPath(); g.arc(c + s * 0.17, c - s * 0.1, s * 0.32, 0, 7); g.fill(); g.globalCompositeOperation = 'source-over';
  }
  g.restore();
}

function buildTown(W, R, refs, mDark) {
  const glowCols = ['#ffd890', '#ffe8b0', '#f0c070'];
  const winM = (lit) => new THREE.MeshBasicMaterial({ color: lit ? glowCols[(Math.random() * 3) | 0] : '#1a2226' });
  const plane = (p, w, h, m, x, y, z, ry = 0) => { const o = new THREE.Mesh(new THREE.PlaneGeometry(w, h), m); o.position.set(x, y, z); o.rotation.y = ry; p.add(o); return o; };
  const town = new THREE.Group(); R.add(town); refs.town = town;

  // ---------- Fassade des Restaurants (gestaltbar) ----------
  const fac = { mats: [], plain: new THREE.MeshLambertMaterial({ color: '#b8bcae' }), brick: new THREE.MeshLambertMaterial({ color: '#ffffff', map: (() => { const t = TEX.brick.clone(); t.needsUpdate = true; t.repeat.set(1.5, 1.5); return t; })() }) };
  refs.facade = fac;
  const facG = new THREE.Group(); R.add(facG); fac.g = facG;
  const fz = 8.104;
  // [x0, x1, y0, y1] – um Tür (−0.7..0.7, bis 2.3) und Fenster (bis 2.2, ab 0.9) herum
  const parts = [[-8, -4.2, 0, 3], [-2.2, -0.7, 0, 3], [0.7, 2.2, 0, 3], [4.2, 6.5, 0, 3], [10.5, 12, 0, 3],
    [-4.2, -2.2, 0, 0.9], [2.2, 4.2, 0, 0.9], [6.5, 10.5, 0, 0.9], [-4.2, -2.2, 2.2, 3], [2.2, 4.2, 2.2, 3], [6.5, 10.5, 2.2, 3], [-0.7, 0.7, 2.3, 3],
    [-8, 12, 3, 6.2]];
  for (const [x0, x1, y0, y1] of parts) { const m = plane(facG, x1 - x0, y1 - y0, fac.plain, (x0 + x1) / 2, (y0 + y1) / 2, fz); fac.mats.push(m); }
  // Obergeschoss: Fenster, Gesims, Dach
  W.box(R, 20.4, 0.14, 0.3, mat('#d8d8cc'), 2, 2.98, 8.2);
  for (let i = 0; i < 7; i++) {
    const x = -6.5 + i * 2.9;
    W.box(R, 1.1, 0.08, 0.16, mat('#d8d8cc'), x, 3.75, 8.16);
    plane(R, 0.9, 1.3, winM(Math.random() < 0.35), x, 4.5, 8.11);
    W.box(R, 0.06, 1.3, 0.04, mDark, x, 3.85, 8.13); W.box(R, 0.9, 0.06, 0.04, mDark, x, 4.5, 8.13);
  }
  W.box(R, 20.6, 0.35, 0.5, mat('#3a3a34'), 2, 6.2, 8.0);
  W.box(R, 20.6, 0.3, 8.4, mat('#2a2e2a'), 2, 6.2, 3.9);

  // Großes Schild mit Logo (selbst gezeichnet, passt sich an den Namen an)
  { const c = document.createElement('canvas'); c.width = 480; c.height = 72;
    const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.minFilter = THREE.LinearFilter;
    const m = new THREE.MeshLambertMaterial({ map: t, emissive: new THREE.Color('#ffffff'), emissiveMap: t });
    const shop = new THREE.Mesh(new THREE.PlaneGeometry(3.4, 0.51), m); shop.position.set(0, 2.62, 8.14); R.add(shop); refs.shopSign = shop;
    W.box(R, 3.5, 0.6, 0.04, mDark, 0, 2.32, 8.11);
    shop.userData.draw = (name, sch, logo) => {
      const g = c.getContext('2d'); g.fillStyle = sch.bg; g.fillRect(0, 0, c.width, c.height);
      g.strokeStyle = sch.fg; g.lineWidth = 3; g.strokeRect(4, 4, c.width - 8, c.height - 8);
      drawLogo(g, logo, 10, 6, 60, sch.fg); drawLogo(g, logo, c.width - 70, 6, 60, sch.fg);
      let fs = 34; g.font = `bold ${fs}px monospace`; while (g.measureText(name).width > c.width - 170 && fs > 12) { fs -= 2; g.font = `bold ${fs}px monospace`; }
      g.fillStyle = sch.fg; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(name, c.width / 2, c.height / 2 + 2);
      t.needsUpdate = true;
    };
    shop.userData.draw('RESTAURANT SONNE', SIGN_SCHEMES[0], 'sonne');
    // Ausleger-Schild (Nasenschild) mit Logo, quer zur Wand
    const bc = document.createElement('canvas'); bc.width = 64; bc.height = 64;
    const bt = new THREE.CanvasTexture(bc); bt.colorSpace = THREE.SRGBColorSpace;
    const bm = new THREE.MeshLambertMaterial({ map: bt, side: THREE.DoubleSide, emissive: new THREE.Color('#888888'), emissiveMap: bt });
    const blade = new THREE.Mesh(new THREE.CircleGeometry(0.32, 20), bm); blade.position.set(-1.95, 2.55, 8.55); blade.rotation.y = Math.PI / 2; R.add(blade);
    W.box(R, 0.04, 0.04, 0.55, mDark, -1.95, 2.92, 8.38);
    refs.blade = { draw: (sch, logo) => { const g = bc.getContext('2d'); g.clearRect(0, 0, 64, 64); g.fillStyle = sch.bg; g.beginPath(); g.arc(32, 32, 31, 0, 7); g.fill(); g.strokeStyle = sch.fg; g.lineWidth = 3; g.stroke(); drawLogo(g, logo, 10, 10, 44, sch.fg); bt.needsUpdate = true; } };
    refs.blade.draw(SIGN_SCHEMES[0], 'sonne'); }

  // Markise neu einfärbbar
  refs.awningPaint = (col) => { const t = refs.awningTex; if (!t) return; const g = t.image.getContext('2d'); for (let i = 0; i < 16; i++) { g.fillStyle = i % 4 < 2 ? col : '#efe6d0'; g.fillRect(i, 0, 1, 4); } t.needsUpdate = true; };

  // Extras: Blumenkästen, Pflanzkübel, Lichterkette
  const boxes = new THREE.Group(); R.add(boxes); refs.extBoxes = boxes;
  for (const [x0, x1] of [[-4.2, -2.2], [2.2, 4.2], [6.5, 10.5]]) {
    const w = x1 - x0, cx = (x0 + x1) / 2;
    W.box(boxes, w - 0.1, 0.2, 0.22, mat('#6a4a2a'), cx, 0.72, 8.22);
    for (let i = 0; i < Math.round(w * 4); i++) { const fl = new THREE.Mesh(new THREE.BoxGeometry(0.1, 0.1, 0.1), mat(['#e83a5a', '#f0d040', '#f0f0f0', '#c040c0'][i % 4])); fl.position.set(x0 + 0.12 + i * (w - 0.24) / Math.max(1, Math.round(w * 4) - 1), 0.97, 8.22 + (i % 2 ? 0.04 : -0.04)); boxes.add(fl);
      const lf = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.08, 0.14), mat('#3a7a2a')); lf.position.set(fl.position.x, 0.9, 8.22); boxes.add(lf); }
  }
  const plants = new THREE.Group(); R.add(plants); refs.extPlants = plants;
  for (const px of [-1.2, 1.2]) {
    W.box(plants, 0.4, 0.45, 0.4, mat('#5a5a52'), px, 0, 8.4);
    const tr = new THREE.Mesh(new THREE.SphereGeometry(0.32, 7, 5), mat('#2f6a2a')); tr.position.set(px, 0.95, 8.4); plants.add(tr);
    W.box(plants, 0.05, 0.3, 0.05, mat('#5a3a1a'), px, 0.45, 8.4);
  }
  const lights = new THREE.Group(); R.add(lights); refs.extLights = lights;
  for (let i = 0; i < 46; i++) { const b = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.06, 0.06), new THREE.MeshBasicMaterial({ color: ['#ff5a5a', '#ffd84a', '#5aff7a', '#5ab4ff', '#ff8aff'][i % 5] })); b.position.set(-8 + i * 20 / 45, 3.2 - Math.abs(Math.sin(i * 0.7)) * 0.12, 8.2); lights.add(b); }
  boxes.visible = plants.visible = lights.visible = false;

  // Malerkram: hier wird die Fassade gestaltet
  { const k = new THREE.Group(); k.position.set(5.3, 0, 8.4); R.add(k); refs.paintKit = k;
    const lm = mat('#b89a5a');
    for (const sx of [-0.2, 0.2]) { const rail = W.box(k, 0.05, 2.2, 0.05, lm, sx, 0, -0.1); rail.rotation.x = -0.12; }
    for (let i = 0; i < 6; i++) W.box(k, 0.4, 0.04, 0.04, lm, 0, 0.3 + i * 0.32, -0.12 - i * 0.035);
    for (const [bx, c] of [[-0.25, '#c84a3a'], [0.15, '#3a7ac8']]) { const b = new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.11, 0.24, 8), mat('#d8d8d0')); b.position.set(bx, 0.12, 0.22); k.add(b); const top = new THREE.Mesh(new THREE.CylinderGeometry(0.1, 0.1, 0.01, 8), mat(c)); top.position.set(bx, 0.245, 0.22); k.add(top); }
    const plan = textPlane(0.5, 0.36, ['FASSADE', 'GESTALTEN'], { bg: '#efe8c8', fg: '#2a2a2a', fs: 11, px: 96 }); plan.position.set(0, 1.15, 0.0); k.add(plan);
    W.col(4.95, 5.65, 8.1, 8.7); }

  // ---------- Nachbarhäuser links und rechts vom Restaurant ----------
  const HOUSE_COLS = ['#c8b89a', '#a8b8c8', '#d8c8a8', '#b8a898', '#c8a8a0', '#a8c0a8', '#d0d0c0', '#b09a80'];
  let ci = 0;
  const house = (x0, x1, zf, dir, h, opts = {}) => { // zf = Vorderkante, dir = +1 (Front zeigt nach +z) oder −1
    const w = x1 - x0, cx = (x0 + x1) / 2, depth = 6, cz = zf - dir * depth / 2;
    const col = opts.brick ? mat('#ffffff', 'brick', [w / 2, h / 2]) : mat(HOUSE_COLS[ci++ % HOUSE_COLS.length]);
    W.box(town, w, h, depth, col, cx, 0, cz);
    const ry = dir > 0 ? 0 : Math.PI, fz2 = zf + dir * 0.012;
    // Dach
    if (opts.gable) { const a = 0.5, half = depth / 2 + 0.2, L = half / Math.cos(a), rise = half * Math.tan(a);
      for (const sd of [1, -1]) { const sl = new THREE.Mesh(new THREE.BoxGeometry(w + 0.2, 0.12, L), mat('#6a3a2a')); sl.rotation.x = sd * a; sl.position.set(cx, h + rise / 2, cz + sd * half / 2); town.add(sl); }
      const tri = new THREE.Shape([new THREE.Vector2(-depth / 2, 0), new THREE.Vector2(depth / 2, 0), new THREE.Vector2(0, rise * depth / 2 / half)]);
      for (const ex of [x0 + 0.01, x1 - 0.01]) { const gm = new THREE.Mesh(new THREE.ShapeGeometry(tri), col); gm.material.side = THREE.DoubleSide; gm.rotation.y = Math.PI / 2; gm.position.set(ex, h, cz); town.add(gm); } }
    else W.box(town, w + 0.2, 0.3, depth + 0.2, mat('#3a3a34'), cx, h, cz);
    // Fenster
    const floors = Math.floor((h - 0.5) / 2.6), n = Math.max(1, Math.floor(w / 1.6));
    for (let f = opts.shop ? 1 : 0; f < floors; f++) for (let i = 0; i < n; i++) {
      const x = x0 + (i + 0.5) * w / n, y = 1.5 + f * 2.6;
      plane(town, 0.8, 1.1, winM(Math.random() < 0.45), x, y, fz2, ry);
      W.box(town, 0.95, 0.07, 0.12, mat('#e0e0d0'), x, y - 0.62, zf + dir * 0.04);
    }
    // Haustür
    const dx = opts.shop ? x1 - 0.7 : cx;
    plane(town, 0.95, 2.0, mat('#4a3020'), dx, 1.0, fz2, ry);
    plane(town, 0.25, 0.25, new THREE.MeshBasicMaterial({ color: '#ffe0a0' }), dx, 2.35, fz2, ry);
    // Laden im Erdgeschoss
    if (opts.shop) {
      plane(town, w - 1.8, 1.6, winM(true), x0 + (w - 1.4) / 2, 1.2, fz2, ry);
      const sg = textPlane(Math.min(3.2, w - 1.4), 0.45, [opts.shop], { bg: opts.bg || '#1a2a1a', fg: opts.fg || '#f0f0d0', fs: 20, px: 64, glow: '#ffffff' });
      sg.position.set(x0 + (w - 1.4) / 2, 2.4, zf + dir * 0.03); sg.rotation.y = ry; town.add(sg);
      if (opts.awning) { const aw = new THREE.Mesh(new THREE.PlaneGeometry(w - 1.4, 0.9), mat(opts.awning)); aw.material.side = THREE.DoubleSide; aw.position.set(x0 + (w - 1.4) / 2, 2.05, zf + dir * 0.4); aw.rotation.x = dir > 0 ? -Math.PI / 2 + 0.5 : Math.PI / 2 - 0.5; town.add(aw); }
    }
  };
  // Restaurant-Seite (Fronten bei z = 8, schauen zur Straße)
  house(-30, -23.5, 8, 1, 7.5, { gable: true });
  house(-23.5, -16, 8, 1, 6.5, { shop: 'KIOSK', bg: '#2a1a0a', fg: '#ffd27a', awning: '#2a6a9a' });
  house(-16, -8.15, 8, 1, 6.2, { brick: true });
  house(12.15, 18.5, 8, 1, 6.4, { shop: 'FRISEUR', bg: '#1a1a2a', fg: '#ff9ad8', awning: '#4a2a5a' });
  house(18.5, 24.5, 8, 1, 8.2, { gable: true });
  house(24.5, 30.5, 8, 1, 7.0, { brick: true });
  // Gegenüber (Fronten bei z = 21.2, schauen zum Restaurant)
  const opp = [[-30, -24, 8.0, { gable: true }], [-24, -17.5, 7.0, { shop: 'APOTHEKE', bg: '#0a2a0a', fg: '#7aff7a' }], [-17.5, -11, 9.5, { brick: true }],
    [-11, -4.5, 6.6, { shop: 'BÄCKEREI', bg: '#3a2a10', fg: '#ffe0a0', awning: '#a85a2a' }], [-4.5, 1.5, 8.6, { gable: true }],
    [1.5, 7.5, 7.0, { shop: 'BLUMEN', bg: '#2a0a1a', fg: '#ffa0c0', awning: '#3a8a3a' }], [7.5, 13.5, 9.8, { brick: true }],
    [13.5, 20, 6.8, { shop: 'BUCHLADEN', bg: '#1a1a1a', fg: '#e0d8c0', awning: '#6a2a2a' }], [20, 26, 8.0, { gable: true }], [26, 32, 7.2, {}]];
  for (const [x0, x1, h, o] of opp) house(x0, x1, 21.2, -1, h, o);

  // ---------- Straße: Mittelstreifen, Zebrastreifen, Laternen, Bäume, Autos, Bank, Bushaltestelle ----------
  const white = mat('#d8d8cc');
  for (let x = -38; x < 38; x += 3) { const d = new THREE.Mesh(new THREE.PlaneGeometry(1.5, 0.12), white); d.rotation.x = -Math.PI / 2; d.position.set(x, -0.005, 15); town.add(d); }
  for (let i = 0; i < 7; i++) { const zz = new THREE.Mesh(new THREE.PlaneGeometry(0.45, 7.6), white); zz.rotation.x = -Math.PI / 2; zz.position.set(-6.5 + i * 0.9, -0.004, 15); town.add(zz); }
  const lamp = (x, z, face) => {
    W.box(town, 0.12, 3.8, 0.12, mDark, x, 0, z); W.box(town, 0.1, 0.06, 0.7, mDark, x, 3.75, z + face * 0.3);
    W.box(town, 0.3, 0.12, 0.3, new THREE.MeshBasicMaterial({ color: '#ffe8b0' }), x, 3.62, z + face * 0.6);
    W.col(x - 0.1, x + 0.1, z - 0.1, z + 0.1);
  };
  for (const x of [-26, -14, 4.7, 22]) lamp(x, 10.7, 1);
  for (const x of [-22, -10, 2, 14, 26]) lamp(x, 19.4, -1);
  const tree = (x, z) => {
    W.box(town, 0.18, 1.8, 0.18, mat('#5a3a1a'), x, 0, z);
    const cr = new THREE.Mesh(new THREE.SphereGeometry(0.9, 7, 5), mat(['#2f6a2a', '#3a7a30', '#2a5a2a'][Math.abs(Math.round(x)) % 3])); cr.position.set(x, 2.4, z); cr.scale.y = 1.2; town.add(cr);
    W.col(x - 0.15, x + 0.15, z - 0.15, z + 0.15);
  };
  for (const x of [-28, -19, -6, 6, 18, 28]) tree(x, 20.3);
  for (const x of [-20, 16, 26]) tree(x, 10.2);
  const CAR_COLS = ['#a82a22', '#2a4a8a', '#d8d8cc', '#2a6a3a', '#d8a82a', '#3a3a3a'];
  const car = (x, z, col, dir) => {
    const g = new THREE.Group(); g.position.set(x, 0, z); g.rotation.y = dir > 0 ? 0 : Math.PI; town.add(g);
    W.box(g, 3.6, 0.65, 1.6, mat(col), 0, 0.28, 0);
    W.box(g, 2.0, 0.55, 1.45, mat(col), -0.2, 0.93, 0);
    plane(g, 1.9, 0.45, mat('#1a2a2e'), -0.2, 1.2, 0.73); plane(g, 1.9, 0.45, mat('#1a2a2e'), -0.2, 1.2, -0.73, Math.PI);
    W.box(g, 0.05, 0.4, 1.3, mat('#1a2a2e'), 0.81, 0.98, 0);
    for (const wx of [-1.15, 1.15]) for (const wz of [-0.8, 0.8]) { const wh = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.3, 0.2, 10), mat('#1a1a1a')); wh.rotation.x = Math.PI / 2; wh.position.set(wx, 0.3, wz); g.add(wh); }
    W.box(g, 0.04, 0.12, 0.3, new THREE.MeshBasicMaterial({ color: '#fff0c0' }), 1.81, 0.55, 0.5); W.box(g, 0.04, 0.12, 0.3, new THREE.MeshBasicMaterial({ color: '#fff0c0' }), 1.81, 0.55, -0.5);
    W.box(g, 0.04, 0.12, 0.3, new THREE.MeshBasicMaterial({ color: '#ff3a2a' }), -1.81, 0.55, 0.5); W.box(g, 0.04, 0.12, 0.3, new THREE.MeshBasicMaterial({ color: '#ff3a2a' }), -1.81, 0.55, -0.5);
    W.col(x - 1.85, x + 1.85, z - 0.85, z + 0.85);
  };
  [[-24, 18.0, 1], [-16, 18.0, 1], [8, 18.0, 1], [19, 18.0, 1], [-22, 12.0, -1], [17, 12.0, -1], [25, 12.0, -1]].forEach(([x, z, d], i) => car(x, z, CAR_COLS[i % CAR_COLS.length], d));
  // Bank + Mülleimer + Bushaltestelle gegenüber
  W.box(town, 1.6, 0.08, 0.45, mat('#7a5434'), -14, 0.45, 20.4); for (const bx of [-14.7, -13.3]) W.box(town, 0.08, 0.45, 0.4, mDark, bx, 0, 20.4);
  W.box(town, 1.6, 0.45, 0.06, mat('#7a5434'), -14, 0.55, 20.65); W.col(-14.8, -13.2, 20.15, 20.9);
  W.box(town, 0.4, 0.8, 0.4, mat('#3a5a3a'), -12.6, 0, 20.4); W.col(-12.8, -12.4, 20.2, 20.6);
  W.box(town, 0.08, 2.6, 0.08, mDark, 10.5, 0, 19.6);
  const bus = textPlane(0.6, 0.6, ['H', 'BUS'], { bg: '#f0d040', fg: '#1a5a1a', fs: 18, px: 64 }); bus.position.set(10.5, 2.4, 19.55); bus.rotation.y = Math.PI; town.add(bus);
  const bus2 = bus.clone(); bus2.rotation.y = 0; bus2.position.z = 19.65; town.add(bus2);
  W.box(town, 3.0, 0.06, 1.2, mat('#3a4a4a'), 13, 2.4, 20.4);
  for (const bx of [11.6, 14.4]) W.box(town, 0.06, 2.4, 0.06, mDark, bx, 0, 20.4);
  W.box(town, 2.8, 1.8, 0.03, new THREE.MeshLambertMaterial({ color: '#b8d8e8', transparent: true, opacity: 0.35 }), 13, 0.5, 20.95);
  W.col(11.5, 14.5, 20.3, 20.95); W.col(10.4, 10.6, 19.5, 19.7);
}

// Fassade anwenden (Logo, Name, Farben, Extras)
export function applyFacade(refs, ext) {
  const sch = SIGN_SCHEMES[ext.scheme] || SIGN_SCHEMES[0];
  refs.shopSign.userData.draw(ext.name || 'RESTAURANT SONNE', sch, ext.logo || 'sonne');
  refs.blade.draw(sch, ext.logo || 'sonne');
  const fc = FACADE_COLS[ext.wall] || FACADE_COLS[0];
  const m = fc.brick ? refs.facade.brick : refs.facade.plain;
  if (!fc.brick) refs.facade.plain.color.set(fc.col);
  refs.facade.mats.forEach(o => { o.material = m; });
  refs.awningPaint((AWNING_COLS[ext.awning] || AWNING_COLS[0]).col);
  refs.extBoxes.visible = !!ext.boxes; refs.extPlants.visible = !!ext.plants; refs.extLights.visible = !!ext.lights;
}

// Öffnet den Durchgang zum Anbau
export function openAnbau(W, refs) {
  if (refs.anbauDone) return; refs.anbauDone = true;
  refs.anbauWall.forEach(m => { m.visible = false; if (m.userData.col) m.userData.col.on = false; });
  const mWall = mat('#ffffff', 'wall', [3, 1.2]);
  refs.anbauOpen.clear();
  W.wallZ(refs.anbauOpen, 5, 0, 8, 3, mWall, [[1.2, 4.8, 2.4], [6.4, 7.8, 2.4]]);
}

// =====================================================================
//  SCHULE (Prolog) – weit weg bei x = 100
// =====================================================================
export function buildSchool(W) {
  const S = new THREE.Group(); S.position.set(0, 0, 0); W.scene.add(S);
  const ox = 100, H = 3.2;
  const refs = { S, lights: [] };
  const floor = (x0, x1, z0, z1, m, y = 0, rot = -1) => {
    const f = new THREE.Mesh(new THREE.PlaneGeometry(x1 - x0, z1 - z0), m);
    f.rotation.x = rot * Math.PI / 2; f.position.set(ox + (x0 + x1) / 2, y, (z0 + z1) / 2); S.add(f);
  };
  floor(-1.5, 1.5, -2, 22, mat('#ffffff', 'schoolFloor', [3, 24]));
  floor(-9.5, -1.5, 4, 12, mat('#ffffff', 'schoolFloor', [8, 8]));
  floor(-9.5, 1.5, -2, 22, mat('#ffffff', 'ceil', [11, 24]), H, 1);
  const mW = mat('#d8d0b8', 'wall', [6, 1.2]), mDark = mat('#2a2f2a');
  // Flur: Wand Ost
  W.wallZ(S, ox + 1.5, -2, 22, H, mW);
  W.wallZ(S, ox - 1.5, -2, 22, H, mW, [[6, 7.2, 2.3]]);
  W.wallX(S, -2, ox - 1.5, ox + 1.5, H, mW);
  W.wallX(S, 22, ox - 1.5, ox + 1.5, H, mW, [[ox - 0.7, ox + 0.7, 2.4]]);
  // Klassenzimmer
  W.wallX(S, 4, ox - 9.5, ox - 1.5, H, mW);
  W.wallX(S, 12, ox - 9.5, ox - 1.5, H, mW);
  W.wallZ(S, ox - 9.5, 4, 12, H, mW);
  // Spinde
  for (let z = 0; z < 20; z += 0.8) if (z < 5 || z > 8) W.box(S, 0.4, 1.9, 0.78, mat('#ffffff', 'locker'), ox + 1.28, 0, z + 0.4, true);
  // Tafel, Pult, Tische
  const board = textPlane(3.6, 1.2, ['SCHÖNE FERIEN!', 'Letzter Schultag'], { bg: '#1f3a28', fg: '#e8eedd' });
  board.position.set(ox - 9.38, 1.7, 8); board.rotation.y = Math.PI / 2; S.add(board);
  W.box(S, 1.6, 0.8, 0.7, mat('#ffffff', 'wood'), ox - 8.2, 0, 8, true);
  for (let r = 0; r < 3; r++) for (let c = 0; c < 3; c++) {
    const x = ox - 6 + r * 1.6, z = 5.6 + c * 1.6;
    W.box(S, 0.9, 0.05, 0.55, mat('#ffffff', 'wood'), x, 0.72, z);
    W.box(S, 0.05, 0.72, 0.05, mDark, x, 0, z);
    W.box(S, 0.4, 0.05, 0.4, mat('#2a4a6a'), x + 0.55, 0.44, z);
    for (const lx of [-0.17, 0.17]) for (const lz of [-0.17, 0.17]) W.box(S, 0.04, 0.44, 0.04, mDark, x + 0.55 + lx, 0, z + lz);
    W.col(x - 0.45, x + 0.77, z - 0.3, z + 0.3);
  }
  // Zeugnis auf dem Pult
  const report = new THREE.Mesh(new THREE.PlaneGeometry(0.24, 0.32), mat('#f4f2e6')); report.rotation.x = -Math.PI / 2; report.position.set(ox - 8.0, 0.81, 8); S.add(report);
  refs.report = report;
  // Ausgangstür
  const exit = W.box(S, 1.4, 2.4, 0.08, mat('#5a6a7a'), ox, 0, 21.9, true);
  const es = textPlane(0.7, 0.22, ['AUSGANG'], { bg: '#0a3a1a', fg: '#7aff9a', fs: 13, glow: '#ffffff' }); es.position.set(ox, 2.65, 21.85); es.rotation.y = Math.PI; S.add(es);
  refs.exit = exit;
  // Fenster mit Tageslicht im Klassenzimmer
  const winM = new THREE.MeshBasicMaterial({ color: '#d8f0d0' });
  for (let i = 0; i < 3; i++) { const w = new THREE.Mesh(new THREE.PlaneGeometry(1.4, 1.2), winM); w.position.set(ox - 7.5 + i * 2.2, 1.7, 11.88); w.rotation.y = Math.PI; S.add(w); }
  const tube = (x, z) => { const m = new THREE.Mesh(new THREE.BoxGeometry(1.2, 0.05, 0.14), new THREE.MeshBasicMaterial({ color: '#f4ffe8' })); m.position.set(x, H - 0.03, z); S.add(m); };
  for (let z = 1; z < 22; z += 5) tube(ox, z);
  tube(ox - 5.5, 6.5); tube(ox - 5.5, 9.5);
  const l1 = new THREE.PointLight('#f0ffe0', 6, 14, 1.2); l1.position.set(ox, 2.8, 5); S.add(l1);
  const l2 = new THREE.PointLight('#f0ffe0', 6, 14, 1.2); l2.position.set(ox, 2.8, 16); S.add(l2);
  const l3 = new THREE.PointLight('#fff8e0', 7, 12, 1.2); l3.position.set(ox - 5.5, 2.8, 8); S.add(l3);
  S.visible = false;
  refs.ox = ox;
  return refs;
}
