// =====================================================================
//  LETZTE BESTELLUNG – 3D-Restaurant-Horror
//  Du hast die Schule geschafft und übernimmst das Restaurant deiner Eltern.
//  Am Anfang ein kleiner Simulator … bis der neue Koch Dion kommt.
// =====================================================================
import * as THREE from '../lava-rush-3d/three.min.js';
import { Snd } from './audio.js?v=54';
import { World, buildRestaurant, buildSchool, openAnbau, makePerson, animPerson, setFace, makeDish, textSprite, textPlane, faceTex, monsterize, twitch, applyFacade, drawLogo, LOGOS, LOGO_NAMES, SIGN_SCHEMES, FACADE_COLS, AWNING_COLS } from './world.js?v=54';

const $ = id => document.getElementById(id);
const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
const rand = (a, b) => a + Math.random() * (b - a);
const pick = a => a[(Math.random() * a.length) | 0];
const dist2 = (ax, az, bx, bz) => Math.hypot(ax - bx, az - bz);
const isMobile = matchMedia('(pointer: coarse)').matches || 'ontouchstart' in window;
if (isMobile) document.body.classList.add('mobile');
const params = new URLSearchParams(location.search);

// ---------- Aussehen ----------
const SKINS = ['#f1c9a5', '#d9a77e', '#b07a52', '#7a4a2e'];
const HAIRS = ['#1a120c', '#4a2a14', '#8a5a2a', '#d9b46a', '#7a1a1a'];
const STYLES = { m: ['short', 'buzz', 'curly'], f: ['long', 'ponytail', 'bun'] };
const STYLE_NAMES = { short: 'KURZ', buzz: 'RASPEL', curly: 'LOCKEN', long: 'LANG', ponytail: 'ZOPF', bun: 'DUTT' };
const SHIRTS = ['#3a5a7a', '#7a2a2a', '#2a5a3a', '#5a5a5a', '#d9d9cf', '#5a3a7a'];
const PRICES = { Suppe: 6, Burger: 9, Pommes: 5, Pizza: 12 };
const DRINKS = { Wasser: 2, Cola: 3, Saft: 3, Kaffee: 3 };
const DRINK_COL = { Wasser: '#bfe8f0', Cola: '#2a120a', Saft: '#f0a020', Kaffee: '#3a2010' };
const drinkList = () => ['Wasser', 'Cola', 'Saft', ...(S.upg.coffee ? ['Kaffee', 'Kaffee'] : [])];
const BEAUTY = ['cloth', 'flowers', 'paint', 'floor', 'pics', 'fairy', 'chand', 'aqua', 'curtains', 'rugs', 'cushions'];
const beautyMult = () => 1 + 0.08 * BEAUTY.filter(k => S.upg[k]).length;
const SHORT = { Suppe: 'SUPPE', Burger: 'BURGER', Pommes: 'POMMES', Pizza: 'PIZZA' };

// ---------- Spielstand ----------
const SAVE_KEY = 'letzteBestellung_v1';
function freshState(char) {
  return { day: 0, money: 20, char, anbau: false, dion: false, done: false, earned: 0, served: 0,
    upg: { tables: 2, fryer: false, oven: false, decor: false, juke: false, lamps: false, shoes: false, neon: false }, ext: freshExt() };
}
function freshExt() { return { name: 'RESTAURANT SONNE', logo: 'sonne', scheme: 0, wall: 0, awning: 0, boxes: false, plants: false, lights: false }; }
function EXT() { if (!S.ext) S.ext = freshExt(); return S.ext; }
const extBonus = () => { const e = EXT(); return (e.boxes ? 1 : 0) + (e.plants ? 1 : 0) + (e.lights ? 1 : 0); };
let S = freshState({ g: 'm', skin: 1, hair: 0, style: 0, shirt: 0 });
function save() { try { localStorage.setItem(SAVE_KEY, JSON.stringify(S)); } catch (e) {} }
function loadSave() { try { const s = JSON.parse(localStorage.getItem(SAVE_KEY)); if (s && s.char) { if (s.day > 10) s.day = 9; return s; } } catch (e) {} return null; }
const NAME = () => S.char.g === 'f' ? 'Lina' : 'Medin';
const ME = () => NAME().toUpperCase();
const CHEF = () => S.char.g === 'f' ? 'Chefin' : 'Chef';
const lookOf = (c) => ({ skin: SKINS[c.skin], hair: HAIRS[c.hair], hairStyle: STYLES[c.g][c.style] || STYLES[c.g][0], shirt: SHIRTS[c.shirt],
  pants: '#1a1a1a', apron: true, apronColor: '#161616', face: 'normal', faceOpts: c.g === 'f' ? { lash: true } : {}, scale: c.g === 'f' ? 0.95 : 1 });

// ---------- Renderer & Pixel-Look ----------
const canvas = $('game');
let renderer;
try { renderer = new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: 'high-performance' }); }
catch (e) { $('err').style.display = 'flex'; throw e; }
renderer.setPixelRatio(1);
renderer.outputColorSpace = THREE.SRGBColorSpace;
const scene = new THREE.Scene();
scene.background = new THREE.Color('#0a120c');
scene.fog = new THREE.Fog('#0a120c', 5, 20);
const camera = new THREE.PerspectiveCamera(70, 16 / 9, 0.05, 60);
camera.layers.enable(2);
scene.add(camera);
const rt = new THREE.WebGLRenderTarget(16, 16, { minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter });
const post = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), new THREE.ShaderMaterial({
  uniforms: { tDiffuse: { value: rt.texture }, res: { value: new THREE.Vector2(1, 1) }, time: { value: 0 }, fear: { value: 0 }, warm: { value: 0 }, sharp: { value: 1 }, dread: { value: 0 }, glitch: { value: 0 } },
  vertexShader: `varying vec2 vUv; void main(){ vUv = uv; gl_Position = vec4(position.xy, 0.0, 1.0); }`,
  fragmentShader: `
    uniform sampler2D tDiffuse; uniform vec2 res; uniform float time, fear, warm, sharp, dread, glitch; varying vec2 vUv;
    float hash(vec2 p){ return fract(sin(dot(p, vec2(12.9898,78.233))) * 43758.5453); }
    const float B[16] = float[16](0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
    void main(){
      vec2 uv = vUv;
      float vhs = dread * (1.0 - warm);
      // VHS: Bild rollt kurz bei Störungen
      uv.y = fract(uv.y + glitch * (hash(vec2(floor(time * 20.0), 3.0)) - 0.5) * 0.08);
      // Zeilen reißen aus
      float row = floor(uv.y * 90.0);
      float tear = step(1.0 - (glitch * 0.35 + vhs * 0.012), hash(vec2(row, floor(time * 14.0))));
      uv.x += tear * (hash(vec2(row, time)) - 0.5) * 0.12;
      // Tracking-Band läuft langsam nach unten
      float band = fract(time * 0.07);
      float inBand = smoothstep(0.04, 0.0, abs(uv.y - band)) * (vhs * 0.6 + glitch);
      uv.x += inBand * (hash(vec2(floor(uv.y * res.y), time)) - 0.5) * 0.03;
      // Atmende Verzerrung bei Angst
      uv.x += sin(uv.y*36.0 + time*5.0) * 0.004 * fear;
      vec2 cc = uv - 0.5; uv = 0.5 + cc * (1.0 - fear * 0.03 * sin(time * 1.7) - glitch * 0.02);
      float ca = 0.0012 * vhs + 0.006 * fear + 0.012 * glitch;
      vec3 c = vec3(texture2D(tDiffuse, uv + vec2(ca,0.)).r, texture2D(tDiffuse, uv).g, texture2D(tDiffuse, uv - vec2(ca,0.)).b);
      c = pow(max(c, 0.0), vec3(1.0/2.2));
      float l = dot(c, vec3(.299,.587,.114));
      vec3 g = mix(c, l*vec3(0.80,1.0,0.74), mix(0.42, 0.3, sharp) * (1.0 - warm));
      g = mix(g, vec3(l)*vec3(1.05,0.62,0.6), fear*0.35);
      g = mix(g, c*vec3(1.08,1.0,0.86), warm*0.5);
      // Schatten tiefer, Kontrast härter, je später die Nacht
      g = mix(g, g * g * 1.35, vhs * 0.45);
      vec2 d = vUv - 0.5; g *= 1.0 - dot(d,d) * (mix(1.25, 0.8, sharp) + fear + vhs * 1.1);
      g *= 1.0 - inBand * 0.25 + inBand * hash(vec2(vUv.x * res.x, time)) * 0.5;
      // Filmkorn (wandert jedes Bild) + Scanlines
      g += (hash(floor(vUv*res) + fract(time)*91.0) - 0.5) * (mix(0.045, 0.022, sharp) + fear*0.06 + vhs * 0.035 + glitch * 0.25);
      g *= 1.0 - mod(floor(vUv.y * res.y), 2.0) * 0.06 * (vhs + glitch);
      // Ganz leichtes Helligkeitsflimmern wie alte Kassette
      g *= 1.0 - vhs * 0.05 * hash(vec2(floor(time * 24.0), 7.0));
      vec2 px = floor(vUv*res);
      float b = B[int(mod(px.y,4.0))*4 + int(mod(px.x,4.0))]/16.0 - 0.5;
      float lv = mix(22.0, 64.0, sharp); g = floor(g*lv + b*(1.0 - sharp*0.6) + 0.5)/lv;
      gl_FragColor = vec4(g, 1.0);
    }`,
  depthTest: false, depthWrite: false,
}));
const postScene = new THREE.Scene(); postScene.add(post);
const postCam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
// Einstellungen (bleiben gespeichert)
const SETTINGS = (() => { let o = {}; try { o = JSON.parse(localStorage.getItem('lb_settings')) || {}; } catch (e) {}
  const old = localStorage.getItem('lb_gfx');
  return { vol: 0.8, music: true, sfx: true, sens: 1, gfx: old === 'retro' ? 'retro' : 'auto', ...o }; })();
function saveSettings() { try { localStorage.setItem('lb_settings', JSON.stringify(SETTINGS)); } catch (e) {} }
Snd.configure({ vol: SETTINGS.vol, music: SETTINGS.music, sfx: SETTINGS.sfx });
// Qualitätsstufen: HOCH = fast volle Auflösung, MITTEL = bisheriger scharfer Look, RETRO = grob gepixelt
// AUTO: startet in HOCH und geht nur eine Stufe runter, wenn das Gerät ruckelt
let autoLevel = 'hoch';
const effQ = (q) => q === 'auto' ? autoLevel : q;
const sharpU = (q) => { q = effQ(q); return q === 'retro' ? 0 : q === 'hoch' ? 1.3 : 1; };
const qualityH = (q) => { q = effQ(q); const dpr = Math.min(devicePixelRatio || 1, 2), h = innerHeight * dpr;
  if (q === 'retro') return isMobile ? 240 : 300;
  if (q === 'hoch') return Math.round(clamp(h, 360, isMobile ? 720 : 1080));
  return isMobile ? 480 : 600; };
let IH = qualityH(SETTINGS.gfx);
function setGfx(q) { SETTINGS.gfx = q; saveSettings(); IH = qualityH(q); post.material.uniforms.sharp.value = sharpU(q); resize(); }
const autoQ = { t: 0, n: 0, slow: 0 };
function autoQuality(dt) {
  const now = performance.now();
  if (SETTINGS.gfx !== 'auto' || mode !== 'play' || document.hidden || modal) { autoQ.t = now; autoQ.n = 0; return; }
  if (!autoQ.t) autoQ.t = now;
  autoQ.n++; const el = (now - autoQ.t) / 1000; if (el < 2.5) return;
  const fps = autoQ.n / el; autoQ.t = now; autoQ.n = 0;
  if (fps < 32) autoQ.slow++; else autoQ.slow = 0;
  if (autoQ.slow >= 2 && autoLevel === 'hoch') { autoLevel = 'sharp'; autoQ.slow = 0; post.material.uniforms.sharp.value = sharpU('auto'); resize(); }
}
function resize() {
  const w = innerWidth, h = innerHeight;
  IH = qualityH(SETTINGS.gfx); const ih = IH, iw = Math.round(ih * w / h);
  renderer.setSize(iw, ih, false);
  rt.setSize(iw, ih);
  post.material.uniforms.res.value.set(iw, ih);
  camera.aspect = w / h; camera.updateProjectionMatrix();
}
addEventListener('resize', resize); resize(); post.material.uniforms.sharp.value = sharpU(SETTINGS.gfx);

// ---------- Welt bauen ----------
const W = new World(scene);
const R = buildRestaurant(W);
const SCH = buildSchool(W);
const TABLES = R.tables, APP = R.appliances;
const LIGHTS = R.lights;
// Taschenlampe (Handylicht)
const flash = new THREE.SpotLight('#e8ffe0', 0, 14, 0.5, 0.5, 1.2);
flash.position.set(0, 0, 0); camera.add(flash); camera.add(flash.target); flash.target.position.set(0, 0, -1);
// Schild „Koch gesucht“
const helpSign = textPlane(0.5, 0.32, ['KOCH', 'GESUCHT'], { bg: '#efe8c8', fg: '#7a1a1a', fs: 13 });
helpSign.rotation.x = -Math.PI / 2; helpSign.position.set(-4.3, 1.068, 1.5); R.R.add(helpSign); helpSign.visible = false; helpSign.material.side = THREE.DoubleSide;

// ---------- Hände (nur in der eigenen Kamera sichtbar) ----------
const hands = new THREE.Group(); camera.add(hands);
const handHold = new THREE.Group(); handHold.position.set(0.12, -0.33, -0.5); hands.add(handHold);
let armL, armR;
function buildHands() {
  hands.children.filter(c => c !== handHold).forEach(c => hands.remove(c));
  const sleeve = new THREE.MeshLambertMaterial({ color: SHIRTS[S.char.shirt] }), skin = new THREE.MeshLambertMaterial({ color: SKINS[S.char.skin] });
  const arm = (s) => {
    const g = new THREE.Group();
    const a = new THREE.Mesh(new THREE.BoxGeometry(0.09, 0.09, 0.42), sleeve); a.position.z = 0.1; g.add(a);
    const h = new THREE.Mesh(new THREE.BoxGeometry(0.085, 0.07, 0.11), skin); h.position.z = -0.14; g.add(h);
    g.position.set(s * 0.24, -0.36, -0.42); hands.add(g); return g;
  };
  armL = arm(-1); armR = arm(1);
  hands.traverse(o => o.layers.set(2));
}
const setLayer = (o, n) => o.traverse(c => c.layers.set(n));

// Spiegelbild des Spielers (nur Ebene 1 = nur im Spiegel)
let avatar = null;
function buildAvatar() {
  if (avatar) scene.remove(avatar);
  avatar = makePerson(lookOf(S.char)); setLayer(avatar, 1); scene.add(avatar);
}
const mirrorGhost = makePerson({ skin: '#cfc8b8', hair: '#111', shirt: '#e9e9df', apron: true, hat: 'chef', face: 'dark' });
setLayer(mirrorGhost, 1); mirrorGhost.visible = false; scene.add(mirrorGhost);

// ---------- Eingabe ----------
const keys = {};
let locked = false, useDown = false, usePressed = false;
const look = { dx: 0, dy: 0 };
const joy = { id: null, x: 0, y: 0, ox: 0, oy: 0 };
addEventListener('keydown', e => {
  if (e.repeat) { keys[e.code] = true; return; }
  keys[e.code] = true;
  if (e.code === 'KeyE' || e.code === 'Enter' || e.code === 'Space') {
    if (modal === 'note') { closeNote(); return; }
    if (modal === 'phone') { $('phoneBtn').click(); return; }
    if (!modal) { useDown = true; usePressed = true; }
  }
  if (e.code === 'Escape' && mode === 'play' && !modal) openPause();
  else if (e.code === 'Escape' && modal === 'settings') $('setBack').click();
});
addEventListener('keyup', e => { keys[e.code] = false; if (e.code === 'KeyE' || e.code === 'Enter' || e.code === 'Space') useDown = false; });
canvas.addEventListener('mousedown', e => {
  if (mode !== 'play' || modal || isMobile) return;
  if (!locked) { canvas.requestPointerLock?.(); return; }
  if (e.button === 0) { useDown = true; usePressed = true; }
});
addEventListener('mouseup', () => { if (!isMobile) useDown = false; });
document.addEventListener('pointerlockchange', () => {
  locked = document.pointerLockElement === canvas;
  if (!locked && mode === 'play' && !modal && !suppressPause) openPause();
  suppressPause = false;
});
let suppressPause = false;
function unlock() { if (locked) { suppressPause = true; document.exitPointerLock?.(); } }
addEventListener('mousemove', e => { if (locked) { look.dx += e.movementX; look.dy += e.movementY; } });
// Touch
const touchEl = $('touch'), useBtn = $('useBtn'), joyEl = $('joy'), joyK = $('joyK');
const lookTouches = new Map();
touchEl.addEventListener('touchstart', e => {
  for (const t of e.changedTouches) {
    if (t.target === useBtn) continue;
    if (t.clientX < innerWidth * 0.42 && joy.id === null) {
      joy.id = t.identifier; joy.ox = t.clientX; joy.oy = t.clientY; joy.x = joy.y = 0;
      joyEl.style.left = t.clientX + 'px'; joyEl.style.top = t.clientY + 'px'; joyEl.style.bottom = 'auto';
    } else lookTouches.set(t.identifier, { x: t.clientX, y: t.clientY });
  }
  e.preventDefault();
}, { passive: false });
touchEl.addEventListener('touchmove', e => {
  for (const t of e.changedTouches) {
    if (t.identifier === joy.id) {
      let dx = t.clientX - joy.ox, dy = t.clientY - joy.oy; const l = Math.hypot(dx, dy), m = 50;
      if (l > m) { dx *= m / l; dy *= m / l; }
      joy.x = dx / m; joy.y = dy / m; joyK.style.transform = `translate(${dx}px,${dy}px)`;
    } else if (lookTouches.has(t.identifier)) {
      const p = lookTouches.get(t.identifier);
      look.dx += (t.clientX - p.x) * 1.6; look.dy += (t.clientY - p.y) * 1.6;
      p.x = t.clientX; p.y = t.clientY;
    }
  }
  e.preventDefault();
}, { passive: false });
const touchEnd = e => {
  for (const t of e.changedTouches) {
    if (t.identifier === joy.id) { joy.id = null; joy.x = joy.y = 0; joyK.style.transform = ''; joyEl.style.left = '110px'; joyEl.style.top = 'auto'; joyEl.style.bottom = '60px'; }
    lookTouches.delete(t.identifier);
  }
};
touchEl.addEventListener('touchend', touchEnd); touchEl.addEventListener('touchcancel', touchEnd);
useBtn.addEventListener('touchstart', e => { e.preventDefault(); e.stopPropagation(); if (!modal) { useDown = true; usePressed = true; } }, { passive: false });
useBtn.addEventListener('touchend', e => { e.preventDefault(); useDown = false; });

addEventListener('pointerdown', () => Snd.init());
addEventListener('keydown', () => Snd.init());

// ---------- Spieler ----------
const P = { x: 0, z: 6.8, yaw: 0, pitch: 0, r: 0.28, eye: 1.6, bob: 0, stepT: 0, speed: 0, hand: null, lockMove: false };
function placePlayer(x, z, yaw) { P.x = x; P.z = z; P.yaw = yaw; P.pitch = 0; }
// Personen (Gäste, Koch, Schüler) sind fest – man läuft nicht durch sie durch
function collidePeople() {
  const list = [];
  for (const c of custs) { if (c.g.visible) list.push(c.g); if (c.m && c.m.g.visible) list.push(c.m.g); }
  if (dion.root.visible && dion.mode !== 'stalk' && !dion.sitting) list.push(dion.root);
  for (const g of ghosts) if (g.visible && g.userData && g.userData.legs) list.push(g);
  for (const g of list) {
    const dx = P.x - g.position.x, dz = P.z - g.position.z, d = Math.hypot(dx, dz), m = P.r + 0.26;
    if (d < m && d > 0.0001) { P.x = g.position.x + dx / d * m; P.z = g.position.z + dz / d * m; }
  }
}
function collide(axis) {
  for (const c of W.colliders) {
    if (!c.on) continue;
    if (P.x > c.x0 - P.r && P.x < c.x1 + P.r && P.z > c.z0 - P.r && P.z < c.z1 + P.r) {
      if (axis === 'x') { const l = P.x - (c.x0 - P.r), r = (c.x1 + P.r) - P.x; P.x += l < r ? -l : r; }
      else { const l = P.z - (c.z0 - P.r), r = (c.z1 + P.r) - P.z; P.z += l < r ? -l : r; }
    }
  }
}
function updatePlayer(dt) {
  const sens = (isMobile ? 0.0042 : 0.0024) * SETTINGS.sens;
  P.turnV = THREE.MathUtils.lerp(P.turnV || 0, look.dx * sens / Math.max(dt, 0.001), 0.3); P.yaw -= look.dx * sens; P.pitch = clamp(P.pitch - look.dy * sens, -1.35, 1.35);
  look.dx = look.dy = 0;
  let f = 0, s = 0;
  if (!P.lockMove) {
    if (keys.KeyW || keys.ArrowUp) f += 1; if (keys.KeyS || keys.ArrowDown) f -= 1;
    if (keys.KeyD || keys.ArrowRight) s += 1; if (keys.KeyA || keys.ArrowLeft) s -= 1;
    f -= joy.y; s += joy.x;
  }
  const l = Math.hypot(f, s); if (l > 1) { f /= l; s /= l; }
  const sp = (S.upg.shoes ? 3.1 : 2.7) * (keys.ShiftLeft ? 1.25 : 1);
  const vx = (-Math.sin(P.yaw) * f + Math.cos(P.yaw) * s) * sp, vz = (-Math.cos(P.yaw) * f - Math.sin(P.yaw) * s) * sp;
  P.x += vx * dt; collide('x'); P.z += vz * dt; collide('z'); collidePeople(); collide('x'); collide('z');
  P.speed = Math.hypot(vx, vz);
  if (P.speed > 0.3) {
    P.bob += dt * P.speed * 3.2; P.stepT -= dt * P.speed;
    if (P.stepT <= 0) { P.stepT = 1.45; Snd.step(); }
  }
  camera.position.set(P.x, P.eye + Math.sin(P.bob) * 0.035, P.z);
  camera.rotation.set(P.pitch, P.yaw, 0, 'YXZ');
  if (shake.t > 0) { shake.t -= dt; const a = shake.a * Math.max(0, shake.t / shake.d); camera.rotation.x += (Math.random() - 0.5) * a * 0.09; camera.rotation.y += (Math.random() - 0.5) * a * 0.09; camera.position.y += (Math.random() - 0.5) * a * 0.06; }
  if (handPopT > 0) { handPopT = Math.max(0, handPopT - dt * 3.2); const k = 1 - handPopT; handHold.scale.setScalar(0.55 + 0.45 * k + Math.sin(k * Math.PI) * 0.18); } else handHold.scale.setScalar(1);
  handHold.rotation.z = THREE.MathUtils.lerp(handHold.rotation.z, -P.turnV * 0.04, Math.min(1, dt * 8)); handHold.position.y = -0.33 + Math.sin(P.bob) * 0.012;
  hands.position.set(Math.cos(P.bob * 0.5) * 0.012, Math.abs(Math.sin(P.bob * 0.5)) * 0.012, 0);
  // Arme: halten etwas oder hängen
  const holding = !!P.hand;
  armL.position.set(holding ? -0.12 : -0.24, holding ? -0.36 : -0.5, holding ? -0.42 : -0.3);
  armR.position.set(holding ? 0.12 : 0.24, holding ? -0.36 : -0.5, holding ? -0.42 : -0.3);
  if (avatar) {
    avatar.position.set(P.x, 0, P.z); avatar.rotation.y = P.yaw + Math.PI;
    animPerson(avatar, dt, P.speed);
    avatar.userData.headG.rotation.x = -P.pitch * 0.5;
  }
}

// ---------- Hand-Gegenstände ----------
// Zwei Teller gleichzeitig: P.hand (rechts) + P.hand2 (links, nur Teller)
function canTakePlate() { return !P.hand || (P.hand.type === 'plate' && !P.hand2); }
function holdPlate(item) { if (P.hand && P.hand.type === 'plate' && !P.hand2) { P.hand2 = item; setHand(P.hand); } else setHand(item); }
function plateFor(pred) { return P.hand && P.hand.type === 'plate' && pred(P.hand) ? P.hand : P.hand2 && pred(P.hand2) ? P.hand2 : null; }
function toFront(item) { if (item && item === P.hand2) { P.hand2 = P.hand; setHand(item); } }
function setHand(item) {
  if (!item && P.hand2) { item = P.hand2; P.hand2 = null; }
  handHold.clear();
  P.hand = item;
  if (P.hand2 && P.hand2.mesh) { const m2 = P.hand2.mesh; m2.position.set(-0.34, 0, 0.02); m2.rotation.set(0, 0, 0); handHold.add(m2); setLayer(m2, 2); }
  if (item) handPop();
  if (item && item.mesh) { item.mesh.position.set(0, 0, 0); item.mesh.rotation.set(0, 0, 0); handHold.add(item.mesh); setLayer(item.mesh, 2); }
  if (item && item.type === 'mop') {
    const m = new THREE.Group();
    const st = new THREE.Mesh(new THREE.BoxGeometry(0.035, 0.035, 1.1), new THREE.MeshLambertMaterial({ color: '#7a5434' })); st.position.set(0.1, 0.05, -0.2); st.rotation.x = 0.9; m.add(st);
    const hd = new THREE.Mesh(new THREE.BoxGeometry(0.26, 0.08, 0.1), new THREE.MeshLambertMaterial({ color: '#c9c4a0' })); hd.position.set(0.1, -0.38, -0.55); m.add(hd);
    handHold.add(m); setLayer(m, 2);
  }
  updateHandHUD();
}
function updateHandHUD() {
  const h = P.hand; let t = '';
  if (h) t = 'IN DER HAND: ' + (h.type === 'plate' ? (h.order.dish + (h.order.table ? ' (T' + h.order.table.name + ')' : h.order.t7 ? ' (T7?)' : '')) : h.type === 'dirty' ? (h.n > 1 ? `${h.n} schmutzige Teller` : 'Schmutziger Teller') : h.type === 'mop' ? 'Mopp' : h.type === 'drink' ? h.drink + ' (T' + h.order.table.name + ')' : h.name);
  if (P.hand2) t += ' + ' + P.hand2.order.dish + (P.hand2.order.table ? ' (T' + P.hand2.order.table.name + ')' : '');
  if (inv.size) t += (t ? ' · ' : '') + 'TASCHE: ' + [...inv].join(', ');
  $('hand').textContent = t;
}
const inv = new Set();

// ---------- UI ----------
let modal = null, mode = 'menu';
const hud = $('hud');
let objs = [];
function addObj(id, text) { objs = objs.filter(o => o.id !== id); objs.push({ id, text, done: false, isNew: true }); renderObjs(); }
function doneObj(id) { const o = objs.find(o => o.id === id); if (o && !o.done) { o.done = true; o.doneAt = performance.now(); Snd.click(); renderObjs(); setTimeout(renderObjs, 1900); } }
function objText(id, text) { const o = objs.find(o => o.id === id); if (o && o.text !== text) { o.text = text; renderObjs(); } }
function renderObjs() {
  // Erledigte Aufgaben verschwinden nach kurzer Zeit, damit die Sicht frei bleibt
  const now = performance.now();
  objs = objs.filter(o => !o.done || now - o.doneAt < 1800);
  const list = objs.slice(-3);
  $('objectives').innerHTML = list.map(o => `<div class="obj${o.done ? ' done' : ''}${o.isNew ? ' new' : ''}">${o.text}</div>`).join('');
  objs.forEach(o => o.isNew = false);
}
let subT = 0;
function say(name, text, dur) {
  dur = dur || 1.4 + text.length * 0.055;
  $('subName').textContent = name || ''; $('subText').textContent = text; $('sub').classList.remove('hidden');
  // Untertitel flackert kurz zu etwas anderem – hat man das wirklich gelesen?
  if (name === 'DION' && LV() >= 5 && !finale.calm && Math.random() < 0.15) setTimeout(() => { const st = $('subText'); if (st.textContent !== text) return; st.textContent = pick(['ICH BIN HINTER DIR', 'DU HAST ES GESEHEN', 'LASS MICH RAUS', 'ER HAT ABGESCHLOSSEN']); st.style.color = '#ff5050'; glitchFx(0.6); Snd.whisper(); setTimeout(() => { st.textContent = text; st.style.color = ''; }, 150); }, 600 + Math.random() * 900);
  subT = GT + dur;
  return sleep(dur);
}
let toastTO = 0;
function toast(t, color = '#ffe27a') { const el = $('toast'); el.textContent = t; el.style.color = color; el.style.opacity = 1; clearTimeout(toastTO); toastTO = setTimeout(() => el.style.opacity = 0, 1600); }
let moneyShown = null, moneyAnim = 0;
function updateMoney() {
  const el = $('money');
  if (moneyShown === null || Math.abs(S.money - moneyShown) > 400) { moneyShown = S.money; el.textContent = S.money + ' €'; return; }
  if (S.money !== moneyShown) { el.classList.remove('bump'); void el.offsetWidth; el.classList.add(S.money > moneyShown ? 'bump' : 'bumpDown'); }
  cancelAnimationFrame(moneyAnim);
  const from = moneyShown, to = S.money, t0 = performance.now();
  const f = () => { const k = Math.min(1, (performance.now() - t0) / 600); moneyShown = Math.round(from + (to - from) * (1 - Math.pow(1 - k, 3))); el.textContent = moneyShown + ' €'; if (k < 1) moneyAnim = requestAnimationFrame(f); };
  f();
}
// ---------- Juice: schwebende Texte, Kamerawackeln, Hand-Pop, Serie ----------
const _pv = new THREE.Vector3();
function popup(text, x, y, z, color = '#ffe27a', big = false) {
  _pv.set(x, y, z).project(camera); if (_pv.z > 1) return;
  const d = document.createElement('div'); d.className = 'pop' + (big ? ' big' : ''); d.textContent = text; d.style.color = color;
  d.style.left = ((_pv.x + 1) / 2 * innerWidth) + 'px'; d.style.top = ((1 - _pv.y) / 2 * innerHeight) + 'px';
  document.body.appendChild(d); setTimeout(() => d.remove(), 1300);
}
const shake = { t: 0, d: 1, a: 0 };
function shakeCam(dur, amp) { if (amp >= shake.a * (shake.t / shake.d)) { shake.t = shake.d = dur; shake.a = amp; } }
let handPopT = 0;
function handPop() { handPopT = 1; }
function addStreak(happy, x, z) {
  if (!happy) { if (day.streak >= 3) toast('Serie verloren!', '#ff8d80'); day.streak = 0; renderStreak(); return 0; }
  day.streak = (day.streak || 0) + 1; renderStreak();
  const bonus = day.streak >= 3 ? Math.min(5, day.streak - 1) : 0;
  if (bonus) { popup(`SERIE ×${day.streak}  +${bonus} €`, x, 2.1, z, '#9aff7a', true); Snd.ding(); }
  return bonus;
}
function renderStreak() { const el = $('streak'); const n = day.streak || 0; el.textContent = n >= 2 ? `SERIE ×${n}` : ''; el.classList.remove('pulse'); void el.offsetWidth; if (n >= 2) el.classList.add('pulse'); }
function fade(to, ms = 800) { const f = $('fade'); f.style.transition = `opacity ${ms}ms`; f.style.opacity = to; return new Promise(r => setTimeout(r, ms)); }
function redFlash() { const f = $('redflash'); f.style.opacity = 0.6; setTimeout(() => f.style.opacity = 0, 150); }
function openModal(m) { modal = m; unlock(); useDown = false; }
function closeModal() { modal = null; if (mode === 'play' && !isMobile) canvas.requestPointerLock?.(); }
let noteRes = null;
function showNote(html, cls = '') {
  const p = $('paper'); p.className = cls; p.innerHTML = html; $('note').classList.remove('hidden'); openModal('note');
  Snd.plate();
  return new Promise(r => noteRes = r);
}
function closeNote() { $('note').classList.add('hidden'); closeModal(); const r = noteRes; noteRes = null; r && r(); }
$('note').addEventListener('click', closeNote);
function showPhone(head, msgs) {
  return new Promise(res => {
    $('phoneHead').textContent = head; const box = $('phoneMsgs'); box.innerHTML = '';
    $('phone').classList.remove('hidden'); openModal('phone');
    let i = 0; const btn = $('phoneBtn');
    const next = () => {
      if (i < msgs.length) { const d = document.createElement('div'); d.className = 'msg'; d.textContent = msgs[i++]; box.appendChild(d); box.scrollTop = 1e5; Snd.pop(); btn.textContent = i < msgs.length ? 'Weiter ▸' : 'OK'; }
      else { $('phone').classList.add('hidden'); btn.onclick = null; closeModal(); res(); }
    };
    btn.onclick = next; next();
  });
}
function showChoice(opts) {
  return new Promise(res => {
    const el = $('choice'); el.innerHTML = ''; el.classList.remove('hidden'); openModal('choice');
    opts.forEach((o, i) => { const b = document.createElement('button'); b.className = 'btn'; b.textContent = o; b.onclick = () => { el.classList.add('hidden'); closeModal(); res(i); }; el.appendChild(b); });
  });
}
function dayCard(num, name) {
  const g = gen;
  return new Promise(res => {
    $('dayNum').textContent = num; $('dayName').textContent = name; $('dayCard').classList.remove('hidden'); openModal('card');
    $('fade').style.opacity = 0;
    Snd.sting && num.includes('NACHT') && Snd.sting();
    setTimeout(() => { if (g !== gen) return; $('dayCard').classList.add('hidden'); modal = null; res(); }, params.has('fast') ? 300 : 3200);
  });
}
$('soundBtn').onclick = () => { const on = Snd.toggle(); $('soundBtn').textContent = on ? '♪ TON AN' : '♪ TON AUS'; };
$('pauseBtn').onclick = () => { if (mode === 'play' && !modal) openPause(); };
function openPause() { $('pause').classList.remove('hidden'); openModal('pause'); }
$('pSetBtn').onclick = () => { $('pause').classList.add('hidden'); openSettings(true); };
$('resumeBtn').onclick = () => { $('pause').classList.add('hidden'); closeModal(); };
$('restartDayBtn').onclick = () => { if (!confirm('Ganz von vorne anfangen? Alles wird zurückgesetzt (Zeugnis, Schild, Geld, Ausbau).')) return; freshRestart(); };
// Kompletter Neustart: Spielstand löschen, Seite neu laden, damit die ganze Welt wieder wie neu ist
function freshRestart() { const ch = { ...S.char }; S = freshState(ch); save(); try { sessionStorage.setItem('lb_fresh', '1'); } catch (e) {} location.reload(); }
$('menuBtn').onclick = () => { $('pause').classList.add('hidden'); modal = null; gen++; openMenu(); };

// ---------- Skript-Werkzeuge (laufen in Spielzeit) ----------
let GT = 0, gen = 0, waiters = [];
function waitFor(fn) { const g = gen; return new Promise(res => waiters.push({ fn, res, g })); }
function sleep(s) { const t = GT + s; return waitFor(() => GT >= t); }
function runWaiters() {
  for (let i = waiters.length - 1; i >= 0; i--) {
    const w = waiters[i];
    if (w.g !== gen) { waiters.splice(i, 1); continue; }
    if (w.fn()) { waiters.splice(i, 1); w.res(); }
  }
}
let flags = {}, allow = {};
const fire = n => { flags[n] = true; };
async function task(id, text, cond) { addObj(id, text); await waitFor(cond); doneObj(id); }
async function taskEv(id, text, ev) { await task(id, text, () => flags[ev]); }

// ---------- Licht ----------
let power = true, lightMult = 1, ambBase = 0.5, darkAmb = 0.1, darkHemi = 0.06;
const groupOn = { main: true, kitchen: true, bath: true, anbau: false, cold: true, street: true };
let flickerRate = 0;
function setGroup(g, on) { groupOn[g] = on; }
function flicker(group, dur = 1.2) { LIGHTS.forEach(l => { if (!group || l.group === group) l.flick = dur; }); Snd.buzz(); }
// Bildstörung (VHS) – kurzer Ausschlag
let glitchV = 0;
function glitchFx(v = 0.8) { glitchV = Math.max(glitchV, v); }
const dreadLevel = () => finale.calm ? 0 : finale.active ? 1 : clamp(LV() / 8, 0, 1) * 0.85 + fear * 0.3;
function updateLights(dt) {
  if (flickerRate > 0 && Math.random() < flickerRate * dt) flicker(pick(['main', 'kitchen', 'bath', 'anbau']), rand(0.3, 1.2));
  let anyNear = 0;
  for (const l of LIGHTS) {
    let on = groupOn[l.group] && (power || l.group === 'street');
    if (l.flick > 0) { l.flick -= dt; if (Math.random() < 0.45) on = false; }
    const inten = on ? l.base * (l.group === 'street' ? 1 : lightMult) : 0;
    l.light.intensity = inten;
    l.tubes.forEach(t => t.material.color.set(on ? '#f4ffe8' : '#2a302a'));
    if (on && l.group !== 'street' && dist2(P.x, P.z, l.light.position.x, l.light.position.z) < 6) anyNear = 1;
  }
  const lit = power && (groupOn.main || groupOn.kitchen);
  R.amb.intensity = (lit ? ambBase : darkAmb);
  R.hemi.intensity = lit ? 0.35 : darkHemi;
  R.fairy.visible = !!S.upg.fairy && lit && groupOn.main;
  flash.intensity = flashOn ? 12 : 0;
  Snd.hum(anyNear && power ? 1 : 0);
}
let flashOn = false;

// ---------- Bestellungen, Kochen, Gäste ----------
let orders = [], custs = [], passPlates = [], spills = [], ghosts = [];
let nextOrderId = 1;
const menuDishes = () => ['Suppe', 'Burger', ...(S.upg.fryer ? ['Pommes'] : []), ...(S.upg.oven ? ['Pizza'] : [])];
function drawMenuBoard() { R.menuBoard.userData.draw(['SPEISEKARTE', ...menuDishes().map(d => (d + '         ').slice(0, 8) + PRICES[d] + ' €'), 'GETRÄNKE 2-3 €']); }
function renderOrders() {
  const st = { new: 'NEU', dion: 'BEI DION', cooking: 'KOCHT', ready: 'FERTIG', carried: 'UNTERWEGS', bar: 'AN DER BAR' };
  const html = orders.filter(o => !o.void && o.status !== 'served' && o.table).map(o => `T${o.table.name} ${o.dish.toUpperCase()} – ${st[o.status] || ''}`).join('<br>');
  const el = $('orders'); if (el.innerHTML !== html) el.innerHTML = html;
  renderTickets();
}
// Bons an der Schiene über der Durchreiche (Küchenseite)
const tickets = [];
let ticketKey = '';
function renderTickets() {
  if (!R.ticketRail) return;
  const list = orders.filter(o => !o.void && o.table && o.status !== 'served' && o.status !== 'bar' && !DRINKS[o.dish]).slice(0, 8);
  const key = list.map(o => o.id + o.status).join('|');
  if (key === ticketKey) return; ticketKey = key;
  while (tickets.length < list.length) {
    const t = textPlane(0.2, 0.16, [''], { bg: '#f4f0e0', fg: '#222', fs: 13, px: 360 });
    t.rotation.y = Math.PI; R.ticketRail.add(t); tickets.push(t);
  }
  tickets.forEach((t, i) => {
    const o = list[i]; t.visible = !!o; if (!o) return;
    const done = o.status === 'ready' || o.status === 'carried';
    t.userData.draw(['T' + o.table.name, o.dish.toUpperCase(), done ? 'OK' : ''], { bg: done ? '#cfe8c0' : '#f4f0e0' });
    t.position.set(2.05 - i * 0.24, 1.88 + (i % 2) * 0.01, -0.17); t.rotation.z = (i % 3 - 1) * 0.04;
  });
}
function updateClock(dt) {
  if (R.fish && R.aqua.visible) R.fish.forEach((f, i) => { const t = GT * (0.4 + i * 0.13) + i * 2; f.position.z = 6.6 + Math.sin(t) * 0.45; f.rotation.y = Math.cos(t) > 0 ? 0 : Math.PI; f.position.y = 1.0 + i * 0.1 + Math.sin(t * 2.3) * 0.03; });
  if (!R.clock) return;
  let m = 17 * 60 + GT * 0.5;
  if (LV() >= 7 && !finale.active) { const p = (GT % 40); if (p > 34) m -= (p - 34) * 120; }
  if (clockFreeze) m = 194 + Math.sin(GT * 9) * 0.3; // bleibt auf 3:14 stehen und zittert
  R.clockM.rotation.z = -(m % 60) / 60 * Math.PI * 2;
  R.clockH.rotation.z = -((m / 60) % 12) / 12 * Math.PI * 2;
}
function linkIA(obj, ia) { obj.traverse(o => { o.userData.ia = ia; }); }

// Geräte
for (const k in APP) {
  const a = APP[k];
  a.ia = W.addIA(a.g, () => appLabel(a), () => appUse(a));
}
function appLabel(a) {
  if (!a.on) return null;
  const st = a.state;
  if (st) {
    if (st.by === 'dion') return '!Dion kocht hier';
    if (st.t >= st.cook && !st.burnt) return !canTakePlate() ? '!Hände voll' : 'Teller nehmen: ' + st.order.dish + (P.hand ? ' (2. Teller)' : '');
    if (st.burnt) return P.hand ? '!Hände voll' : 'Verbrannt! Wegwerfen';
    return '!' + st.order.dish + ' kocht …';
  }
  if (P.hand) return '!Hände voll';
  if (finale.active) {
    if (a.key !== 'stove') return null;
    if (finale.cooked) return null;
    return inv.size >= 3 ? 'Dions Suppe kochen' : '!Dir fehlen noch Zutaten';
  }
  const o = orders.find(o => o.status === 'new' && !o.void && a.dishes.includes(o.dish));
  if (o) return `${o.dish} kochen (T${o.table.name})`;
  const other = orders.find(o => o.status === 'new' && !o.void);
  if (other) return `!${other.dish} wird woanders gekocht`;
  return '!' + a.label;
}
function appUse(a) {
  const st = a.state;
  if (st && st.by === 'player') {
    if (st.burnt) { st.order.status = 'new'; a.state = null; a.smoke.visible = false; a.prog.userData.set(''); Snd.error(); toast('Angebrannt – nochmal kochen!', '#ff8d80'); clearAppDish(a); return; }
    if (st.t >= st.cook) {
      if (!canTakePlate()) return;
      clearAppDish(a); a.state = null; a.prog.userData.set('');
      st.order.status = 'carried';
      holdPlate({ type: 'plate', order: st.order, mesh: makeDish(st.order.dish) }); Snd.plate();
      if (st.order.special) fire('soupTaken');
      return;
    }
    return;
  }
  if (P.hand) return;
  if (finale.active) {
    if (a.key === 'stove' && inv.size >= 3 && !finale.cooked) {
      finale.cooked = true;
      a.state = { order: { dish: 'Dions Suppe', special: true }, t: 0, cook: 18, by: 'player', noBurn: true }; Snd.click(); fire('cookStart');
    }
    return;
  }
  const o = orders.find(o => o.status === 'new' && !o.void && a.dishes.includes(o.dish));
  if (!o) return;
  o.status = 'cooking';
  a.state = { order: o, t: 0, cook: o.dish === 'Pizza' ? 9 : o.dish === 'Suppe' ? 6 : 7, by: 'player' };
  Snd.click();
}
function clearAppDish(a) { if (a.dishMesh) { scene.remove(a.dishMesh); a.dishMesh = null; } }
function updateApps(dt) {
  let siz = 0;
  for (const k in APP) {
    const a = APP[k], st = a.state; if (!st) { if (a.steam) a.steam.visible = false; continue; }
    st.t += dt;
    const d = dist2(P.x, P.z, a.x, -5.6); if (st.t < st.cook + 0.2) siz = Math.max(siz, clamp(1 - d / 6, 0, 1));
    if (st.t < st.cook) {
      const n = clamp(Math.round(st.t / st.cook * 5), 0, 5); a.prog.userData.set('#'.repeat(n) + '-'.repeat(5 - n));
    } else {
      if (!a.dishMesh) { a.dishMesh = makeDish(st.order.dish); a.dishMesh.position.copy(a.dishSpot); scene.add(a.dishMesh); linkIA(a.dishMesh, a.ia); if (st.by === 'player') Snd.ding(); }
      if (st.by === 'player' && !st.noBurn && st.t > st.cook + 14 && !st.burnt) { st.burnt = true; scene.remove(a.dishMesh); a.dishMesh = makeDish('burnt'); a.dishMesh.position.copy(a.dishSpot); scene.add(a.dishMesh); linkIA(a.dishMesh, a.ia); a.smoke.visible = true; toast('Es brennt an!', '#ff8d80'); }
      a.prog.userData.set(st.burnt ? 'BRENNT' : st.by === 'player' && st.t > st.cook + 8 ? 'SCHNELL' : 'FERTIG', st.burnt ? '#ff5a4a' : '#9aff7a');
    }
    if (!a.steam) { a.steam = new THREE.Group(); a.steam.position.set(a.key === 'stove' ? -0.25 : 0, 1.2, a.key === 'stove' ? -0.15 : 0); a.g.add(a.steam);
      for (let i = 0; i < 6; i++) a.steam.add(new THREE.Mesh(new THREE.BoxGeometry(0.07, 0.07, 0.07), new THREE.MeshBasicMaterial({ color: '#eef4ea', transparent: true, opacity: 0.35, depthWrite: false }))); }
    a.steam.visible = st.t < st.cook + 3 && !st.burnt;
    if (a.steam.visible) a.steam.children.forEach((s, i) => { const k = (GT * 0.6 + i / 6) % 1; s.position.set(Math.sin(GT * 1.3 + i * 2) * 0.08 * (1 + k), k * 0.9, Math.cos(GT + i) * 0.06); s.scale.setScalar(0.6 + k * 1.6); s.material.opacity = 0.35 * (1 - k); });
    if (a.smoke.visible) a.smoke.children.forEach((s, i) => { s.position.set(Math.sin(GT * 2 + i) * 0.15, ((GT * 0.5 + i * 0.2) % 1) * 0.8, Math.cos(GT * 1.7 + i) * 0.1); });
  }
  Snd.sizzle(siz);
}

// Durchreiche
const passIA = W.addIA(R.passZone, () => {
  if (canTakePlate() && passPlates.length) { const p = passPlates[0]; return (P.hand ? '2. Teller nehmen: ' : 'Teller nehmen: ') + p.order.dish + (p.order.table ? ' (T' + p.order.table.name + ')' : ' (T7)'); }
  if (dion.mode === 'work') {
    const n = orders.filter(o => o.status === 'new' && !o.void).length;
    if (n) return `Bestellungen an ${COOK()} geben (${n})`;
  }
  if (P.hand && P.hand.type === 'plate') return '!Durchreiche';
  return null;
}, () => {
  if (canTakePlate() && passPlates.length) {
    const p = passPlates.shift(); scene.remove(p.mesh);
    p.order.status = 'carried';
    holdPlate({ type: 'plate', order: p.order, mesh: makeDish(p.order.dish) }); Snd.plate(); actScare('pass');
    if (p.order.t7) fire('t7taken');
    passPlates.forEach((pp, i) => pp.mesh.position.copy(R.passSpots[i]));
    return;
  }
  if (dion.mode === 'work') {
    const list = orders.filter(o => o.status === 'new' && !o.void);
    if (list.length) { list.forEach(o => o.status = 'dion'); Snd.bell(); if (Math.random() < 0.5) say(COOK().toUpperCase(), pick(['Kommt sofort!', 'Alles klar, ' + CHEF() + '.', 'Bin dran.', 'Mach ich.'])); }
  }
});
function addPassPlate(order) {
  const mesh = makeDish(order.dish); mesh.position.copy(R.passSpots[passPlates.length]); scene.add(mesh); linkIA(mesh, passIA);
  passPlates.push({ order, mesh }); order.status = 'ready'; Snd.bell();
}

// Spüle, Mülleimer, Mopp, Kasse
W.addIA(R.sink, () => H.sink ? 'Wasserhahn zudrehen' : P.hand && P.hand.type === 'dirty' ? (P.hand.n > 1 ? `${P.hand.n} Teller spülen` : 'Teller spülen') : P.hand && P.hand.type === 'drink' ? 'Glas ausschütten' : null, () => { if (H.sink) { H.sink = false; R.sinkStream.visible = false; Snd.click(); return; } if (P.hand && P.hand.type === 'drink') dropDrink(); setHand(null); Snd.water(); }, 1.2);
W.addIA(R.bin, () => {
  if (!P.hand) return null;
  if (P.hand.type === 'plate' && P.hand.order.special) return '!Die Suppe brauchst du noch!';
  if (P.hand.type === 'plate' || P.hand.type === 'dirty') return 'Wegwerfen';
  if (P.hand.type === 'drink') return 'Getränk wegschütten';
  return null;
}, () => {
  const h = P.hand;
  if (h.type === 'drink') { dropDrink(); setHand(null); Snd.water(); return; }
  if (h.type === 'plate' && h.order && !h.order.void && !h.order.t7 && !h.order.special && h.order.cust && h.order.cust.state === 'waitFood') h.order.status = 'new';
  if (h.type === 'plate' && h.order.special) return;
  setHand(null); Snd.plate();
});
W.addIA(R.mop, () => !P.hand ? 'Mopp nehmen' : P.hand.type === 'mop' ? 'Mopp zurückstellen' : null, () => {
  if (!P.hand) { setHand({ type: 'mop' }); R.mop.visible = true; R.mop.children[0].visible = false; R.mop.children[1].visible = false; }
  else { setHand(null); R.mop.children[0].visible = true; R.mop.children[1].visible = true; }
  Snd.click();
});
const payQueue = [];
const PAY_SPOTS = [[-3.3, 2.2], [-2.4, 2.33], [-1.5, 2.46]];
W.addIA(R.register, () => {
  const c = payQueue.find(q => q.state === 'waitPay');
  if (c) return `Kassieren (${c.price} €)`;
  if (payQueue.length) return '!Gast kommt gleich zur Kasse';
  return '!Kasse';
}, () => {
  const c = payQueue.find(q => q.state === 'waitPay'); if (!c) return;
  const card = c.kind === 'normal' && Math.random() < 0.45;
  if (params.has('autotill')) { finishPay(c, card, 0); return; }
  openTill(c, card);
});
function finishPay(c, card, lost) {
  if (payQueue.indexOf(c) < 0) return;
  payQueue.splice(payQueue.indexOf(c), 1);
  const bonus = addStreak(!!c.happy && !lost, c.g.position.x, c.g.position.z);
  c.tip += bonus;
  const sum = c.price + c.tip;
  popup(`+${sum - lost} €`, c.g.position.x, 2.2, c.g.position.z, lost ? '#ff8d80' : '#ffe27a', true);
  if (c.kind === 'normal') setTimeout(() => popup('★'.repeat(c.stars || 2) + '☆'.repeat(3 - (c.stars || 2)), c.g.position.x, 2.6, c.g.position.z, '#ffd24a'), 350);
  S.money += sum - lost; S.earned += sum - lost; day.earned += sum - lost; S.served++;
  R.regScreen.userData.draw([c.price.toFixed(2)]);
  if (card) { Snd.click(); setTimeout(() => Snd.coin(), 350); } else Snd.cash();
  toast(`+${c.price} €` + (card ? ' mit Karte' : ' bar') + (c.tip ? ` · Trinkgeld ${c.tip} €` : '') + (lost ? ` · ${lost} € zu viel Rückgeld!` : ''), lost ? '#ff8d80' : '#ffe27a');
  updateMoney();
  c.sayLine(c.kind === 'faceless' ? pick(['…', 'Danke.']) : lost ? pick(['Oh, danke! (grinst)', 'Wie großzügig …']) : pick(['Hat super geschmeckt!', 'Gerne wieder!', 'Lecker war\'s.', 'Danke, tschüss!', 'Schönen Abend noch!']));
  if (c.kind === 'normal') c.waveT = 1.4;
  c.leave(pathOutFrom(c.g.position.x, c.g.position.z));
  day.served++;
  payQueue.forEach((q, i) => { if (q.state === 'waitPay') q.queueTo(i); });
}

// ---------- Kassen-Bildschirm ----------
const MONEY = [{ v: 1, coin: true }, { v: 2, coin: true }, { v: 5 }, { v: 10 }, { v: 20 }, { v: 50 }];
const NOTE_COL = { 5: '#9aa4b8', 10: '#d88a7a', 20: '#8ab4d8', 50: '#e0b060' };
let TS = null;
const eur = (v) => v.toFixed(2).replace('.', ',');
function openTill(c, card) {
  const bill = c.price;
  let given = bill;
  if (!card) {
    const r = Math.random();
    if (r < 0.15) given = bill; // passend
    else { const notes = [5, 10, 20, 50].filter(n => n > bill); given = notes[Math.random() < 0.7 ? 0 : Math.min(1, notes.length - 1)] || 50; if (given < bill) given = Math.ceil(bill / 10) * 10; }
  }
  const items = [];
  (c.foods || []).forEach(f => items.push([f.dish, PRICES[f.dish]]));
  if (c.drinkOrder && c.drinkOrder.status === 'served') items.push([c.drinkOrder.dish, DRINKS[c.drinkOrder.dish]]);
  const rest = bill - items.reduce((a, x) => a + x[1], 0); if (rest) items.push(['Sonstiges', rest]);
  TS = { c, card, bill, given, items, step: 'sum', entry: '', tray: [], open: false };
  openModal('till');
  $('tillCust').textContent = c.table ? `KUNDE · TISCH ${c.table.name}` : 'KUNDE';
  c.sayLine(card ? pick(['Mit Karte, bitte.', 'Geht Karte?', 'Ich zahl mit Karte.']) : given === bill ? pick(['Bar. Hab\'s passend.', 'Passt genau.']) : pick(['Bar, bitte.', `Ich zahl bar. Hier, ${given} Euro.`, 'Bar geht, oder?']));
  actScare('till');
  renderTill(); $('till').classList.remove('hidden');
}
function tillHint(t, bad) { const h = $('tillHint'); h.textContent = t; h.classList.toggle('bad', !!bad); }
function renderTill() {
  const t = TS; if (!t) return;
  const entryV = t.entry === '' ? null : +t.entry;
  $('tillBon').innerHTML = (t.haunt ? '<div class="bl" style="color:#a01010"><b>1× DION</b><b>14,03</b></div><div style="color:#a01010">HILF MIR</div>' : '') + `<div>REG. 01</div><div>${t.c.table ? 'TISCH ' + t.c.table.name : ''}</div><hr>` + t.items.map(([n, p]) => `<div class="bl"><span>${n}</span><span>${eur(p)}</span></div>`).join('') + `<hr><div class="bl"><b>SUMME</b><b>${eur(t.bill)}</b></div>` + (t.step === 'change' || t.step === 'done' ? `<div class="bl"><span>BAR</span><span>${eur(t.given)}</span></div><div class="bl"><span>RÜCKG.</span><span>${eur(t.given - t.bill)}</span></div>` : t.card && t.step !== 'sum' ? '<div class="bl"><span>KARTE</span><span>✓</span></div>' : '');
  $('dSum').textContent = t.step === 'sum' ? (entryV === null ? '0,00' : eur(entryV)) : eur(t.bill);
  $('dGiv').textContent = t.step === 'given' ? (entryV === null ? '0,00' : eur(entryV)) : t.step === 'change' || t.step === 'done' ? eur(t.given) : '';
  $('dChg').textContent = t.step === 'change' || t.step === 'done' ? eur(t.given - t.bill) : '';
  $('dState').textContent = t.open ? 'LADE OFFEN' : t.card && t.step === 'card' ? 'KARTE …' : 'LADE ZU';
  $('dState').classList.toggle('open', t.open);
  // Was der Kunde in der Hand hält
  $('tillGive').innerHTML = t.card ? '<div class="cardv">▬▬ KARTE ▬▬<br><small>**** 1998</small></div>' : noteHTML(t.given);
  const traySum = t.tray.reduce((a, v) => a + v, 0);
  const counts = {}; t.tray.forEach(v => counts[v] = (counts[v] || 0) + 1);
  $('trayItems').innerHTML = Object.keys(counts).sort((a, b) => b - a).map(v => `<button class="tri" data-v="${v}">${moneyHTML(+v)}<span>×${counts[v]}</span></button>`).join('');
  $('trayItems').querySelectorAll('.tri').forEach(b => b.onclick = () => { const i = t.tray.lastIndexOf(+b.dataset.v); if (i >= 0) { t.tray.splice(i, 1); Snd.coin(); renderTill(); } });
  const need = t.given - t.bill;
  $('traySum').innerHTML = t.step === 'change' ? `${traySum === need ? '<b class="ok">PASST</b>' : traySum > need ? '<b class="bad">ZU VIEL</b>' : '<b>FEHLT ' + eur(need - traySum) + '</b>'}<br>= ${eur(traySum)} €` : '';
  $('tillDrawer').classList.toggle('open', t.open);
  if (t.step === 'sum') tillHint(`1  TIPPE DIE SUMME VOM BON EIN – DANN ${t.card ? 'KARTE' : 'BAR'}`);
  else if (t.step === 'given') tillHint(`2  TIPPE EIN, WIE VIEL DER KUNDE GIBT (${t.given} €) – DANN BAR`);
  else if (t.step === 'change') tillHint(need === 0 ? '3  PASST GENAU – LADE ZU' : `3  GIB ${eur(need)} € RÜCKGELD HERAUS – DANN LADE ZU`);
  else if (t.step === 'card') tillHint('KARTE WIRD GELESEN …');
}
function moneyHTML(v) { return v <= 2 ? `<span class="coin c${v}">${v}€</span>` : `<span class="note" style="background:${NOTE_COL[v]}">${v}</span>`; }
function noteHTML(v) { // Geld in der Hand des Kunden (passend: mehrere Scheine/Münzen)
  const parts = []; let r = v; for (const n of [50, 20, 10, 5, 2, 1]) while (r >= n) { parts.push(n); r -= n; }
  return parts.map(moneyHTML).join('');
}
function tillKey(k) {
  const t = TS; if (!t || t.step === 'card' || t.step === 'done') return;
  if (/^[0-9]$/.test(k)) {
    if (t.open) { const m = MONEY[+k - 1]; if (m) { t.tray.push(m.v); Snd.coin(); } renderTill(); return; }
    if (t.entry.length < 4) { t.entry = (t.entry + k).replace(/^0+(?=\d)/, ''); Snd.click(); } renderTill(); return;
  }
  if (k === 'back') { if (t.open) { t.tray.pop(); Snd.coin(); } else t.entry = t.entry.slice(0, -1); renderTill(); return; }
  if (k === 'C') { if (t.open) t.tray = []; else t.entry = ''; Snd.click(); renderTill(); return; }
  if (t.step === 'sum' && (k === 'bar' || k === 'karte' || k === 'ok')) {
    if (+t.entry !== t.bill) { Snd.error(); tillHint(`FALSCH! SCHAU AUF DEN BON: SUMME ${eur(t.bill)}`, true); t.entry = ''; renderTillLater(); return; }
    const wantCard = k === 'karte' ? true : k === 'bar' ? false : t.card;
    if (wantCard !== t.card) { Snd.error(); t.c.sayLine(t.card ? 'Ich zahl doch mit Karte!' : 'Ich zahl bar!'); tillHint(t.card ? 'DER KUNDE WILL MIT KARTE ZAHLEN!' : 'DER KUNDE ZAHLT BAR!', true); return; }
    t.entry = ''; Snd.click();
    if (t.card) { t.step = 'card'; renderTill(); setTimeout(() => { if (TS !== t) return; Snd.ding(); tillHint('BEZAHLT ✓'); t.step = 'done'; setTimeout(() => closeTill(true), 700); }, 1300); return; }
    if (t.given === t.bill) { t.step = 'change'; t.open = true; Snd.cash(); renderTill(); return; }
    t.step = 'given'; renderTill(); return;
  }
  if (t.step === 'given' && (k === 'bar' || k === 'ok')) {
    if (+t.entry !== t.given) { Snd.error(); tillHint(`FALSCH! DER KUNDE GIBT DIR ${t.given} €`, true); t.entry = ''; renderTillLater(); return; }
    t.entry = ''; t.step = 'change'; t.open = true; Snd.cash(); renderTill(); return;
  }
  if (t.step === 'change' && (k === 'close' || k === 'ok')) {
    const need = t.given - t.bill, got = t.tray.reduce((a, v) => a + v, 0);
    if (got < need) { Snd.error(); tillHint(`ZU WENIG RÜCKGELD! ES FEHLEN ${eur(need - got)} €`, true); t.c.sayLine('Da fehlt noch was!'); return; }
    t.open = false; t.step = 'done'; Snd.click(); renderTill();
    if (t.haunt && LV() >= 6 && Math.random() < 0.45) { $('dSum').textContent = '19,98'; $('dGiv').textContent = 'HILF'; $('dChg').textContent = 'MIR'; Snd.radio(0.5); setTimeout(() => { closeTill(true, got - need); setTimeout(() => jumpscare('faceless', 380), 250); }, 900); return; }
    setTimeout(() => closeTill(true, got - need), 450);
  }
}
function renderTillLater() { setTimeout(() => { if (TS) renderTill(); }, 1400); }
function closeTill(paid, lost = 0) {
  const t = TS; TS = null; $('till').classList.add('hidden'); closeModal();
  if (paid && t) finishPay(t.c, t.card, lost);
}
(function buildTillPad() {
  const keys = [['7', '7'], ['8', '8'], ['9', '9'], ['⌫', 'back', 'k-back'], ['4', '4'], ['5', '5'], ['6', '6'], ['BAR', 'bar', 'k-bar'], ['1', '1'], ['2', '2'], ['3', '3'], ['KARTE', 'karte', 'k-card'], ['C', 'C'], ['0', '0'], ['OK', 'ok', 'k-ok'], ['LADE ZU', 'close', 'k-close']];
  $('tillPad').innerHTML = keys.map(([l, k, c]) => `<button class="pk ${c || ''}" data-k="${k}">${l}</button>`).join('');
  $('tillPad').querySelectorAll('.pk').forEach(b => b.onclick = () => tillKey(b.dataset.k));
  $('tillDrawer').innerHTML = MONEY.map((m, i) => `<button class="slot" data-i="${i}">${moneyHTML(m.v)}<i>${i + 1}</i></button>`).join('');
  $('tillDrawer').querySelectorAll('.slot').forEach(b => b.onclick = () => { if (!TS || !TS.open) { Snd.error(); tillHint('DIE LADE IST ZU – ERST DEN BETRAG EINTIPPEN', true); renderTillLater(); return; } TS.tray.push(MONEY[+b.dataset.i].v); Snd.coin(); renderTill(); });
  $('tillEsc').onclick = () => closeTill(false);
  addEventListener('keydown', e => {
    if (modal !== 'till') return;
    const m = { Backspace: 'back', Enter: TS && TS.open ? 'close' : 'ok', Escape: 'esc', KeyB: 'bar', KeyK: 'karte', KeyC: 'C', Delete: 'C' };
    let k = /^Digit[0-9]$/.test(e.code) ? e.code.slice(5) : /^Numpad[0-9]$/.test(e.code) ? e.code.slice(6) : m[e.code];
    if (!k) return; e.preventDefault(); e.stopImmediatePropagation();
    if (k === 'esc') { closeTill(false); return; }
    tillKey(k);
  }, true);
})();

// Bar: Getränke einschenken
function makeDrink(name) {
  const g = new THREE.Group();
  const glass = new THREE.Mesh(new THREE.CylinderGeometry(0.045, 0.038, 0.14, 7), new THREE.MeshLambertMaterial({ color: '#d8f0f0', transparent: true, opacity: 0.45 }));
  glass.position.y = 0.07; g.add(glass);
  const liq = new THREE.Mesh(new THREE.CylinderGeometry(0.04, 0.035, name === 'Kaffee' ? 0.06 : 0.11, 7), new THREE.MeshLambertMaterial({ color: DRINK_COL[name] || '#888' }));
  liq.position.y = name === 'Kaffee' ? 0.035 : 0.06; g.add(liq);
  if (name === 'Kaffee') { glass.scale.set(1.3, 0.55, 1.3); glass.position.y = 0.04; liq.scale.set(1.3, 1, 1.3); const h = new THREE.Mesh(new THREE.BoxGeometry(0.02, 0.04, 0.02), new THREE.MeshLambertMaterial({ color: '#e8e8e0' })); h.position.set(0.065, 0.045, 0); g.add(h); }
  return g;
}
const pendingDrink = () => orders.find(o => o.drink && o.status === 'bar' && !o.void && o.cust && custs.includes(o.cust));
function dropDrink() { const o = P.hand && P.hand.order; if (o && o.status === 'carried' && !o.void) o.status = 'bar'; }
W.addIA(R.bar, () => {
  const o = pendingDrink();
  if (P.hand) return P.hand.type === 'drink' ? '!Bring das Getränk zu T' + P.hand.order.table.name : null;
  if (!o) return '!Bar – gerade will niemand etwas trinken';
  return `${o.dish} einschenken (T${o.table.name})`;
}, () => {
  const o = pendingDrink(); if (!o || P.hand) return;
  o.status = 'carried';
  setHand({ type: 'drink', drink: o.dish, order: o, mesh: makeDrink(o.dish) }); Snd.water();
}, 0.9);

// Tische
TABLES.forEach(t => {
  t.ia = W.addIA(t.g, () => {
    if (t.dirty && !P.hand) return 'Abräumen';
    if (t.dirty && P.hand && P.hand.type === 'dirty') return P.hand.n < 6 ? `Abräumen (Stapel: ${P.hand.n + 1})` : '!Stapel ist voll – erst spülen';
    if (t.dirty) return '!Erst Hände frei machen';
    return null;
  }, () => {
    if (!t.dirty) return;
    if (P.hand && P.hand.type === 'dirty' && P.hand.n < 6) { // auf den Stapel
      scene.remove(t.dirty); t.dirty = null; const m = makeDish('', true); m.position.y = P.hand.n * 0.035; m.rotation.y = (Math.random() - 0.5) * 0.5; P.hand.mesh.add(m); P.hand.n++; setLayer(m, 2);
      handPop(); Snd.plate(); popup('×' + P.hand.n, t.x, 1.1, t.z, '#e8eedd'); updateHandHUD(); return;
    }
    if (P.hand) return;
    scene.remove(t.dirty); t.dirty = null; const st = new THREE.Group(); st.add(makeDish('', true)); setHand({ type: 'dirty', n: 1, mesh: st }); Snd.plate();
  });
});
function setupTables() {
  TABLES.forEach((t, i) => {
    const active = i < 5 ? i < S.upg.tables : i < 8 ? S.anbau : (i - 8) < (S.upg.terrace || 0);
    t.active = active; t.g.visible = active; t.col.on = active; NAV.dirty = true;
    R.cushions.children.forEach(c => { if (c.userData.slot === i) c.visible = active; });
  });
}
function freeTable() {
  const free = TABLES.filter(t => t.active && !t.cust && !t.dirty && !t.reserved);
  return free.length ? pick(free) : null;
}

// Flecken
function addSpill(x, z) {
  const m = new THREE.Mesh(new THREE.CircleGeometry(rand(0.25, 0.4), 7), new THREE.MeshLambertMaterial({ color: '#3a2a12', transparent: true, opacity: 0.85 }));
  m.rotation.x = -Math.PI / 2; m.position.set(x, 0.012, z); scene.add(m);
  const sp = { m };
  sp.ia = W.addIA(m, () => P.hand && P.hand.type === 'mop' ? 'Wischen' : '!Fleck – hol den Mopp (Küche)', () => {
    if (!P.hand || P.hand.type !== 'mop') return;
    scene.remove(m); const i = spills.indexOf(sp); if (i >= 0) spills.splice(i, 1); W.removeIA(sp.ia); Snd.mop();
  }, 1.4);
  spills.push(sp);
}

// ---------- Gäste ----------
const GREET = ['Morgen.', 'Hallo!', 'Ist hier noch frei?', 'Riecht gut hier.', 'Na, neu hier?', 'Hi!'];
const ORDER_LINES = ['Einmal {d}, bitte.', 'Ich nehm {d}.', '{d}. Und schnell bitte.', 'Habt ihr {d}? Dann das.', 'Für mich {d}.'];
const CREEPY = ['Ist es hier immer so kalt?', 'Der Koch … kommt mir bekannt vor.', 'Mein Opa hat hier früher gegessen. Damals, bevor das passiert ist.', 'Hört ihr das Klopfen auch?', 'Warum gibt es keinen Tisch 7?', 'Früher hieß der Laden auch schon Sonne, oder?'];
const FACELESS = ['Tisch sieben ist reserviert.', 'Er wartet schon so lange.', 'Es ist so kalt hier.', 'Mach die Bestellung fertig.', 'Wir sind wegen ihm hier.'];
// ---------- Wegfindung für Gäste (Raster + A*, dann geglättet) ----------
const NAV = { x0: -5.6, z0: -0.4, cs: 0.2, nx: 92, nz: 80, grid: null, dirty: true, r: 0.27 };
function navBuild() {
  const { x0, z0, cs, nx, nz, r } = NAV, g = new Uint8Array(nx * nz);
  for (const c of W.colliders) {
    if (!c.on || c === R.doorBlock || c === R.coldCol) continue;
    const i0 = Math.max(0, Math.ceil((c.x0 - r - x0) / cs - 0.5)), i1 = Math.min(nx - 1, Math.floor((c.x1 + r - x0) / cs - 0.5));
    const j0 = Math.max(0, Math.ceil((c.z0 - r - z0) / cs - 0.5)), j1 = Math.min(nz - 1, Math.floor((c.z1 + r - z0) / cs - 0.5));
    for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) g[j * nx + i] = 1;
  }
  NAV.grid = g; NAV.dirty = false;
}
const navC = (k) => [NAV.x0 + (k % NAV.nx + 0.5) * NAV.cs, NAV.z0 + (Math.floor(k / NAV.nx) + 0.5) * NAV.cs];
function navCell(x, z) { const i = Math.floor((x - NAV.x0) / NAV.cs), j = Math.floor((z - NAV.z0) / NAV.cs); return (i < 0 || j < 0 || i >= NAV.nx || j >= NAV.nz) ? -1 : j * NAV.nx + i; }
function navSnap(x, z) {
  const i = clamp(Math.floor((x - NAV.x0) / NAV.cs), 0, NAV.nx - 1), j = clamp(Math.floor((z - NAV.z0) / NAV.cs), 0, NAV.nz - 1);
  let best = -1, bd = 1e9;
  for (let rr = 0; rr <= 8 && best < 0; rr++) for (let dj = -rr; dj <= rr; dj++) for (let di = -rr; di <= rr; di++) {
    if (Math.max(Math.abs(di), Math.abs(dj)) !== rr) continue;
    const ii = i + di, jj = j + dj; if (ii < 0 || jj < 0 || ii >= NAV.nx || jj >= NAV.nz) continue;
    const k = jj * NAV.nx + ii; if (NAV.grid[k]) continue;
    const [cx, cz] = navC(k), d = (cx - x) ** 2 + (cz - z) ** 2; if (d < bd) { bd = d; best = k; }
  }
  return best;
}
function navClear(ax, az, bx, bz) {
  const d = Math.hypot(bx - ax, bz - az), n = Math.ceil(d / 0.08);
  for (let s = 1; s < n; s++) { const k = navCell(ax + (bx - ax) * s / n, az + (bz - az) * s / n); if (k < 0 || NAV.grid[k]) return false; }
  return true;
}
function navPath(ax, az, bx, bz) {
  if (NAV.dirty || !NAV.grid) navBuild();
  const sK = navSnap(ax, az), eK = navSnap(bx, bz);
  if (sK < 0 || eK < 0) return [[bx, bz]];
  const nx = NAV.nx, N = nx * NAV.nz, gS = new Float32Array(N).fill(1e9), from = new Int32Array(N).fill(-1), done = new Uint8Array(N);
  const [ex, ez] = navC(eK), h = (k) => { const [x, z] = navC(k); return Math.hypot(x - ex, z - ez); };
  const heap = [[h(sK), sK]]; gS[sK] = 0;
  const push = (it) => { heap.push(it); let i = heap.length - 1; while (i > 0) { const p = (i - 1) >> 1; if (heap[p][0] <= heap[i][0]) break; [heap[p], heap[i]] = [heap[i], heap[p]]; i = p; } };
  const pop = () => { const top = heap[0], last = heap.pop(); if (heap.length) { heap[0] = last; let i = 0; for (;;) { const l = 2 * i + 1, r = l + 1; let m = i; if (l < heap.length && heap[l][0] < heap[m][0]) m = l; if (r < heap.length && heap[r][0] < heap[m][0]) m = r; if (m === i) break; [heap[m], heap[i]] = [heap[i], heap[m]]; i = m; } } return top; };
  const D = [[1, 0, 1], [-1, 0, 1], [0, 1, 1], [0, -1, 1], [1, 1, 1.414], [1, -1, 1.414], [-1, 1, 1.414], [-1, -1, 1.414]];
  let found = false;
  while (heap.length) {
    const [, k] = pop(); if (done[k]) continue; done[k] = 1;
    if (k === eK) { found = true; break; }
    const i = k % nx, j = (k - i) / nx;
    for (const [di, dj, c] of D) {
      const ii = i + di, jj = j + dj; if (ii < 0 || jj < 0 || ii >= nx || jj >= NAV.nz) continue;
      const kk = jj * nx + ii; if (NAV.grid[kk] || done[kk]) continue;
      if (di && dj && (NAV.grid[j * nx + ii] || NAV.grid[jj * nx + i])) continue; // keine Ecken schneiden
      const ng = gS[k] + c * NAV.cs; if (ng < gS[kk]) { gS[kk] = ng; from[kk] = k; push([ng + h(kk), kk]); }
    }
  }
  if (!found) return [[bx, bz]];
  const cells = []; for (let k = eK; k >= 0; k = from[k]) cells.push(navC(k)); cells.reverse();
  // Glätten: so weit wie möglich geradeaus laufen
  const out = []; let a = 0;
  while (a < cells.length - 1) { let b = cells.length - 1; while (b > a + 1 && !navClear(cells[a][0], cells[a][1], cells[b][0], cells[b][1])) b--; out.push(cells[b]); a = b; }
  if (out.length && navClear(ax, az, out[0][0], out[0][1]) === false) out.unshift(cells[0]);
  out.push([bx, bz]);
  return out;
}
const approach = (t) => [t.seat.x, t.seat.z + 0.62];
const exitPoint = (x) => [x < -2 ? -3 : x > 3 ? 3 : rand(-0.4, 0.4), 13.5];
function pathIn(t, sx, sz) { const [ax, az] = approach(t); return [...navPath(sx, sz, ax, az), [t.seat.x, t.seat.z]]; }
function pathOutFrom(x, z) { const [ex, ez] = exitPoint(x); return navPath(x, z, ex, ez); }
function pathOut(t) { const [ax, az] = approach(t); return [[ax, az], ...pathOutFrom(ax, az)]; }
// Aussehen eines normalen Gastes
const SHIRTS_G = ['#7a3a2a', '#2a4a6a', '#4a6a2a', '#6a5a2a', '#5a2a5a', '#8a8a7a', '#2a6a6a', '#b8a888', '#3a3a4a', '#8a2a3a'];
function guestLook(fem, o = {}) {
  const old = o.old, child = o.child;
  return {
    skin: pick(SKINS), hair: old ? pick(['#b8b8b0', '#d8d8d0', '#8a8a84']) : pick(HAIRS),
    hairStyle: child ? pick(fem ? ['ponytail', 'long'] : ['short', 'curly']) : old ? pick(fem ? ['bun', 'short'] : ['buzz', 'none', 'short']) : pick(fem ? ['long', 'ponytail', 'bun'] : ['short', 'buzz', 'curly', 'none']),
    shirt: pick(SHIRTS_G), pants: pick(['#2a2f3a', '#3a3020', '#1a1a1a', '#4a4a52']), shoes: pick(['#1b1b1b', '#3a2a1a', '#d8d8d0']),
    face: pick(['normal', 'smile']), faceOpts: fem ? { lash: true } : {},
    scale: child ? rand(0.66, 0.74) : old ? rand(0.9, 0.97) : rand(0.93, 1.07),
    ...(Math.random() < (old ? 0.55 : 0.18) ? { glasses: pick(['#1a1a1a', '#5a3a1a', '#8a8a8a']) } : {}),
    ...(!fem && !child && Math.random() < 0.2 ? { beard: true } : {}),
    ...(!child && Math.random() < 0.12 ? { hat: 'cap', hatColor: pick(['#7a1a1a', '#1a3a7a', '#2a2a2a']) } : !child && Math.random() < 0.1 ? { beanie: pick(['#2a4a6a', '#6a2a2a', '#3a3a3a']) } : {}),
  };
}
// Requisiten für sitzende Gäste: Handy + Speisekarte
const phoneScrM = new THREE.MeshBasicMaterial({ color: '#8ad0ff' }), menuCardM = new THREE.MeshLambertMaterial({ color: '#e8dcb8' });
function addProps(g) {
  const u = g.userData;
  const ph = new THREE.Mesh(new THREE.BoxGeometry(0.07, 0.015, 0.12), phoneScrM); ph.position.set(0, -0.62, 0.06); ph.visible = false; u.arms[1].add(ph); u.phone = ph;
  const mc = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.4, 0.012), menuCardM); mc.position.set(0, 1.12, 0.32); mc.rotation.x = -0.45; mc.visible = false; u.body.add(mc); u.menu = mc;
}
const NAMES_OLD = ['ÄLTERE DAME', 'ÄLTERER HERR'];
// Laufen mit Abstand halten (Gäste rempeln sich nicht an)
function walkersAround(self) {
  const l = [];
  for (const c of custs) { if (c.g !== self) l.push(c.g); if (c.m && c.m.g !== self && c.m.g.visible) l.push(c.m.g); }
  if (dion.root.visible) l.push(dion.root);
  return l;
}
function stepWalker(w, dt, owner) {
  const g = w.g;
  if (!w.path.length) return false;
  const tgt = w.path[0]; const dx = tgt.x - g.position.x, dz = tgt.z - g.position.z, d = Math.hypot(dx, dz);
  if (d < 0.05) { w.path.shift(); if (!w.path.length && w.then) { const f = w.then; w.then = null; f(); } return true; }
  const fx = dx / d, fz = dz / d;
  let sp = w.sp, blocked = false, byPlayer = false;
  const others = walkersAround(g);
  const chk = (ox, oz, pl) => { const ex = ox - g.position.x, ez = oz - g.position.z, e = Math.hypot(ex, ez); if (e < 0.75 && (ex * fx + ez * fz) / (e || 1) > 0.45 && e < d + 0.3) { blocked = true; if (pl) byPlayer = true; } };
  for (const o of others) chk(o.position.x, o.position.z, false);
  chk(P.x, P.z, true);
  if (blocked) {
    w.blockT = (w.blockT || 0) + dt;
    if (byPlayer && w.blockT > 1.1 && !w.excused && owner && owner.kind === 'normal') { w.excused = true; say(owner.who, pick(['Entschuldigung …', 'Darf ich mal durch?', 'Verzeihung.'])); }
    sp = w.blockT > 2.5 ? w.sp * 0.6 : 0; // nach kurzem Warten trotzdem weiter
  } else { w.blockT = 0; }
  if (sp > 0) { g.position.x += fx * Math.min(d, sp * dt); g.position.z += fz * Math.min(d, sp * dt); }
  const ty = Math.atan2(dx, dz); let dy = ty - g.rotation.y; dy = Math.atan2(Math.sin(dy), Math.cos(dy)); g.rotation.y += dy * Math.min(1, dt * 7);
  animPerson(g, dt, sp > 0 ? w.sp : 0);
  return true;
}
// Was ein sitzender Gast gerade tut
function actPerson(w, dt, cust) {
  const u = w.g.userData, a = w.act || (w.act = { kind: '', t: 0, yaw: 0 });
  a.t -= dt;
  const st = cust.state;
  if (a.t <= 0) {
    a.t = rand(3, 7);
    if (st === 'waitOrder') a.kind = Math.random() < 0.7 ? 'menu' : 'look';
    else if (st === 'waitFood' || st === 'waitPay') a.kind = cust.m ? pick(['talk', 'talk', 'phone', 'look']) : pick(['phone', 'look', 'look']);
    else if (st === 'eat') a.kind = 'eat';
    else a.kind = '';
    if (cust.kind !== 'normal') a.kind = 'still';
    a.yaw = rand(-1.1, 1.1);
  }
  u.phone.visible = a.kind === 'phone'; u.menu.visible = a.kind === 'menu' && st === 'waitOrder';
  const hg = u.headG, k = Math.min(1, dt * 4);
  let yaw = 0, pitch = 0;
  if (a.kind === 'menu') { u.arms[0].rotation.x = -1.05; u.arms[1].rotation.x = -1.05; pitch = 0.35; }
  else if (a.kind === 'phone') { u.arms[1].rotation.x = -1.35; pitch = 0.55; }
  else if (a.kind === 'talk') { pitch = Math.sin(GT * 3 + w.g.id) * 0.08; u.arms[0].rotation.x = -0.6 - Math.max(0, Math.sin(GT * 2.3 + w.g.id)) * 0.6; }
  else if (a.kind === 'look') yaw = a.yaw;
  else if (a.kind === 'eat') { u.arms[1].rotation.x = -1.2 + Math.sin(GT * 6 + w.g.id) * 0.3; pitch = 0.3; }
  // Bestellen wollen: zum Kellner schauen, nach einer Weile Hand heben
  const dP = dist2(P.x, P.z, w.g.position.x, w.g.position.z);
  const toP = Math.atan2(P.x - w.g.position.x, P.z - w.g.position.z) - w.g.rotation.y, toPn = Math.atan2(Math.sin(toP), Math.cos(toP));
  if (w === cust && st === 'waitOrder' && cust.pat < cust.patMax * 0.75 && cust.kind === 'normal') {
    yaw = clamp(toPn, -1.3, 1.3); pitch = 0; u.menu.visible = false;
    if (dP < 9 && Math.sin(GT * 1.3) > -0.2) u.arms[0].rotation.x = -2.75;
  } else if (dP < 2.2 && a.kind !== 'phone' && a.kind !== 'menu') { yaw = clamp(toPn, -1.1, 1.1); pitch = 0; }
  // Horror: Starren, Kopf-Drehen, alle frieren ein
  if ((cust.stare && dP < 7) || w.turnT > 0 || (H.freezeT > 0 && cust.sitting)) {
    yaw = toPn; pitch = 0; u.phone.visible = false; u.menu.visible = false;
    if (H.freezeT > 0) { u.arms[0].rotation.x = -0.6; u.arms[1].rotation.x = -0.6; }
  }
  if (w.turnT > 0) { w.turnT -= dt; hg.rotation.y += clamp(yaw - hg.rotation.y, -dt * 1.1, dt * 1.1); }
  else hg.rotation.y += (yaw - hg.rotation.y) * k;
  hg.rotation.x += (pitch - hg.rotation.x) * k;
}

class Customer {
  constructor(table, kind = 'normal') {
    this.kind = kind; this.table = table; table.cust = this;
    const fem = Math.random() < 0.5, old = kind === 'normal' && Math.random() < 0.18;
    let look;
    if (kind === 'mantel') look = { skin: '#b8b4a8', hair: '#555', hairStyle: 'buzz', coat: '#26221e', pants: '#1a1a1a', hat: 'fedora', face: 'sad', faceOpts: { eye: '#000' } };
    else if (kind === 'faceless') look = { skin: '#c8c0b0', hair: pick(HAIRS), hairStyle: pick(fem ? ['long', 'bun'] : ['short', 'buzz']), shirt: pick(['#3a3a3a', '#4a4a44', '#2a2a30']), pants: '#1a1a1a', face: 'blank' };
    else look = guestLook(fem, { old });
    this.who = kind === 'mantel' ? 'MANN IM MANTEL' : old ? NAMES_OLD[fem ? 0 : 1] : fem ? 'KUNDIN' : 'GAST';
    this.faceStyle = look.face; this.g = makePerson(look); addProps(this.g);
    this.g.position.set(rand(-0.4, 0.4), 0, 12); scene.add(this.g);
    this.sp = kind === 'faceless' ? 0.9 : old ? rand(0.8, 0.98) : rand(1.1, 1.45);
    this.dish = kind === 'mantel' ? 'Suppe' : pick(menuDishes());
    this.tip = 0;
    this.bubble = textSprite('', '#ffe27a'); this.bubble.visible = false; this.g.add(this.bubble); this.bubble.position.y = 2.05;
    this.state = 'walk'; this.path = []; this.sitting = false; this.pat = 0; this.patMax = 1; this.t = 0;
    this.drink = kind === 'normal' && Math.random() < 0.6 ? pick(drinkList()) : null;
    this.stare = kind === 'normal' && LV() >= 5 && Math.random() < 0.12;
    // Begleitung (Freund/in oder Kind) – nur drinnen, dort gibt es den zweiten Stuhl gut erreichbar
    this.foods = [{ who: 'lead', dish: this.dish }];
    if (kind === 'normal' && table.z < 8 && Math.random() < 0.4) {
      const child = !old && Math.random() < 0.3, f2 = Math.random() < 0.5;
      const ml = guestLook(f2, { child, old: old && Math.random() < 0.7 });
      const mg = makePerson(ml); addProps(mg); mg.position.set(this.g.position.x + 0.55, 0, 12.7); scene.add(mg);
      this.m = { g: mg, path: [], then: null, sp: this.sp, sitting: false, child };
      if (child && this.dish === 'Pizza') this.foods[0].dish = 'Pommes';
      this.foods.push({ who: 'mate', dish: child ? pick(['Pommes', 'Burger'].filter(d => menuDishes().includes(d))) : pick(menuDishes()) });
      const s2 = table.seat2, ax = s2.x, az = s2.z - 0.62;
      this.m.path = [...navPath(mg.position.x, mg.position.z, ax, az), [s2.x, s2.z]].map(p => new THREE.Vector3(p[0], 0, p[1]));
      this.m.then = () => { this.m.sitting = true; mg.position.set(s2.x, 0, s2.z - 0.02); mg.rotation.y = 0; };
    }
    this.dish = this.foods[0].dish;
    this.price = this.foods.reduce((a, f) => a + PRICES[f.dish], 0);
    this.go(pathIn(table, this.g.position.x, this.g.position.z), () => this.sit());
    this.ia = W.addIA(this.g, () => this.label(), () => this.use());
    if (this.m) linkIA(this.m.g, this.ia);
    custs.push(this);
  }
  go(path, then) { this.path = path.map(p => new THREE.Vector3(p[0], 0, p[1])); this.then = then; this.state = this.state === 'leave' ? 'leave' : 'walk'; this.sitting = false; }
  sayLine(t) { say(this.who, t); }
  sit() {
    this.sitting = true; this.g.position.set(this.table.seat.x, 0, this.table.seat.z + 0.02); this.g.rotation.y = Math.PI;
    this.state = 'waitOrder'; this.pat = this.patMax = 70 * (S.upg.juke ? 1.25 : 1) * (this.m ? 1.15 : 1);
    if (dist2(P.x, P.z, this.g.position.x, this.g.position.z) < 7) {
      if (this.kind === 'faceless') this.sayLine('…');
      else if (this.kind === 'mantel') this.sayLine('…');
      else this.sayLine(LV() >= 5 && Math.random() < 0.35 ? pick(CREEPY) : this.m ? pick(['Hallo! Wir sind zu zweit.', 'Hi! Ist hier frei? Für zwei.', 'Guten Tag! Ein Tisch für zwei.']) : pick(GREET));
    }
  }
  unserved() { return this.foods.filter(f => !f.served); }
  label() {
    if (P.hand && P.hand.type === 'drink') {
      if (P.hand.order.cust === this && ['waitFood', 'eat'].includes(this.state)) return 'Getränk servieren: ' + P.hand.drink;
      if (['waitOrder', 'waitFood', 'eat'].includes(this.state)) return '!Das Getränk ist für T' + P.hand.order.table.name;
    }
    switch (this.state) {
      case 'waitOrder': return this.m ? 'Bestellung aufnehmen (2 Personen)' : 'Bestellung aufnehmen';
      case 'waitFood':
        { const mine = plateFor(h => h.order.cust === this); if (mine) return 'Servieren: ' + mine.order.dish; }
        if (P.hand && P.hand.type === 'plate') return P.hand.order.cust === this ? 'Servieren: ' + P.hand.order.dish : `!Falsch – das ist für ${P.hand.order.table ? 'T' + P.hand.order.table.name : '???'}`;
        return '!Wartet auf: ' + this.unserved().map(f => f.dish).join(' + ');
      case 'eat': return '!' + (this.m ? 'Essen gerade' : 'Isst gerade');
      case 'waitPay': case 'toRegister': return '!Wartet an der Kasse';
    }
    return null;
  }
  use() {
    if (P.hand && P.hand.type === 'drink' && P.hand.order.cust === this && ['waitFood', 'eat'].includes(this.state)) {
      const o = P.hand.order; o.status = 'served'; setHand(null); Snd.plate();
      this.glass = makeDrink(o.dish); this.glass.position.set(this.table.x - 0.28, 0.775, this.table.z + 0.3); scene.add(this.glass); linkIA(this.glass, this.ia);
      this.price += DRINKS[o.dish]; this.pat = Math.min(this.patMax, this.pat + this.patMax * 0.25);
      this.sayLine(pick(['Danke!', 'Perfekt.', 'Genau richtig.', 'Ah, endlich was zu trinken.']));
      return;
    }
    if (this.state === 'waitOrder') {
      this.orders = this.foods.map(f => { const o = { id: nextOrderId++, cust: this, table: this.table, dish: f.dish, status: 'new', food: f }; f.order = o; orders.push(o); return o; });
      this.order = this.orders[0];
      if (this.drink) { this.drinkOrder = { id: nextOrderId++, cust: this, table: this.table, dish: this.drink, drink: true, status: 'bar' }; orders.push(this.drinkOrder); }
      if (this.kind === 'normal' && LV() >= 6 && Math.random() < 0.25) { setFace(this.g, 'dark'); Snd.sting(); fearTarget = Math.max(fearTarget, 0.4); setTimeout(() => { setFace(this.g, this.faceStyle || 'normal'); fearTarget = baseFear(); }, 450); }
      if (this.kind === 'faceless' && Math.random() < 0.2) setTimeout(() => jumpscare('faceless', 500), 1200);
      const art = (d) => d === 'Pommes' ? 'Pommes' : d === 'Suppe' ? 'die Suppe' : d === 'Pizza' ? 'eine Pizza' : 'einen ' + d;
      if (this.kind === 'mantel') { this.sayLine('Die Suppe. Wie immer. Die von Dion.'); fire('mantelOrdered'); }
      else if (this.kind === 'faceless') this.sayLine(Math.random() < 0.5 ? pick(FACELESS) : this.dish + '.');
      else {
        const line = this.m ? `Wir nehmen ${art(this.foods[0].dish)} und ${art(this.foods[1].dish)}${this.m.child ? ' fürs Kind' : ''}.` : pick(ORDER_LINES).replace('{d}', art(this.dish));
        this.sayLine(line + (this.drink ? ' Und ' + ({ Wasser: 'ein Wasser', Cola: 'eine Cola', Saft: 'einen Saft', Kaffee: 'einen Kaffee' })[this.drink] + '.' : ''));
      }
      if (this.drink && !flags.barHint) { flags.barHint = true; setTimeout(() => toast('Getränke gibt es an der BAR hinter der Theke!'), 2500); }
      popup('BESTELLT', this.table.x, 1.5, this.table.z, '#e8eedd');
      this.state = 'waitFood'; this.pat = this.patMax = (S.dion ? 170 : 160) * (S.upg.juke ? 1.25 : 1) * (this.m ? 1.2 : 1);
      Snd.click();
      if (S.day <= 3 && !flags.cookHint) { flags.cookHint = true; toast(`Gib die Bestellung an der Durchreiche an ${COOK()}!`); }
    } else if (this.state === 'waitFood' && plateFor(h => h.order.cust === this)) {
      toFront(plateFor(h => h.order.cust === this));
      const o = P.hand.order, f = this.foods.find(f => f.order === o && !f.served); if (!f) return;
      o.status = 'served'; setHand(null); Snd.plate(); f.served = true; actScare('serve');
      f.plate = makeDish(f.dish); f.plate.position.set(this.table.x, 0.775, this.table.z + (f.who === 'lead' ? 0.22 : -0.22)); scene.add(f.plate); linkIA(f.plate, this.ia);
      if (this.unserved().length) { this.sayLine(pick(['Danke! Das andere kommt gleich?', 'Super, eins fehlt noch.'])); return; }
      const frac = this.pat / this.patMax;
      const dirt = spills.length;
      this.tip = Math.max(0, Math.round(this.price * (0.05 + 0.4 * frac) * (S.upg.decor ? 1.3 : 1) * beautyMult() - dirt));
      this.happy = frac > 0.35; this.stars = frac > 0.65 ? 3 : frac > 0.35 ? 2 : 1;
      popup(frac > 0.65 ? 'SCHNELL! ✓' : '✓', this.table.x, 1.4, this.table.z, frac > 0.65 ? '#9aff7a' : '#e8eedd');
      this.plate = this.foods[0].plate;
      if (this.kind === 'mantel') { fire('mantelServed'); this.sayLine('Er hat sich kein bisschen verändert.'); this.state = 'vanish'; this.t = 0; return; }
      if (this.kind !== 'faceless') this.sayLine(pick(['Danke!', 'Sieht lecker aus.', 'Endlich.', 'Mmh!', 'Super, danke.', 'Guten Appetit!']));
      this.state = 'eat'; this.t = this.tMax = rand(8, 12);
    }
  }
  queueTo(i) {
    const [x, z] = PAY_SPOTS[Math.min(i, PAY_SPOTS.length - 1)];
    const keep = this.pat;
    this.go(navPath(this.g.position.x, this.g.position.z, x, z), () => { this.state = 'waitPay'; this.g.rotation.y = Math.PI; this.pat = keep; });
    this.state = 'toRegister';
  }
  clearTable() {
    this.foods.forEach(f => { if (f.plate) { scene.remove(f.plate); f.plate = null; } }); this.plate = null;
    if (this.glass) { scene.remove(this.glass); this.glass = null; }
  }
  finishEating() {
    const n = this.foods.filter(f => f.served).length || 1;
    this.clearTable();
    const dg = new THREE.Group();
    for (let i = 0; i < n; i++) { const dp = makeDish('', true); dp.position.set(this.table.x, 0.775, this.table.z + (i ? -0.22 : 0.22)); dg.add(dp); }
    scene.add(dg); linkIA(dg, this.table.ia); this.table.dirty = dg;
    if (Math.random() < 0.4) addSpill(this.table.x + rand(-0.6, 0.6), this.table.z + rand(1.0, 1.3));
    this.freeSeat();
    const t = this.table; const idx = payQueue.length; payQueue.push(this);
    const [qx, qz] = PAY_SPOTS[Math.min(idx, PAY_SPOTS.length - 1)];
    if (this.drinkOrder && this.drinkOrder.status !== 'served') this.drinkOrder.void = true;
    const [ax, az] = approach(t); const path = [[ax, az], ...navPath(ax, az, qx, qz)];
    this.go(path, () => { this.state = 'waitPay'; this.g.rotation.y = Math.PI; this.pat = this.patMax = 100; });
    this.state = 'toRegister';
    // Begleitung wartet vorne am Eingang
    if (this.m) {
      const m = this.m, s2 = t.seat2, ax2 = s2.x, az2 = s2.z - 0.62, wx = rand(0.9, 1.5), wz = rand(6.6, 7.1);
      m.sitting = false; m.act = null; m.g.userData.phone.visible = false;
      m.path = [[ax2, az2], ...navPath(ax2, az2, wx, wz)].map(p => new THREE.Vector3(p[0], 0, p[1]));
      m.then = () => { m.g.rotation.y = Math.PI; };
    }
  }
  freeSeat() { if (this.table.cust === this) this.table.cust = null; }
  mateOut(fromSeat) {
    const m = this.m; if (!m || m.leaving) return; m.leaving = true; m.sitting = false; m.g.userData.phone.visible = false; m.g.userData.menu.visible = false;
    const s2 = this.table.seat2, st = fromSeat ? [s2.x, s2.z - 0.62] : [m.g.position.x, m.g.position.z];
    const [ex, ez] = exitPoint(st[0]);
    m.path = [st, ...navPath(st[0], st[1], ex + 0.5, ez)].map(p => new THREE.Vector3(p[0], 0, p[1]));
    m.then = () => { m.out = true; m.g.visible = false; };
    m.delay = 0.6;
  }
  leave(path) {
    const fromSeat = this.sitting;
    this.freeSeat(); this.bubble.visible = false; this.state = 'leave'; this.path = path.map(p => new THREE.Vector3(p[0], 0, p[1])); this.sitting = false;
    this.g.userData.phone.visible = false; this.g.userData.menu.visible = false;
    this.then = () => { this.leadOut = true; this.g.visible = false; };
    if (this.m) this.mateOut(fromSeat || this.m.sitting);
  }
  angry() {
    addStreak(false); popup('✗ WÜTEND', this.g.position.x, 2.0, this.g.position.z, '#ff6a5a'); shakeCam(0.25, 0.3);
    (this.orders || [this.order]).forEach(o => { if (o) o.void = true; });
    if (this.drinkOrder) this.drinkOrder.void = true;
    this.clearTable();
    this.sayLine(this.kind === 'faceless' ? '…' : pick(['Das dauert mir zu lange!', 'Ich geh woanders hin.', 'Unglaublich …', 'Na toll.', 'Komm, wir gehen.']));
    const i = payQueue.indexOf(this); if (i >= 0) payQueue.splice(i, 1);
    const t = this.table;
    this.leave(this.state === 'waitPay' || this.state === 'toRegister' ? pathOutFrom(this.g.position.x, this.g.position.z) : pathOut(t));
    day.lost++; Snd.error();
    payQueue.forEach((q, j) => { if (q.state === 'waitPay') q.queueTo(j); });
  }
  remove() {
    scene.remove(this.g); if (this.m) scene.remove(this.m.g);
    this.clearTable();
    if (this.drinkOrder && this.drinkOrder.status !== 'served') this.drinkOrder.void = true;
    const i = custs.indexOf(this); if (i >= 0) custs.splice(i, 1); this.freeSeat(); W.removeIA(this.ia);
  }
  update(dt) {
    const g = this.g, u = g.userData;
    if (this.path.length) stepWalker(this, dt, this);
    else animPerson(g, dt, 0, this.sitting);
    if (this.sitting) actPerson(this, dt, this);
    else if (!this.path.length) { // steht (z. B. an der Kasse): schaut sich um, zum Spieler wenn nah
      const toP = Math.atan2(P.x - g.position.x, P.z - g.position.z) - g.rotation.y, n = Math.atan2(Math.sin(toP), Math.cos(toP));
      const want = dist2(P.x, P.z, g.position.x, g.position.z) < 6 ? clamp(n, -1, 1) : Math.sin(GT * 0.4 + g.id) * 0.5;
      u.headG.rotation.y += (want - u.headG.rotation.y) * Math.min(1, dt * 3); u.headG.rotation.x *= 0.9;
    } else { u.headG.rotation.y *= 0.9; u.headG.rotation.x *= 0.9; }
    if (this.waveT > 0) { this.waveT -= dt; u.armsFixed = this.waveT > 0; u.arms[0].rotation.x = -2.8 + Math.sin(GT * 12) * 0.25; }
    // Begleitung
    const m = this.m;
    if (m && !m.out) {
      if (m.delay > 0) { m.delay -= dt; animPerson(m.g, dt, 0, m.sitting); }
      else if (m.path.length) stepWalker(m, dt, this);
      else animPerson(m.g, dt, 0, m.sitting);
      if (m.sitting) actPerson(m, dt, this);
      else if (!m.path.length && !m.leaving) { const hg = m.g.userData.headG; hg.rotation.y += (Math.sin(GT * 0.5 + 2) * 0.6 - hg.rotation.y) * Math.min(1, dt * 2); }
    }
    if (this.leadOut && (!m || m.out)) { this.remove(); return; }
    // Zustände
    const b = this.bubble; b.position.y = this.sitting ? 1.75 : 2.05;
    if (this.state === 'waitOrder' || this.state === 'waitFood' || this.state === 'waitPay') {
      if (this.kind !== 'mantel' || this.state !== 'waitFood') this.pat -= dt;
      const f = clamp(this.pat / this.patMax, 0, 1), col = f > 0.5 ? '#9aff7a' : f > 0.2 ? '#ffe27a' : '#ff5a4a';
      b.visible = true;
      const un = this.unserved();
      const txt = this.state === 'waitOrder' ? (this.m ? '!!' : '!') : this.state === 'waitFood' ? (un.length ? SHORT[un[0].dish] : '') + (un.length > 1 || (this.drinkOrder && this.drinkOrder.status !== 'served' && !this.drinkOrder.void) ? '+' : '') : '€';
      if (b.userData.last !== txt + col) { b.userData.set(txt, col); b.userData.last = txt + col; }
      if (this.pat <= 0 && this.kind !== 'mantel') this.angry();
    } else b.visible = false;
    if (this.state === 'eat') {
      this.t -= dt;
      const k = clamp(this.t / (this.tMax || 10), 0.15, 1);
      this.foods.forEach(f => f.plate && f.plate.children.forEach((c, i) => { if (i) c.scale.setScalar(k); }));
      if (this.t <= 0) this.finishEating();
    }
    if (this.state === 'vanish') {
      this.t += dt;
      if (this.t > 2.5 && !this.gone) {
        this.gone = true; flicker(null, 1.0); Snd.sting();
        setTimeout(() => {
          this.clearTable();
          R.newspaper.position.set(this.table.x, 0.78, this.table.z + 0.15); R.newspaper.visible = true;
          if (custs.indexOf(this) < 0) return;
          this.remove(); jumpscare('mantel', 650);
          day.served++; S.money += 2; updateMoney(); fire('mantelGone');
        }, 450);
      }
    }
  }
}
function updateCustomers(dt) {
  // neue Gäste
  if (day.open && day.spawned < day.toServe) {
    day.spawnT -= dt;
    if (day.spawnT <= 0) {
      const special = day.specials[day.spawned];
      const t = freeTable();
      if (t) { new Customer(t, special || day.kind || 'normal'); day.spawned++; day.spawnT = day.gap * rand(0.75, 1.25) * (S.upg.neon ? 0.8 : 1) * (1 - 0.05 * extBonus()); Snd.bell(); }
      else day.spawnT = 2;
    }
  }
  for (let i = custs.length - 1; i >= 0; i--) custs[i] && custs[i].update(dt);
  // Eingangstür öffnet sich
  const atDoor = (g) => g.visible && Math.abs(g.position.x) < 1.6 && Math.abs(g.position.z - 8) < 1.6;
  if (doorS.ghostT > 0) doorS.ghostT -= dt;
  let near = doorS.ghostT > 0 || custs.some(c => atDoor(c.g) || (c.m && atDoor(c.m.g))) || (dion.root.visible && Math.abs(dion.root.position.x) < 1.6 && Math.abs(dion.root.position.z - 8) < 1.6) || flags.doorOpen || doorS.open;
  const tgt = near ? -1.3 : 0; R.door.rotation.y += (tgt - R.door.rotation.y) * Math.min(1, dt * 5);
  R.doorBlock.on = R.door.rotation.y > -1.0;
  // Türglocke bimmelt beim Öffnen
  const isOpen = R.door.rotation.y < -0.25;
  if (isOpen && !doorS.wasOpen) { doorS.bellT = 1.2; Snd.chime(); }
  doorS.wasOpen = isOpen;
  if (doorS.bellT > 0) { doorS.bellT -= dt; R.doorBell.rotation.z = Math.sin(doorS.bellT * 22) * 0.5 * doorS.bellT; }
  // Schild dreht sich
  if (signAnim.t > 0) {
    signAnim.t = Math.max(0, signAnim.t - dt); const p = 1 - signAnim.t / 0.45;
    if (p >= 0.5 && !signAnim.drawn) { signAnim.drawn = true; drawSign(signAnim.open); }
    R.sign.rotation.y = signAnim.t > 0 ? p * Math.PI : 0; R.sign.rotation.z = Math.sin(p * Math.PI) * 0.15;
  }
}

// ---------- DION ----------
const dion = { root: new THREE.Group(), model: null, mode: 'off', look: '', task: null, path: [], speed: 1.5, t: 0, headLock: false, chatIdx: 0 };
scene.add(dion.root); dion.root.visible = false;
function dionLook(kind) {
  if (dion.look === kind) return; dion.look = kind;
  if (dion.model) dion.root.remove(dion.model);
  const base = { skin: '#d9b08a', hair: '#1a1410', hairStyle: 'short', pants: '#2a2a2a', faceOpts: { brows: '#1a1410' } };
  dion.name = kind === 'karl' ? 'Karl' : 'Dion';
  const L = kind === 'karl' ? { skin: '#e3bf9c', hair: '#b8b8b0', hairStyle: 'buzz', pants: '#2a2a2a', shirt: '#e9e9df', apron: true, hat: 'chef', face: 'normal', faceOpts: { brows: '#9a9a90' }, scale: 1.04 }
    : kind === 'hoodie' ? { ...base, shirt: '#3a3a4a', face: 'smile' }
    : kind === 'dark' ? { ...base, skin: '#bdb8aa', shirt: '#e9e9df', apron: true, hat: 'chef', face: 'dark' }
    : kind === 'pale' ? { ...base, skin: '#cfc4b0', shirt: '#e9e9df', apron: true, hat: 'chef', face: 'sad' }
    : { ...base, shirt: '#e9e9df', apron: true, hat: 'chef', face: 'smile' };
  dion.model = makePerson(L); dion.root.add(dion.model);
  if (kind === 'dark') monsterize(dion.model);
  linkIA(dion.root, dionIA);
}
const dionIA = W.addIA(dion.root, () => dionLabel(), () => dionUse());
function dionLabel() {
  if (dion.mode === 'arrive') return allow.talkDion ? 'Mit dem Fremden reden' : null;
  if (dion.mode === 'stare') return allow.talkDion ? 'Dion?' : null;
  if (dion.mode === 'work') return dion.task ? `!${COOK()} kocht` : `Mit ${COOK()} reden`;
  return null;
}
const COOK = () => dion.name || 'Dion';
const KARL_CHAT = ['Ich koch hier schon seit 2001. Dein Papa war mein bester Chef.', 'Bring mir die Bestellungen an die Durchreiche, ich mach den Rest.', 'Hörst du das manchmal? Dieses Klopfen aus dem Kühlraum?'];
// Horror-Stufe je Tag (10 Tage → Stufen 1..9)
const LAST_DAY = 10;
const HL = [0, 1, 2, 4, 5, 6, 6, 7, 7, 8, 9];
function LV() { return S.day >= LAST_DAY ? 9 : HL[S.day] || 0; }
const DION_CHAT = {
  3: ['Ich liebe diese Küche. Fühlt sich an wie zu Hause.', 'Gib mir einfach die Bestellungen an der Durchreiche, ich mach den Rest.'],
  4: ['Kennst du das Lied? Das lief hier früher immer.', 'Tisch 7? Keine Ahnung, ' + 'Chef.'],
  5: ['Halt dich vom Kühlraum fern. Bitte.', 'Der Anbau ist schön. Damals war hier nur eine Wand.'],
  6: ['Wer war der Mann im Mantel?', 'Mir ist kalt. Dir nicht?'],
  7: ['Ich hab heute Nacht hier geschlafen. Glaub ich.', 'Welcher Tag ist heute? Ist noch März?'],
};
function dionUse() {
  if (dion.mode === 'arrive' || dion.mode === 'stare') { fire('talkDion'); return; }
  if (dion.mode === 'work') { const l = dion.name === 'Karl' ? KARL_CHAT : DION_CHAT[Math.min(7, LV())] || DION_CHAT[3]; say(COOK().toUpperCase(), l[dion.chatIdx++ % l.length]); }
}
const DION_IDLE = new THREE.Vector3(1.2, 0, -0.9);
function dionTo(x, z, then, speed) { dion.path = [new THREE.Vector3(x, 0, z)]; dion.then = then; if (speed) dion.speed = speed; }
function dionFace(yaw) { dion.faceYaw = yaw; }
function updateDion(dt) {
  if (!dion.root.visible || !dion.model) return;
  const g = dion.root, m = dion.model;
  let moving = false;
  if (dion.mode === 'stalk') { updateStalk(dt); return; }
  if (dion.path.length) {
    const tgt = dion.path[0]; const dx = tgt.x - g.position.x, dz = tgt.z - g.position.z, d = Math.hypot(dx, dz);
    if (d < 0.05) { dion.path.shift(); if (!dion.path.length && dion.then) { const f = dion.then; dion.then = null; f(); } }
    else { g.position.x += dx / d * Math.min(d, dion.speed * dt); g.position.z += dz / d * Math.min(d, dion.speed * dt); dion.faceYaw = Math.atan2(dx, dz); moving = true; }
  }
  if (dion.faceYaw !== undefined) { let dy = dion.faceYaw - g.rotation.y; dy = Math.atan2(Math.sin(dy), Math.cos(dy)); g.rotation.y += dy * Math.min(1, dt * 7); }
  animPerson(m, dt, moving ? dion.speed : 0, dion.sitting);
  // Kopf
  const hg = m.userData.headG;
  if (!dion.headLock) {
    const d = dist2(P.x, P.z, g.position.x, g.position.z);
    const lim = dion.creepyHead ? Math.PI : 1.1;
    if (d < 5 || dion.creepyHead) {
      const ang = Math.atan2(P.x - g.position.x, P.z - g.position.z) - g.rotation.y;
      hg.rotation.y += (clamp(Math.atan2(Math.sin(ang), Math.cos(ang)), -lim, lim) - hg.rotation.y) * Math.min(1, dt * (dion.creepyHead ? 1.5 : 4));
    } else hg.rotation.y *= 0.95;
  }
  if (dion.mode !== 'work') return;
  // Arbeit
  if (!dion.task) {
    const o = orders.find(o => o.status === 'dion' && !o.void);
    const vo = orders.find(o => o.status === 'dion' && o.void); if (vo) vo.status = 'served';
    if (o) {
      const a = Object.values(APP).find(a => a.on && !a.state && a.dishes.includes(o.dish));
      if (a) { o.status = 'cooking'; dion.task = { o, a, phase: 'go' }; a.state = { order: o, t: -99, cook: 1, by: 'dion' }; dionTo(a.front.x, a.front.z, () => { dion.task.phase = 'cook'; a.state.t = 0; a.state.cook = (o.dish === 'Pizza' ? 8 : 6) * 0.9; dionFace(Math.PI); }); }
    } else if (dion.extraT7 > 0 && passPlates.length < 3 && day.served >= 1 + (2 - dion.extraT7) * 2) {
      dion.extraT7--; const a = APP.stove;
      if (!a.state) { const o = { id: nextOrderId++, dish: 'Suppe', t7: true, status: 'cooking' }; dion.task = { o, a, phase: 'go' }; a.state = { order: o, t: -99, cook: 1, by: 'dion' }; dionTo(a.front.x, a.front.z, () => { dion.task.phase = 'cook'; a.state.t = 0; a.state.cook = 6; dionFace(Math.PI); }); }
    } else if (!dion.path.length && dist2(g.position.x, g.position.z, DION_IDLE.x, DION_IDLE.z) > 0.1) dionTo(DION_IDLE.x, DION_IDLE.z, () => dionFace(0));
    else if (!dion.path.length) dionFace(0);
  } else {
    const tk = dion.task;
    if (tk.phase === 'cook' && tk.a.state && tk.a.state.t >= tk.a.state.cook) {
      tk.phase = 'carry'; clearAppDish(tk.a); tk.a.state = null; tk.a.prog.userData.set('');
      const carry = makeDish(tk.o.dish); carry.position.set(0, 1.0, 0.35); g.add(carry); tk.carry = carry;
      m.userData.armsFixed = true; m.userData.arms.forEach(a => a.rotation.x = -1.3);
      const spot = R.passSpots[Math.min(passPlates.length, 2)];
      dionTo(spot.x, -0.6, () => { tk.phase = 'place'; dionFace(0); });
    }
    if (tk.phase === 'place') {
      if (passPlates.length < 3) {
        g.remove(tk.carry); m.userData.armsFixed = false;
        addPassPlate(tk.o); dion.task = null;
        if (tk.o.t7) { say('DION', 'Tisch 7 ist fertig.'); }
      }
    }
  }
}

// ---------- Verfolgung (Finale) ----------
const NODES = [[0, 6.8], [-4.3, 6.8], [-4.3, 2.0], [-1.2, 2.3], [2.6, 2.3], [4.1, 1.2], [4.1, 6.8], [4.1, -0.7], [2.5, -1.6], [-1, -1.4], [-1.2, -4.3], [1.5, -4.3],
  [4.3, -4.0], [-4.2, -4.1], [-4.3, -1.0], [5.8, -4.0], [6.6, -2.8], [-4.4, 5.1], [-6.3, 5.3], [-6.6, 7.0], [5.7, 7.0], [8.6, 7.2], [11.2, 7.0], [8.6, 1.8], [5.8, 1.8]].map(([x, z]) => ({ x, z, e: [] }));
function buildGraph() {
  NODES.forEach(n => n.e = []);
  for (let i = 0; i < NODES.length; i++) for (let j = i + 1; j < NODES.length; j++) {
    const a = NODES[i], b = NODES[j], d = dist2(a.x, a.z, b.x, b.z);
    if (d < 9 && W.los(a.x, a.z, b.x, b.z)) { a.e.push([j, d]); b.e.push([i, d]); }
  }
}
function nearestNode(x, z) {
  let best = -1, bd = 1e9;
  NODES.forEach((n, i) => { const d = dist2(x, z, n.x, n.z); if (d < bd && W.los(x, z, n.x, n.z)) { bd = d; best = i; } });
  return best;
}
function findPath(a, b) {
  const D = NODES.map(() => 1e9), prev = NODES.map(() => -1), done = NODES.map(() => false); D[a] = 0;
  for (;;) {
    let u = -1; for (let i = 0; i < NODES.length; i++) if (!done[i] && (u < 0 || D[i] < D[u])) u = i;
    if (u < 0 || D[u] >= 1e9) break; if (u === b) break; done[u] = true;
    for (const [v, w] of NODES[u].e) if (D[u] + w < D[v]) { D[v] = D[u] + w; prev[v] = u; }
  }
  const p = []; for (let u = b; u >= 0; u = prev[u]) p.unshift(u);
  return p[0] === a ? p : [];
}
const stalk = { repath: 0, route: [], caughtCD: 0 };
function updateStalk(dt) {
  const g = dion.root, m = dion.model;
  stalk.caughtCD -= dt;
  const d = dist2(P.x, P.z, g.position.x, g.position.z);
  const see = W.los(g.position.x, g.position.z, P.x, P.z);
  let tx, tz;
  if (see) { tx = P.x; tz = P.z; stalk.route = []; }
  else {
    stalk.repath -= dt;
    if (stalk.repath <= 0 || !stalk.route.length) {
      stalk.repath = 0.5;
      const a = nearestNode(g.position.x, g.position.z), b = nearestNode(P.x, P.z);
      stalk.route = a >= 0 && b >= 0 ? findPath(a, b) : [];
    }
    while (stalk.route.length && dist2(g.position.x, g.position.z, NODES[stalk.route[0]].x, NODES[stalk.route[0]].z) < 0.3) stalk.route.shift();
    if (stalk.route.length) { tx = NODES[stalk.route[0]].x; tz = NODES[stalk.route[0]].z; } else { tx = P.x; tz = P.z; }
  }
  const sp = finale.calm ? 0 : see ? 2.2 : 1.7;
  const dx = tx - g.position.x, dz = tz - g.position.z, l = Math.hypot(dx, dz);
  if (l > 0.01) { g.position.x += dx / l * Math.min(l, sp * dt); g.position.z += dz / l * Math.min(l, sp * dt); g.rotation.y = Math.atan2(dx, dz); }
  animPerson(m, dt, sp);
  m.userData.headG.rotation.y = 0;
  m.userData.arms.forEach(a => a.rotation.x = -1.4);
  m.userData.armsFixed = true;
  fearTarget = 0.15 + clamp(1 - d / 9, 0, 1) * 0.85;
  Snd.heart(clamp(1 - d / 10, 0, 1));
  if (d < 0.75 && stalk.caughtCD <= 0 && !finale.calm) caught();
}
async function caught() {
  stalk.caughtCD = 5; P.lockMove = true;
  drawScare('dion');
  $('jump').classList.remove('hidden'); modal = 'jump'; Snd.scream(); redFlash();
  await new Promise(r => setTimeout(r, 1100));
  $('jump').classList.add('hidden'); $('fade').style.opacity = 1;
  placePlayer(-4.2, -4.1, -Math.PI / 2);
  let far = 0, fd = 0; NODES.forEach((n, i) => { const d = dist2(n.x, n.z, P.x, P.z); if (d > fd) { fd = d; far = i; } });
  dion.root.position.set(NODES[far].x, 0, NODES[far].z);
  modal = null; P.lockMove = false;
  await fade(0, 900);
  say(ME(), 'Was … war das? Ich muss es zu Ende bringen.');
}

// ---------- Jumpscares & Grusel-Ereignisse ----------
// ---------- Jumpscare: animiertes Monstergesicht ----------
const JS = 128;
function drawScare(style, t = 0.5, glitch = 0) {
  const cv = $('jumpImg'); if (cv.width !== JS) { cv.width = cv.height = JS; }
  const g = cv.getContext('2d');
  const R2 = (c, x, y, w, h) => { g.fillStyle = c; g.fillRect(Math.round(x), Math.round(y), Math.round(w), Math.round(h)); };
  // Hintergrund: fast schwarz mit roter Glut
  R2('#050000', 0, 0, JS, JS);
  const grd = g.createRadialGradient(64, 70, 10, 64, 70, 90); grd.addColorStop(0, '#3a0000'); grd.addColorStop(1, '#000'); g.fillStyle = grd; g.fillRect(0, 0, JS, JS);
  g.save();
  // Gesicht stürzt auf dich zu & zittert
  const sc = 0.82 + t * 0.55, jx = (Math.random() - 0.5) * 7 * (1 + t), jy = (Math.random() - 0.5) * 7 * (1 + t);
  g.translate(64 + jx, 66 + jy); g.rotate((Math.random() - 0.5) * 0.08 + Math.sin(t * 40) * 0.03); g.scale(sc, sc * (1 + t * 0.12)); g.translate(-64, -64);
  const open = Math.min(1, t * 1.6); // Mund öffnet sich
  if (style === 'faceless') {
    R2('#c8c0ae', 22, 6, 84, 116); R2('#b0a894', 22, 6, 6, 116); R2('#b0a894', 100, 6, 6, 116);
    R2('#120c08', 20, 0, 88, 12);
    // Mund reißt senkrecht auf – vom Kinn bis zur Stirn
    const h = 20 + open * 86, w = 10 + open * 34;
    R2('#000', 64 - w / 2, 118 - h, w, h); R2('#3a0000', 64 - w / 2 + 4, 122 - h, w - 8, h - 10);
    g.fillStyle = '#e8e0bc'; for (let y = 120 - h; y < 116; y += 6) { R2('#e8e0bc', 64 - w / 2, y, 5, 3); R2('#e8e0bc', 64 + w / 2 - 5, y + 3, 5, 3); }
    R2('#ff2a1a', 61, 124 - h + h * 0.35, 6, 6);
  } else if (style === 'mantel') {
    R2('#1a1612', 8, 0, 112, 30); R2('#0c0a08', 0, 26, 128, 8);
    R2('#4a443c', 22, 34, 84, 90);
    R2('#000', 30, 50, 24, 20); R2('#000', 74, 50, 24, 20);
    R2('#fff0c0', 40, 58, 4, 4); R2('#fff0c0', 84, 58, 4, 4);
    const mw = 60 + open * 20; R2('#000', 64 - mw / 2, 86, mw, 14 + open * 22);
    for (let x = 64 - mw / 2 + 2; x < 64 + mw / 2 - 4; x += 6) { R2('#d8d0b0', x, 86, 4, 6); R2('#d8d0b0', x + 3, 94 + open * 16, 4, 6); }
  } else { // Dion / Koch-Monster
    R2('#e8e4da', 28, 0, 72, 16); R2('#cfcabc', 22, 10, 84, 10); // dreckige Kochmütze
    R2('#a8a494', 20, 20, 88, 104); R2('#bdb8a8', 26, 22, 76, 100);
    // Risse & Adern
    g.fillStyle = 'rgba(30,0,10,.6)'; for (const [x, y, l, dx] of [[34, 28, 22, 1], [92, 30, 18, -1], [40, 100, 14, 1], [86, 96, 16, -1], [64, 22, 10, 0]]) for (let i = 0; i < l; i++) g.fillRect(x + Math.round(Math.sin(i * 1.7) * 2) + i * dx * 0.4, y + i, 2, 2);
    // riesige leere Augen
    const ey = 44;
    R2('#000', 30, ey, 26, 26); R2('#000', 72, ey, 26, 26); R2('#000', 33, ey - 3, 20, 3); R2('#000', 75, ey - 3, 20, 3);
    const px = Math.sin(t * 30) * 2; R2('#ff2a1a', 41 + px, ey + 10, 5, 5); R2('#ff2a1a', 83 + px, ey + 10, 5, 5); R2('#fff', 41 + px, ey + 10, 2, 2); R2('#fff', 83 + px, ey + 10, 2, 2);
    // schwarze Tränen laufen herunter
    const tr = 10 + t * 50; for (const [x, k] of [[34, 1], [50, 0.7], [76, 0.9], [93, 1.2]]) R2('#0a0000', x, ey + 26, 3, tr * k);
    // Mund reißt bis zu den Ohren auf
    const mh = 8 + open * 34, mw = 70 + open * 18;
    R2('#000', 64 - mw / 2, 88, mw, mh); R2('#2a0000', 64 - mw / 2 + 6, 92, mw - 12, mh - 6);
    R2('#000', 64 - mw / 2 - 6, 84, 8, 6); R2('#000', 64 + mw / 2 - 2, 84, 8, 6);
    for (let x = 64 - mw / 2 + 2; x < 64 + mw / 2 - 3; x += 5) { R2('#e8dfb4', x, 88, 3, 6 + (x % 3)); R2('#e8dfb4', x + 2, 88 + mh - 7, 3, 7); }
    R2('#8a0000', 50, 88 + mh, 3, 10 + t * 20); R2('#8a0000', 79, 88 + mh, 3, 6 + t * 26);
  }
  g.restore();
  // Störbild: verschobene Streifen, Rauschen, Scanlines
  const img = g.getImageData(0, 0, JS, JS);
  for (let k = 0; k < 3 + glitch * 8; k++) {
    const y = Math.random() * JS | 0, hh = 1 + Math.random() * 6 | 0, sh = ((Math.random() - 0.5) * 30 * (0.4 + glitch)) | 0;
    for (let yy = y; yy < Math.min(JS, y + hh); yy++) { const row = img.data.slice(yy * JS * 4, (yy + 1) * JS * 4); for (let x = 0; x < JS; x++) { const sx = (x - sh + JS) % JS; for (let c = 0; c < 4; c++) img.data[(yy * JS + x) * 4 + c] = row[sx * 4 + c]; } }
  }
  for (let i = 0; i < img.data.length; i += 4) { const n = (Math.random() - 0.5) * 50; img.data[i] += n + 10; img.data[i + 1] += n * 0.6; img.data[i + 2] += n * 0.6; if (((i / 4 / JS) | 0) % 2) { img.data[i] *= 0.8; img.data[i + 1] *= 0.75; img.data[i + 2] *= 0.75; } }
  g.putImageData(img, 0, 0);
}
let scaring = false;
async function jumpscare(style = 'dion', ms = 700) {
  if (modal || scaring || mode !== 'play') return;
  scaring = true; modal = 'jump'; lastScare = GT;
  const el = $('jump'), cv = $('jumpImg');
  // 1) kurzer Moment absoluter Schwärze und Stille
  drawScare(style, 0, 0); cv.style.opacity = 0; el.classList.remove('hidden'); el.style.background = '#000'; Snd.duck(0.5, 0.01);
  await new Promise(r => setTimeout(r, 90 + Math.random() * 120));
  // 2) KNALL
  cv.style.opacity = 1; Snd.unduck(); Snd.sub(); Snd.scream2(); redFlash(); fear = 1; shakeCam(0.6, 0.9); glitchFx(1);
  const dur = Math.max(ms, 650), t0 = performance.now();
  await new Promise(res => {
    const f = () => {
      const k = (performance.now() - t0) / dur;
      if (k >= 1) return res();
      const blink = Math.random() < 0.07; // einzelne Schwarz-/Weißbilder
      el.style.background = blink ? (Math.random() < 0.5 ? '#fff' : '#000') : '#000';
      cv.style.opacity = blink ? 0.15 : 1; cv.style.filter = `contrast(${1.4 + k}) saturate(${1.2 + k}) ${Math.random() < 0.12 ? 'invert(1)' : ''}`;
      drawScare(style, k, k > 0.7 ? 1 : 0.3);
      requestAnimationFrame(f);
    };
    f();
  });
  // 3) harter Schnitt ins Schwarze, dann zurück – Herz rast
  cv.style.opacity = 0; await new Promise(r => setTimeout(r, 140));
  el.classList.add('hidden'); cv.style.opacity = 1; cv.style.filter = ''; if (modal === 'jump') modal = null; scaring = false;
  Snd.heart(0.8); setTimeout(() => Snd.heart(0), 4000);
  fearTarget = Math.max(fearTarget, 0.35);
}
// Schattengestalt, die kurz irgendwo steht und verschwindet, wenn man hinschaut
const shade = makePerson({ skin: '#0d0d0d', hair: '#000', shirt: '#080808', pants: '#040404', face: 'dark', hat: 'chef' });
shade.visible = false; scene.add(shade); monsterize(shade);
const peekS = { t: 0, seen: 0 };
function peek() {
  const fx = -Math.sin(P.yaw), fz = -Math.cos(P.yaw);
  const c = NODES.filter(n => { const dx = n.x - P.x, dz = n.z - P.z, d = Math.hypot(dx, dz); return d > 4 && d < 10 && (dx * fx + dz * fz) / d > 0.55 && W.los(P.x, P.z, n.x, n.z); });
  if (!c.length) return false;
  const n = pick(c); shade.position.set(n.x, 0, n.z); shade.visible = true; peekS.t = 4; peekS.seen = 0;
  Snd.whisper(); return true;
}
function updateShade(dt) {
  if (!shade.visible) return;
  shade.rotation.y = Math.atan2(P.x - shade.position.x, P.z - shade.position.z);
  peekS.t -= dt;
  const dx = shade.position.x - P.x, dz = shade.position.z - P.z, d = Math.hypot(dx, dz);
  if ((dx * -Math.sin(P.yaw) + dz * -Math.cos(P.yaw)) / d > 0.96) peekS.seen += dt;
  if (peekS.seen > 0.35 || peekS.t <= 0 || d < 2.5) {
    shade.visible = false;
    if (peekS.seen > 0.35 || d < 2.5) { Snd.sting(); fearTarget = Math.max(fearTarget, 0.45); setTimeout(() => fearTarget = Math.min(fearTarget, baseFear()), 1500); }
  }
}
const baseFear = () => LV() >= 4 && LV() < 9 ? (LV() - 3) * 0.03 : 0;
async function blackoutScare() {
  if (!power || flashOn) return;
  power = false; Snd.switchOff(); fearTarget = 0.5;
  await sleep(1.4);
  const sx = P.x - Math.sin(P.yaw) * 1.3, sz = P.z - Math.cos(P.yaw) * 1.3;
  const show = W.los(P.x, P.z, sx, sz);
  if (show) { shade.position.set(sx, 0, sz); shade.rotation.y = Math.atan2(P.x - sx, P.z - sz); shade.visible = true; peekS.t = 0.5; peekS.seen = -99; }
  power = true; Snd.buzz(); if (show) { Snd.sting(); shakeCam(0.4, 0.6); }
  await sleep(0.5); shade.visible = false; fearTarget = baseFear();
}
async function windowFace(x) {
  const f = makePerson({ skin: '#c8c0b0', hair: '#111', shirt: '#222', pants: '#111', face: 'blank' });
  f.position.set(x, 0, 8.7); f.rotation.y = Math.PI; scene.add(f); ghosts.push(f);
  Snd.knock(); await sleep(0.4); Snd.sting(); fearTarget = 0.35;
  await sleep(1.8); f.visible = false; fearTarget = 0;
}
// ---------- Weitere Horror-Events ----------
const H = { freezeT: 0, ring: 0, ringT: 0, sink: false, sinkT: 0, prints: [], printQ: [], printT: 0, t7: null, writing: null };
const camFwd = () => [-Math.sin(P.yaw), -Math.cos(P.yaw)];
function inView(x, z, cos = 0.5) { const [fx, fz] = camFwd(), dx = x - P.x, dz = z - P.z, d = Math.hypot(dx, dz) || 1; return (dx * fx + dz * fz) / d > cos; }
const seatedPeople = () => { const l = []; custs.forEach(c => { if (c.sitting && c.state !== 'leave') { l.push([c, c]); if (c.m && c.m.sitting) l.push([c.m, c]); } }); return l; };
// Tür geht auf, Glocke bimmelt – niemand kommt rein
function doorGhost() {
  doorS.ghostT = 3.2; setTimeout(() => { Snd.step(true); }, 900); setTimeout(() => Snd.step(true), 1400);
  setTimeout(() => { if (dist2(P.x, P.z, 0, 7) < 8) say(ME(), pick(['Hallo? … Kommen Sie rein?', 'Da ist niemand.', 'Der Wind … bestimmt nur der Wind.'])); }, 2200);
  return true;
}
// Alle Gäste erstarren und starren dich an
function freezeGuests() {
  if (seatedPeople().length < 2) return false;
  H.freezeT = 4.5; Snd.hum(0); fearTarget = Math.max(fearTarget, 0.55); Snd.drone(0.7);
  setTimeout(() => { Snd.whisper(); say('ALLE GÄSTE', pick(['Tisch sieben ist frei.', 'Er kocht noch.', 'Wir warten auf ihn.'])); }, 1600);
  setTimeout(() => { fearTarget = baseFear(); }, 4600);
  return true;
}
// Ein Gast hinter dir dreht den Kopf ganz nach hinten
function headTurn() {
  const c = seatedPeople().filter(([w]) => { const g = w.g, d = dist2(P.x, P.z, g.position.x, g.position.z); if (d > 6 || d < 1.2) return false;
    const fx = Math.sin(g.rotation.y), fz = Math.cos(g.rotation.y), dx = P.x - g.position.x, dz = P.z - g.position.z; return (fx * dx + fz * dz) / d < -0.2; });
  if (!c.length) return false;
  const [w] = pick(c); w.turnT = 6; Snd.creak(); setTimeout(() => Snd.creak(), 700);
  return true;
}
// Telefon klingelt
const PHONE_LINES = ['(Rauschen) … ist Tisch sieben noch frei? …', '… ist Dion schon in der Küche? … (Rauschen)', 'Restaurant Sonne? … Wir reservieren. Für den 14. März. 1998.', '(Atmen) … … …', '… du stehst an seinem Platz. …', 'Hier ist … Karl. … Geh nicht in den Kühlraum. … (Klick)'];
function phoneRing() { if (H.ring > 0) return false; H.ring = 9; H.ringT = 0; return true; }
W.addIA(R.wallPhone, () => H.ring > 0 ? 'Telefon abnehmen' : '!Telefon', () => {
  if (H.ring <= 0) return;
  H.ring = 0; Snd.click(); Snd.radio(2.5);
  say('TELEFON', LV() <= 3 ? '(nur Rauschen) … … (aufgelegt)' : pick(PHONE_LINES), 4);
  if (LV() >= 6) setTimeout(() => { Snd.whisper(); fearTarget = Math.max(fearTarget, 0.4); setTimeout(() => fearTarget = baseFear(), 2500); }, 3500);
});
// Flasche fällt an der Bar runter
function bottleFall() {
  Snd.glass(); addSpill(rand(-4.6, -2.3), 0.8);
  setTimeout(() => say(ME(), dist2(P.x, P.z, -3.3, 0.8) < 5 ? pick(['Die Flasche ist einfach … runtergefallen?', 'Ich hab sie nicht mal angefasst.']) : 'Das klang wie Glas … an der Bar.'), 900);
  return true;
}
// Wasserhahn dreht sich von selbst auf
function faucetOn() { if (H.sink) return false; H.sink = true; H.sinkT = 0; R.sinkStream.visible = true; setTimeout(() => say(ME(), 'Läuft da … Wasser? In der Küche?'), 1500); return true; }
// Radio geht von selbst an
function radioGhost() {
  Snd.radio(3.5);
  say('RADIO', pick(['… wird weiterhin der 19-jährige Koch Dion K. vermisst …', '… zuletzt gesehen im Restaurant Sonne, am Abend des 14. März 1998 …', '… die Polizei bittet um Hinweise. Er trug eine weiße Kochjacke …']), 4.5);
  return true;
}
// Schrift am Fenster
function windowWriting() {
  if (H.writing) return false;
  const c = document.createElement('canvas'); c.width = 128; c.height = 64; const g = c.getContext('2d');
  g.fillStyle = 'rgba(232,236,239,0.85)';
  const txt = pick(['TISCH 7', 'ER IST HIER', 'HILF MIR', 'KÜHLRAUM']);
  let fs = 26; g.font = `bold ${fs}px monospace`; while (g.measureText(txt).width > 118 && fs > 10) { fs--; g.font = `bold ${fs}px monospace`; }
  const tw = g.measureText(txt).width, x0 = (128 - tw) / 2;
  [...txt].forEach((ch, i) => { g.save(); g.translate(x0 + i * tw / txt.length, 36 + Math.sin(i * 1.7) * 3); g.rotate(Math.sin(i * 2.3) * 0.12); g.fillText(ch, 0, 0); g.restore(); });
  for (let i = 0; i < 7; i++) { const x = x0 + Math.random() * tw; g.fillRect(x, 36 + Math.random() * 4, 1.5, 6 + Math.random() * 16); }
  const t = new THREE.CanvasTexture(c); t.magFilter = THREE.NearestFilter; t.colorSpace = THREE.SRGBColorSpace;
  const m = new THREE.Mesh(new THREE.PlaneGeometry(1.6, 0.8), new THREE.MeshBasicMaterial({ map: t, transparent: true, opacity: 0, depthWrite: false }));
  const x = pick([-3.2, 3.2]); m.position.set(x, 1.6, 7.86); m.rotation.y = Math.PI; scene.add(m);
  H.writing = { m, t: 0 };
  return true;
}
// Nasse Fußspuren vom Kühlraum bis zu Tisch 7
function footprints() {
  if (H.printQ.length || H.prints.length) return false;
  const pts = [[5.2, -4.0], [4.1, -2.6], [4.1, 0.3], [2.6, 2.4], [0.8, 4.6], [0, 5.5]];
  let side = 1;
  for (let i = 0; i < pts.length - 1; i++) {
    const [ax, az] = pts[i], [bx, bz] = pts[i + 1], d = Math.hypot(bx - ax, bz - az), n = Math.floor(d / 0.42), nx = -(bz - az) / d, nz = (bx - ax) / d, yaw = Math.atan2(bx - ax, bz - az);
    for (let k = 0; k < n; k++) { const t = k / n; H.printQ.push([ax + (bx - ax) * t + nx * 0.1 * side, az + (bz - az) * t + nz * 0.1 * side, yaw]); side = -side; }
  }
  H.printT = 0; return true;
}
const printM = new THREE.MeshBasicMaterial({ color: '#101814', transparent: true, opacity: 0.75, depthWrite: false });
// Blasser Gast an Tisch 7, den es nicht gibt
function table7Ghost() {
  if (H.t7 || R.table7.visible || inView(0, 5.9, 0.2) || dist2(P.x, P.z, 0, 5.9) < 3) return false;
  const g = makePerson({ skin: '#b8b8b0', hair: '#2a2a2a', hairStyle: 'short', shirt: '#d8d8d0', pants: '#1a1a1a', face: 'blank', apron: true, hat: 'chef' });
  g.position.set(0, 0, 6.67); g.rotation.y = Math.PI; animPerson(g, 0, 0, true); scene.add(g);
  R.table7.visible = true; H.t7 = { g, t: 0, look: 0 };
  return true;
}
function endT7(scare) {
  const s = H.t7; if (!s) return; scene.remove(s.g); H.t7 = null;
  if (!finale.active) R.table7.visible = false;
  if (scare) { flicker(null, 0.8); Snd.sting(); fearTarget = Math.max(fearTarget, 0.5); setTimeout(() => fearTarget = baseFear(), 2000); }
}
function updateHorror(dt) {
  if (H.freezeT > 0) H.freezeT -= dt;
  if (H.ring > 0) { H.ringT -= dt; if (H.ringT <= 0) { H.ringT = 1.7; H.ring--; Snd.ring(); } R.handset.rotation.z = Math.sin(GT * 60) * 0.08 * (H.ringT > 1.1 ? 1 : 0); } else R.handset.rotation.z = 0;
  if (H.sink) { H.sinkT -= dt; if (H.sinkT <= 0) { H.sinkT = 1.0; if (dist2(P.x, P.z, 3, -5.6) < 10) Snd.water(); } }
  if (H.printQ.length) { H.printT -= dt; if (H.printT <= 0) { H.printT = 0.38; const [x, z, yaw] = H.printQ.shift();
      const m = new THREE.Mesh(new THREE.PlaneGeometry(0.11, 0.26), printM); m.rotation.x = -Math.PI / 2; m.rotation.z = -yaw; m.position.set(x, 0.013, z); scene.add(m); H.prints.push(m);
      if (dist2(P.x, P.z, x, z) < 5.5) Snd.step(true);
      if (!H.printQ.length) { setTimeout(() => say(ME(), 'Nasse Fußspuren … vom Kühlraum … bis zu … Tisch 7?'), 600); H.printFade = 25; } } }
  if (H.printFade > 0) { H.printFade -= dt; if (H.printFade <= 0) { H.prints.forEach(m => scene.remove(m)); H.prints = []; } }
  if (H.writing) { const w = H.writing; w.t += dt; w.m.material.opacity = w.t < 5 ? w.t / 5 * 0.8 : w.t < 18 ? 0.8 : Math.max(0, 0.8 - (w.t - 18) / 4); if (w.t > 22) { scene.remove(w.m); H.writing = null; } }
  if (H.t7) {
    const s = H.t7; s.t += dt;
    const d2 = dist2(P.x, P.z, 0, 6.6);
    if (inView(0, 6.2, 0.93) && d2 < 5.5) s.look += dt; 
    s.g.userData.headG.rotation.y = clamp(Math.atan2(P.x, P.z - 6.67) - Math.PI, -1.2, 1.2) * 0 + Math.sin(GT) * 0.05;
    if (d2 < 2.1 || s.look > 0.9) endT7(true); else if (s.t > 16) endT7(false);
  }
}
function resetHorror() {
  resetPsycho();
  if (BH.on) endBehind(); closeF.visible = false; stalker.visible = false; lastScare = -99; scareT = rand(12, 75);
  H.freezeT = 0; H.ring = 0; H.sink = false; R.sinkStream.visible = false;
  H.prints.forEach(m => scene.remove(m)); H.prints = []; H.printQ = []; H.printFade = 0;
  if (H.writing) { scene.remove(H.writing.m); H.writing = null; }
  if (H.t7) { scene.remove(H.t7.g); H.t7 = null; }
  doorS.ghostT = 0;
}

// ======== Neue Schreckmomente: kommen unerwartet ========
const stalker = makePerson({ skin: '#d8d4c8', hair: '#050505', shirt: '#0a0a0a', pants: '#050505', face: 'blank', hat: 'chef' });
stalker.visible = false; scene.add(stalker); monsterize(stalker);
const closeF = makePerson({ skin: '#cfc8b8', hair: '#050505', shirt: '#111', pants: '#050505', face: 'dark' });
closeF.visible = false; scene.add(closeF); monsterize(closeF);
const BH = { on: false, t: 0, ang: 0, seen: 0 };
let lastScare = -99; // GT des letzten Schrecks
const scareOk = (gap = 20) => !finale.active && !modal && !scaring && mode === 'play' && GT - lastScare > gap && !P.lockMove;
// Jemand steht direkt hinter dir – folgt dir, bis du dich schnell umdrehst
function behindYou() {
  if (BH.on) return false;
  BH.on = true; BH.t = 0; BH.seen = 0; BH.ang = P.yaw; stalker.visible = false; Snd.heart(0.7); fearTarget = Math.max(fearTarget, 0.3);
  setTimeout(() => { if (BH.on) Snd.whisper(); }, 1800);
  lastScare = GT; return true;
}
function updateBehind(dt) {
  if (!BH.on) return;
  BH.t += dt;
  // folgt langsam: wer sich schnell umdreht, sieht ihn
  let d = P.yaw - BH.ang; d = Math.atan2(Math.sin(d), Math.cos(d)); BH.ang += Math.sign(d) * Math.min(Math.abs(d), dt * 1.3); // max. 1,3 rad/s
  const bx = P.x + Math.sin(BH.ang) * 1.05, bz = P.z + Math.cos(BH.ang) * 1.05;
  const okPos = W.los(P.x, P.z, bx, bz);
  stalker.visible = okPos; stalker.position.set(bx, 0, bz); stalker.rotation.y = Math.atan2(P.x - bx, P.z - bz);
  if (okPos && inView(bx, bz, 0.82)) {
    BH.seen += dt;
    if (BH.seen > 0.05 && !BH.hit) { BH.hit = true; glitchFx(1); Snd.sting(); Snd.scream2(); redFlash(); fear = 1; shakeCam(0.7, 1); fearTarget = 0.7; setTimeout(() => endBehind(), 320); }
  }
  if (BH.t > 7 && !BH.hit) { Snd.whisper(); say('???', pick([`${NAME()} …`, 'Ich bin direkt hinter dir.', 'Nicht umdrehen.']), 1.8); endBehind(); }
}
function endBehind() { BH.on = false; BH.hit = false; stalker.visible = false; setFace(stalker, 'monster'); Snd.heart(0); setTimeout(() => { fearTarget = baseFear(); }, 1200); }
// Licht aus – wenn es wieder angeht, steht jemand direkt vor dir
async function closeFace() {
  if (!power || flashOn) return false;
  const fx = -Math.sin(P.yaw), fz = -Math.cos(P.yaw), x = P.x + fx * 0.75, z = P.z + fz * 0.75;
  if (!W.los(P.x, P.z, x, z)) return false;
  lastScare = GT;
  power = false; Snd.switchOff(); Snd.duck(3, 0.04); await sleep(rand(0.9, 2.2));
  closeF.position.set(x, 0, z); closeF.rotation.y = Math.atan2(P.x - x, P.z - z); closeF.visible = true;
  power = true; Snd.unduck(); Snd.buzz(); Snd.scream2(); fear = 1; fearTarget = 0.8; redFlash(); shakeCam(0.6, 1); glitchFx(1);
  await sleep(0.32); closeF.visible = false; flicker(null, 1.0);
  await sleep(1.5); fearTarget = baseFear(); return true;
}
// Licht flackert – bei jedem Aufleuchten steht es näher. Beim letzten Mal ist es da.
async function approachScare() {
  if (!power || flashOn) return false;
  const [fx, fz] = camFwd();
  let far = 0; for (let d = 7; d >= 3; d -= 0.5) if (W.los(P.x, P.z, P.x + fx * d, P.z + fz * d)) { far = d; break; }
  if (!far) return false;
  lastScare = GT; P.lockMove = true; Snd.music(false); Snd.hum(0); fearTarget = 0.6; Snd.growl();
  const steps = [far, far * 0.62, far * 0.36, 0.7];
  for (let i = 0; i < steps.length; i++) {
    power = false; Snd.switchOff(); closeF.visible = false;
    await sleep(i === 0 ? 0.9 : rand(0.45, 0.8));
    const d = steps[i], x = P.x + fx * d, z = P.z + fz * d;
    closeF.position.set(x, 0, z); closeF.rotation.y = Math.atan2(P.x - x, P.z - z); closeF.visible = true;
    if (i === steps.length - 1) { power = true; P.lockMove = false; closeF.visible = false; jumpscare('dion', 900); return true; }
    power = true; Snd.buzz(); snd3(x, z, () => Snd.step(false)); fear = 0.5 + i * 0.2; shakeCam(0.15, 0.2 + i * 0.15); glitchFx(0.25 + i * 0.15);
    await sleep(rand(0.35, 0.6));
  }
}
// Atmen direkt hinter dir – dreh dich um, und es ist da
async function breathScare() {
  lastScare = GT; Snd.music(false); fearTarget = 0.45; Snd.breath();
  await sleep(rand(2.5, 4));
  return behindYou();
}
// Alles wird totenstill … dann ein Knall
async function silenceScare() {
  lastScare = GT;
  const hadMusic = musicJuke; if (musicJuke) Snd.music(false); Snd.drone(0); Snd.hum(0);
  LIGHTS.forEach(l => { if (l.group !== 'street') l.flick = 0; });
  fearTarget = 0.35; dreadHold = GT + 7; await sleep(rand(3, 6));
  Snd.slam(); glitchFx(0.7); flicker(null, 1.6); fear = 0.9; fearTarget = 0.6; shakeCam(0.5, 0.8);
  if (Math.random() < 0.6) setTimeout(() => peek(), 300);
  await sleep(2); if (hadMusic && musicJuke) Snd.music(true, 0.06); fearTarget = baseFear(); return true;
}
// Das HUD spielt verrückt
function hudGlitch() {
  lastScare = GT; glitchFx(0.9);
  const m = $('money'), old = m.textContent; m.textContent = pick(['HILF MIR', '14.03.1998', 'ER SIEHT DICH', 'TISCH 7']); m.style.color = '#ff5a4a';
  addObj('ghost', pick(['Dreh dich nicht um', 'Geh in den Kühlraum', 'Lauf', 'Er ist schon da']));
  Snd.radio(0.6); fear = 0.6;
  setTimeout(() => { m.style.color = ''; updateMoney(); objs = objs.filter(o => o.id !== 'ghost'); renderObjs(); }, rand(1400, 2600));
  return true;
}
// Unbekannte Nummer: „Dreh dich nicht um.“
async function phoneWarn() {
  lastScare = GT;
  await showPhone('Unbekannt', [pick(['Dreh dich nicht um.', 'Ich steh hinter dir.', `${NAME()}, schau nicht nach hinten.`, 'Er ist wieder in der Küche.'])]);
  await sleep(0.6); behindYou(); return true;
}
// Ein Gast warnt dich – mit dunklem Gesicht
function guestWarn(c) {
  const w = c || pick(custs.filter(c => c.sitting && c.kind === 'normal')); if (!w) return false;
  lastScare = GT;
  setFace(w.g, 'dark'); Snd.sting(); fear = 0.7; fearTarget = 0.5;
  w.sayLine(pick([`${NAME()} … er steht direkt hinter dir.`, 'Warum schaust du nicht hinter dich?', 'Er hat Hunger.', 'Du bist der Nächste.']));
  setTimeout(() => { setFace(w.g, w.faceStyle || 'normal'); behindYou(); }, 1800);
  return true;
}
// Gesicht in der Durchreiche
function passFace() {
  lastScare = GT;
  shade.position.set(1.2, 0, -0.55); shade.rotation.y = 0; shade.visible = true; peekS.t = 0.6; peekS.seen = -99;
  Snd.sting(); fear = 0.7; setTimeout(() => { shade.visible = false; }, 600); return true;
}
// Zufällige Schrecks bei normalen Handlungen (kommen unerwartet)
function actScare(kind) {
  const lv = LV(); if (lv < 3 || lv > 8) return;
  if (kind === 'till' ? (finale.active || GT - lastScare < 28) : !scareOk(28)) return;
  const ch = { pass: 0.08, serve: 0.07, till: 0.09, kitchen: 0.09, fridge: 0.1 }[kind] * (1 + (lv - 3) * 0.4);
  if (Math.random() > ch) return;
  if (kind === 'pass') passFace();
  else if (kind === 'serve') { if (lv >= 5) guestWarn(); else behindYou(); }
  else if (kind === 'kitchen') { if (lv >= 5) closeFace(); else silenceScare(); }
  else if (kind === 'till' && TS) { TS.haunt = true; lastScare = GT; }
}

let scareT = 45, prevPZ = 5;
function nextGap() {
  const lv = LV();
  if (lv <= 3) return rand(40, 90);
  const base = rand(14, 40) / (1 + (lv - 4) * 0.25);
  const r = Math.random();
  if (r < 0.2) return rand(4, 9);       // schnell hintereinander – völlig unerwartet
  if (r > 0.85) return base * rand(1.8, 2.6); // trügerische Ruhe
  return base;
}
function updateScares(dt) {
  updateShade(dt); updateHorror(dt); updateBehind(dt);
  for (const m of [shade, stalker, closeF]) if (m.visible) twitch(m, GT);
  if (dion.model && dion.look === 'dark' && dion.root.visible) twitch(dion.model, GT);
  if (finale.active || LV() < 2 || LV() > 8 || modal) return;
  scareT -= dt; if (scareT > 0) return;
  scareT = nextGap();
  if (!scareOk(4)) return;
  if (LV() === 2) { const r = Math.random(); if (r < 0.35) Snd.knock(); else if (r < 0.6) Snd.whisper(); else if (r < 0.8) peek(); else hudGlitch(); return; }
  if (LV() === 3) { // leise Vorboten, ab und zu schon was Echtes
    const e = pick([doorGhost, phoneRing, () => { Snd.knock(); return true; }, hudGlitch, () => peek()]);
    if (!e()) Snd.knock(); lastScare = GT; return;
  }
  lastScare = GT;
  const opts = ['peek', 'knock', 'whisper', 'door', 'phone', 'bottle', 'turn', 'behind', 'hud', 'breath'];
  if (LV() >= 5) opts.push('steps', 'peek', 'faucet', 'prints', 'radio', 'writing', 'behind', 'phonewarn', 'close', 'silence');
  if (LV() >= 5) opts.push('approach', 'breath');
  if (LV() >= 6) opts.push('jump', 'freeze', 't7', 't7', 'guest', 'close', 'behind', 'approach');
  if (LV() >= 7) opts.push('blackout', 'blackout', 'silence', 'close', 'approach');
  const e = pick(opts);
  const EV = { door: doorGhost, phone: phoneRing, bottle: bottleFall, turn: headTurn, faucet: faucetOn, prints: footprints, radio: radioGhost, writing: windowWriting, freeze: freezeGuests, t7: table7Ghost,
    behind: behindYou, hud: hudGlitch, approach: approachScare, breath: breathScare, phonewarn: phoneWarn, close: closeFace, silence: silenceScare, guest: () => guestWarn() };
  if (EV[e]) { const res = EV[e](); if (res === false) { if (!peek()) Snd.whisper(); } return; }
  if (e === 'peek') { if (!peek()) Snd.whisper(); }
  else if (e === 'knock') { Snd.knock(); if (Math.random() < 0.4) say(ME(), pick(['Das kam aus dem Kühlraum …', 'Hallo? Ist da jemand?'])); }
  else if (e === 'whisper') Snd.whisper();
  else if (e === 'steps') { for (let i = 0; i < 5; i++) setTimeout(() => Snd.step(true), i * 430); setTimeout(() => { if (Math.random() < 0.5) say(ME(), 'Da ist doch jemand hinter mir …'); else behindYou(); }, 2300); }
  else if (e === 'jump') jumpscare(pick(['dion', 'faceless']), 450);
  else if (e === 'blackout') blackoutScare();
}

// =====================================================================
//  PSYCHO-HORROR: Raumklang, Beobachter, unbemerkte Veränderungen,
//  versteckte Geheimnisse, VHS-Einblendung
// =====================================================================
// Geräusch an einer Stelle im Raum (Richtung + Entfernung, gedämpft hinter Wänden)
function snd3(x, z, fn, muffle) {
  const dx = x - P.x, dz = z - P.z, d = Math.hypot(dx, dz) || 1;
  const pan = (dx * Math.cos(P.yaw) - dz * Math.sin(P.yaw)) / d;
  Snd.at(pan * 0.95, d, muffle === undefined ? !W.los(P.x, P.z, x, z) : muffle, fn);
}
// Orte, an denen niemand sein sollte
const AMB_SPOTS = [[6.0, -5.4], [-7.0, 6.6], [10.4, 5.0], [-1.0, -5.6], [0, 10.6], [-4.6, -4.6], [11.2, 7.0], [-6.4, 5.2]];
let ambT = 25, dreadSent = -1, dreadTick = 0, dreadHold = 0;
function updateAmbience(dt) {
  const dv = mode === 'menu' ? 0.35 : mode === 'play' && !finale.calm ? (finale.active ? 0.9 : clamp((LV() - 1) / 7, 0, 1) * 0.9 + fear * 0.3) : 0;
  const dvv = GT < dreadHold && mode === 'play' ? 0 : dv;
  dreadTick -= dt; if (dreadTick <= 0 || Math.abs(dvv - dreadSent) > 0.03) { dreadTick = 1; dreadSent = dvv; Snd.dread(dvv); }
  if (mode !== 'play' || modal || finale.calm || S.day < 2) return;
  ambT -= dt; if (ambT > 0) return;
  const lv = LV();
  ambT = rand(10, 26) / (1 + lv * 0.12);
  const spots = AMB_SPOTS.filter(([x, z]) => dist2(x, z, P.x, P.z) > 4.5 && (x < 7.5 || S.anbau));
  if (!spots.length) return;
  const [x, z] = pick(spots);
  const opts = ['drip', 'creak', 'pipe'];
  if (lv >= 2) opts.push('steps', 'knock', 'scrape');
  if (lv >= 4) opts.push('whisper', 'voices', 'steps', 'upstairs');
  if (lv >= 5) opts.push('lullaby', 'hum', 'name', 'voices', 'upstairs');
  if (lv >= 6) opts.push('scrape', 'name', 'breathe');
  const e = pick(opts);
  if (e === 'steps') { // Schritte, die sich nähern – und dann aufhören
    const n = 4 + Math.floor(Math.random() * 4);
    for (let i = 0; i < n; i++) setTimeout(() => { if (mode !== 'play' || modal) return; const k = i / n * 0.55; snd3(x + (P.x - x) * k, z + (P.z - z) * k, () => Snd.step(false)); }, i * rand(420, 560));
  } else if (e === 'upstairs') { // Schritte über dir – oben wohnt niemand
    for (let i = 0; i < 6; i++) setTimeout(() => { if (mode === 'play' && !modal) Snd.at(Math.sin(i * 0.7) * 0.6, 3, true, () => Snd.step(false)); }, i * 600);
    if (Math.random() < 0.3) setTimeout(() => { if ($('sub').classList.contains('hidden')) say(ME(), pick(['Oben … ist doch gar keiner.', 'Wer läuft da oben rum?']), 2.4); }, 4200);
  } else if (e === 'name') { // Jemand flüstert deinen Namen
    snd3(x, z, () => Snd.whisper());
    if ($('sub').classList.contains('hidden')) setTimeout(() => { if (mode === 'play' && !modal && $('sub').classList.contains('hidden')) say('', '… ' + NAME().toLowerCase() + ' …', 1.4); }, 400);
  } else if (e === 'hum') { // Dion summt im Kühlraum – obwohl er in der Küche steht
    snd3(6.0, -5.4, () => Snd.hum2(), true);
  } else if (e === 'breathe') Snd.at(rand(-0.3, 0.3), 0.6, false, () => Snd.breath());
  else snd3(x, z, () => ({ drip: () => { Snd.drip(); setTimeout(() => snd3(x, z, () => Snd.drip()), 700); }, creak: Snd.creak, pipe: Snd.pipe, knock: Snd.knock, scrape: Snd.scrape, whisper: Snd.whisper, voices: Snd.voices, lullaby: Snd.lullaby })[e]());
}

// ---- Beobachter: Gestalten im Hintergrund, die verschwinden, sobald man genauer hinsieht ----
const watchers = {
  shadow: makePerson({ skin: '#070707', hair: '#000', shirt: '#050505', pants: '#030303', face: 'blank', scale: 1.08 }),
  dion: makePerson({ skin: '#cfc6b4', hair: '#1a120c', shirt: '#e9e9df', apron: true, hat: 'chef', face: 'smile' }),
  guest: makePerson({ skin: '#bcb4a4', hair: '#2a2420', shirt: '#3a3f46', pants: '#22252a', face: 'blank' }),
};
Object.values(watchers).forEach(m => { m.visible = false; scene.add(m); });
watchers.dion.userData.headG.rotation.z = 0.35;
// Leuchtende Augen: im Dunkeln sieht man nur zwei helle Punkte
[['shadow', '#f4f0dc'], ['guest', '#d8d0c0']].forEach(([k, col]) => { const em = new THREE.MeshBasicMaterial({ color: col, fog: false });
  [-0.065, 0.065].forEach(x => { const e = new THREE.Mesh(new THREE.BoxGeometry(0.045, 0.025, 0.01), em); e.position.set(x, 0.17, 0.162); watchers[k].userData.headG.add(e); }); });
const GLASS_SPOTS = [[-2.6, 9.05]];
const WT = { on: false, m: null, seenT: 0, wasSeen: false, creeps: 0, life: 0, glass: false, timer: 60, flashT: 0 };
function hideWatcher() { if (WT.m) WT.m.visible = false; WT.on = false; WT.m = null; }
function watcherSeen(m) {
  const p = m.position; return inView(p.x, p.z, 0.8) && (WT.glass || W.los(P.x, P.z, p.x, p.z));
}
function spawnWatcher(kind) {
  const lv = LV();
  const pool = [];
  NODES.forEach(n => { if (!S.anbau && n.x > 7.5) return; pool.push([n.x + rand(-0.3, 0.3), n.z + rand(-0.3, 0.3), false]); });
  GLASS_SPOTS.forEach(([x, z]) => pool.push([x, z, true]));
  const ok = pool.filter(([x, z, g]) => { const d = dist2(x, z, P.x, P.z); return d > 4.5 && d < 12 && (g || W.los(P.x, P.z, x, z)) && !inView(x, z, 0.3); });
  if (!ok.length) return false;
  const [x, z, g] = pick(ok);
  const m = kind === 'dion' ? watchers.dion : kind === 'guest' ? watchers.guest : watchers.shadow;
  m.position.set(x, 0, z); m.rotation.y = Math.atan2(P.x - x, P.z - z); m.visible = true;
  Object.assign(WT, { on: true, m, seenT: 0, wasSeen: false, creeps: 0, life: 0, glass: g });
  return true;
}
// Gestalt am Bildrand, nur für einen Wimpernschlag
function edgeFlash() {
  const side = Math.random() < 0.5 ? 1 : -1, a = P.yaw + side * 0.72, d = rand(3, 6);
  const x = P.x - Math.sin(a) * d, z = P.z - Math.cos(a) * d;
  if (!W.los(P.x, P.z, x, z)) return false;
  const m = watchers.shadow; m.position.set(x, 0, z); m.rotation.y = Math.atan2(P.x - x, P.z - z); m.visible = true;
  WT.flashT = 0.09; return true;
}
function updateWatcher(dt) {
  if (WT.flashT > 0) { WT.flashT -= dt; if (WT.flashT <= 0 && !WT.on) watchers.shadow.visible = false; }
  const lv = LV();
  if (WT.on) {
    const m = WT.m, p = m.position; WT.life += dt;
    const d = dist2(P.x, P.z, p.x, p.z);
    m.rotation.y = Math.atan2(P.x - p.x, P.z - p.z);
    const seen = watcherSeen(m);
    if (seen) {
      WT.seenT += dt;
      if (!WT.wasSeen && WT.seenT > 0.15) { // bemerkt – nur ein Stich, kein Schrei
        WT.wasSeen = true; fearTarget = Math.max(fearTarget, 0.35); setTimeout(() => { if (!finale.active) fearTarget = baseFear(); }, 2500);
        if (Math.random() < 0.5) snd3(p.x, p.z, () => Snd.whisper());
        if (Math.random() < 0.3) { flicker(null, 0.35); setTimeout(hideWatcher, 160); } // weg im Flackern
      }
    } else if (WT.wasSeen) { // weggeschaut …
      if (WT.creeps < 2 && d > 3.6 && Math.random() < 0.45) { // … und es steht näher
        const nx = p.x + (P.x - p.x) * 0.4, nz = p.z + (P.z - p.z) * 0.4;
        if (WT.glass || W.los(P.x, P.z, nx, nz)) { p.set(nx, 0, nz); WT.creeps++; WT.wasSeen = false; WT.seenT = 0; snd3(nx, nz, () => Snd.step(true)); }
        else hideWatcher();
      } else hideWatcher();
    }
    if (WT.on && (d < 2.8 || WT.life > 24 || modal || !power)) { if (d < 2.8) { flicker(null, 0.4); Snd.sub(); glitchFx(0.6); } hideWatcher(); }
    return;
  }
  if (lv < 4 || finale.active || modal || scaring || BH.on) return;
  WT.timer -= dt; if (WT.timer > 0) return;
  WT.timer = rand(30, 70) / (1 + (lv - 4) * 0.25);
  const r = Math.random();
  if (r < 0.22) edgeFlash();
  else {
    const kind = dion.root.visible && dion.mode === 'work' && Math.random() < 0.45 ? 'dion' : Math.random() < 0.6 ? 'shadow' : 'guest';
    spawnWatcher(kind);
  }
}

// ---- Kleine Veränderungen, die man erst auf den zweiten Blick bemerkt ----
let clockFreeze = false;
const ODD_POS = new THREE.Vector3();
const ODD = [
  { id: 'menu', obj: () => R.menuBoard, ok: () => LV() >= 2,
    apply: () => R.menuBoard.userData.draw(['SPEISEKARTE', pick(['Suppe    14.03.', 'HILF MIR', 'LASS MICH RAUS', 'ER IST HIER']), 'Burger   6 €', pick(['WIE LANGE NOCH', '1998', 'D. WARTET'])]), revert: () => drawMenuBoard() },
  { id: 'clock', obj: () => R.clock, ok: () => !!R.clock && LV() >= 2, apply: () => { clockFreeze = true; }, revert: () => { clockFreeze = false; } },
  { id: 'cold', obj: () => R.coldDoor, ok: () => LV() >= 4 && R.coldDoor.rotation.y === 0 && !flags.coldOpen && !allow.cold,
    apply: () => { R.coldDoor.rotation.y = 0.3; snd3(6, -4.6, () => Snd.creak()); }, revert: () => { if (Math.abs(R.coldDoor.rotation.y - 0.3) < 0.01) R.coldDoor.rotation.y = 0; } },
  { id: 'bowl', obj: () => ODD.bowlT && ODD.bowlT.g, ok: () => LV() >= 3 && !!(ODD.bowlT = pick(TABLES.filter(t => t.active && !t.cust && !t.dirty && !t.reserved))),
    apply: () => { const t = ODD.bowlT; const m = makeDish('Suppe'); m.position.set(t.x, 0.78, t.z); scene.add(m); ODD.bowl = m; }, revert: () => { if (ODD.bowl) scene.remove(ODD.bowl); ODD.bowl = null; } },
  { id: 't7', obj: () => R.table7, ok: () => LV() >= 5 && !R.table7.visible && !finale.active && S.day !== 3,
    apply: () => { R.table7.visible = true; }, revert: () => { R.table7.visible = false; } },
  { id: 'juke', obj: () => R.juke, ok: () => LV() >= 4 && R.juke.visible && !musicJuke, onSeen: true,
    apply: () => Snd.music(true, 0.14), revert: () => { if (!musicJuke) Snd.music(false); } },
];
const OS = { timer: 40, act: [] };
function oddPos(o) { const ob = o.obj(); if (!ob) return null; ob.getWorldPosition(ODD_POS); return ODD_POS; }
function updateOddities(dt) {
  for (let i = OS.act.length - 1; i >= 0; i--) {
    const a = OS.act[i], p = oddPos(a.o); a.life += dt;
    const seen = p && inView(p.x, p.z, 0.75) && dist2(P.x, P.z, p.x, p.z) < 12;
    if (seen) { a.seenT += dt; a.away = 0; } else if (a.seenT > 0.6) a.away += dt;
    if ((a.o.onSeen && a.seenT > 0.5) || a.away > 2.5 || a.life > 90) { a.o.revert(); OS.act.splice(i, 1); }
  }
  if (LV() < 2 || finale.active || modal) return;
  OS.timer -= dt; if (OS.timer > 0) return;
  OS.timer = rand(22, 50) / (1 + LV() * 0.1);
  const cands = ODD.filter(o => !OS.act.some(a => a.o === o) && o.ok() && (() => { const p = oddPos(o); return p && !inView(p.x, p.z, 0.15) && dist2(P.x, P.z, p.x, p.z) > 3; })());
  if (!cands.length) return;
  const o = pick(cands); o.apply(); OS.act.push({ o, life: 0, seenT: 0, away: 0 });
}
function resetPsycho() {
  OS.act.forEach(a => a.o.revert()); OS.act = []; OS.timer = rand(25, 45);
  hideWatcher(); watchers.shadow.visible = false; WT.timer = rand(35, 60); WT.flashT = 0; clockFreeze = false; ambT = rand(12, 25);
  SECRETS.forEach(sc => { sc.mesh.visible = S.day >= sc.day || finale.active; });
}

// ---- Versteckte Geheimnisse: wer genau hinsieht, erfährt, was 1998 wirklich passiert ist ----
function secretTex(kind) {
  const c = document.createElement('canvas'); c.width = 96; c.height = 72; const g = c.getContext('2d');
  if (kind === 'photo') {
    g.fillStyle = '#e8dcc0'; g.fillRect(0, 0, 96, 72); g.fillStyle = '#8a7656'; g.fillRect(5, 5, 86, 52);
    [[25, '#d8d0c0'], [48, '#d8d0c0'], [71, '#d8d0c0']].forEach(([x, col], i) => { g.fillStyle = '#f0f0e8'; g.fillRect(x - 7, 26, 14, 26); g.fillStyle = col; g.fillRect(x - 5, 14, 10, 11); if (i === 2) { g.strokeStyle = '#111'; g.lineWidth = 2; for (let k = 0; k < 7; k++) { g.beginPath(); g.moveTo(x - 6 + Math.random() * 12, 13 + Math.random() * 12); g.lineTo(x - 6 + Math.random() * 12, 13 + Math.random() * 12); g.stroke(); } } });
    g.fillStyle = '#3a3020'; g.font = 'bold 8px monospace'; g.fillText('TEAM SONNE 3/98', 10, 67);
  } else if (kind === 'paper') {
    g.fillStyle = '#d8d4c4'; g.fillRect(0, 0, 96, 72); g.fillStyle = '#222'; g.font = 'bold 9px monospace'; g.fillText('KOCH VERMISST', 6, 14);
    g.fillStyle = '#555'; for (let y = 22; y < 68; y += 6) g.fillRect(6, y, 40 + Math.random() * 44, 2); g.fillStyle = '#444'; g.fillRect(62, 20, 26, 30);
  } else if (kind === 'plan') {
    g.fillStyle = '#efeadc'; g.fillRect(0, 0, 96, 72); g.strokeStyle = '#777'; for (let y = 12; y < 72; y += 10) { g.beginPath(); g.moveTo(0, y); g.lineTo(96, y); g.stroke(); }
    g.fillStyle = '#222'; g.font = 'bold 8px monospace'; g.fillText('DIENSTPLAN 3/98', 4, 9); g.fillText('SA 14  D. / K.', 4, 30); g.fillStyle = '#a01010'; g.fillText('NICHT ZUMACHEN', 4, 50);
  } else if (kind === 'scratch') {
    g.clearRect(0, 0, 96, 72); g.strokeStyle = 'rgba(70,22,16,0.9)'; g.lineWidth = 3;
    for (let i = 0; i < 9; i++) { g.beginPath(); const x = 10 + i * 9; g.moveTo(x, 6); g.lineTo(x + rand(-10, 10), 66); g.stroke(); }
  } else if (kind === 'tally') {
    g.clearRect(0, 0, 96, 72); g.strokeStyle = 'rgba(25,18,12,0.95)'; g.lineWidth = 2;
    for (let gx = 0; gx < 7; gx++) for (let gy = 0; gy < 3; gy++) { const x0 = 4 + gx * 13, y0 = 6 + gy * 22; for (let k = 0; k < 4; k++) { g.beginPath(); g.moveTo(x0 + k * 2.5, y0); g.lineTo(x0 + k * 2.5, y0 + 14); g.stroke(); } g.beginPath(); g.moveTo(x0 - 1, y0 + 12); g.lineTo(x0 + 10, y0 + 2); g.stroke(); }
  } else if (kind === 'mirror') {
    g.clearRect(0, 0, 96, 72); g.fillStyle = 'rgba(210,225,220,0.55)'; g.font = 'bold 13px monospace'; g.fillText('ER HAT', 18, 30); g.fillText('ABGESCHL.', 6, 50);
  }
  const t = new THREE.CanvasTexture(c); t.magFilter = THREE.NearestFilter; t.minFilter = THREE.NearestFilter; t.colorSpace = THREE.SRGBColorSpace; return t;
}
const SECRET_DEF = [
  { id: 'drag', day: 3, tex: 'scratch', w: 0.9, h: 0.6, pos: [4.6, 0.025, -3.5], flat: true, label: 'Spuren auf dem Boden ansehen',
    text: 'Lange, dunkle Schleifspuren auf den Fliesen.\nSie führen direkt zur Kühlraumtür.\n\nJemand hat versucht, sie wegzuwischen.' },
  { id: 'photo', day: 4, tex: 'photo', w: 0.32, h: 0.24, pos: [-6.8, 0.025, 6.5], flat: true, label: 'Altes Foto aufheben',
    text: '„Team Sonne – März 1998“\nDrei Leute in Kochjacken. Das Gesicht des Jüngsten ist mit Kuli zerkratzt.\n\nAuf der Rückseite, zittrige Schrift:\n„Es tut mir leid. – K.“' },
  { id: 'paper', day: 4, tex: 'paper', w: 0.36, h: 0.27, pos: [10.9, 0.025, 6.3], flat: true, label: 'Zeitungsausschnitt lesen', anbau: true,
    text: 'Lokalzeitung, 17. März 1998\n\nJUNGER KOCH SPURLOS VERSCHWUNDEN\n\n„Er ist einfach nicht mehr zur Arbeit gekommen“, sagt sein Chef Karl B.\nDie Polizei schließt ein Verbrechen aus.' },
  { id: 'plan', day: 5, tex: 'plan', w: 0.3, h: 0.22, pos: [-0.6, 0.025, -3.9], flat: true, label: 'Zettel aufheben',
    text: 'Dienstplan März 1998\n\nSa 14.3.  Spätschicht: D.\nAbschluss: K.\n\nDaneben, mit Bleistift:\n„Kühlraum-Schloss klemmt. Von innen geht er NICHT auf. NICHT ZUMACHEN!!“' },
  { id: 'mirror', day: 6, tex: 'mirror', w: 0.5, h: 0.38, pos: [-7.86, 1.62, 6.0], rotY: Math.PI / 2, label: 'Spiegel genauer ansehen',
    text: 'Auf dem Spiegel stehen Buchstaben – von der anderen Seite geschrieben:\n\nER HAT ABGESCHLOSSEN' },
  { id: 'tally', day: 7, tex: 'tally', w: 0.5, h: 0.36, pos: [-4.45, 0.025, 0.75], flat: true, label: 'Kratzer im Boden ansehen',
    text: 'Hunderte Striche, in Fünfergruppen in den Boden geritzt.\nDarunter, kaum lesbar:\n\n„Wie lange noch?“' },
];
const SECRETS = SECRET_DEF.map(sd => {
  const mat = new THREE.MeshLambertMaterial({ map: secretTex(sd.tex), transparent: true, depthWrite: false, side: THREE.DoubleSide });
  const mesh = new THREE.Mesh(new THREE.PlaneGeometry(sd.w, sd.h), mat);
  mesh.position.set(...sd.pos); if (sd.flat) { mesh.rotation.x = -Math.PI / 2; mesh.rotation.z = rand(-0.6, 0.6); } if (sd.rotY) mesh.rotation.y = sd.rotY;
  mesh.visible = false; scene.add(mesh);
  const sc = { ...sd, mesh };
  W.addIA(mesh, () => mesh.visible && (!sd.anbau || S.anbau) ? (secretFound(sd.id) ? '!' + sd.label.replace(/ (ansehen|aufheben|lesen)$/, '') : sd.label) : null, () => {
    const first = !secretFound(sd.id);
    if (first) { (S.secrets = S.secrets || []).push(sd.id); save(); }
    Snd.sting(); fearTarget = Math.max(fearTarget, 0.3); glitchFx(0.4);
    showNote('<h3>' + (first ? 'GEHEIMNIS ' + S.secrets.length + '/' + SECRET_DEF.length : 'Gefunden') + '</h3>' + sd.text).then(() => { fearTarget = baseFear(); if (first) toast('Geheimnis gefunden (' + S.secrets.length + '/' + SECRET_DEF.length + ')', '#e05050'); });
  });
  return sc;
});
function secretFound(id) { return !!(S.secrets && S.secrets.includes(id)); }

// ---- VHS-Einblendung (spät in der Geschichte und bei Störungen) ----
let vhsSec = -1;
function updateVHS() {
  const el = $('vhs'); if (!el) return;
  const on = mode === 'play' && !finale.calm && (finale.active || (LV() >= 5 && glitchV > 0.25) || (LV() >= 7 && Math.sin(GT * 0.21) > 0.97));
  el.style.opacity = on ? (finale.active ? 0.55 : 0.4 + glitchV * 0.4) : 0;
  if (!on) return;
  const s = Math.floor(GT);
  if (s !== vhsSec) { vhsSec = s; const m = 194 + Math.floor(s / 60), ss = s % 60;
    el.innerHTML = (finale.active ? '<b style="color:#ff3030">●</b> REC' : '▶ PLAY') + '<br>MÄR. 14 1998<br>' + String(Math.floor(m / 60)).padStart(2, '0') + ':' + String(m % 60).padStart(2, '0') + ':' + String(ss).padStart(2, '0'); }
}
function updatePsycho(dt) {
  updateAmbience(dt);
  updateVHS();
  if (mode !== 'play') return;
  updateWatcher(dt);
  updateOddities(dt);
}

// ---------- Interaktion (Fadenkreuz) ----------
const ray = new THREE.Raycaster(); ray.far = 2.4;
let cur = null, holdT = 0;
function visibleChain(o) { while (o) { if (!o.visible) return false; o = o.parent; } return true; }
function updateInteract(dt) {
  ray.setFromCamera({ x: 0, y: 0 }, camera);
  const hits = ray.intersectObjects(scene.children, true);
  let ia = null, label = null;
  for (const h of hits) {
    if (!visibleChain(h.object)) continue;
    if (h.object === post) continue;
    const a = h.object.userData.ia;
    if (a && a.on) { const l = a.label(); if (l) { ia = a; label = l; } }
    break;
  }
  if (ia !== cur) { cur = ia; holdT = 0; }
  const pr = $('prompt');
  if (label) {
    const info = label[0] === '!';
    $('promptTxt').textContent = info ? label.slice(1) : (isMobile ? '' : '[E] ') + label;
    pr.classList.remove('hidden'); pr.style.borderColor = info ? 'rgba(232,238,221,.35)' : '#e8eedd';
    $('cross').classList.toggle('on', !info); useBtn.classList.toggle('on', !info);
    if (!info) {
      if (ia.hold) {
        if (useDown) { holdT += dt; if (holdT >= ia.hold) { holdT = 0; useDown = false; ia.use(); } }
        else holdT = 0;
        $('holdBar').style.width = (holdT / ia.hold * 100) + '%';
      } else { $('holdBar').style.width = 0; if (usePressed) ia.use(); }
    } else $('holdBar').style.width = 0;
  } else { pr.classList.add('hidden'); $('cross').classList.remove('on'); useBtn.classList.remove('on'); }
  usePressed = false;
}

// ---------- Weitere Objekte ----------
const doorS = { open: false, wasOpen: false, bellT: 0 };
const signAnim = { t: 0, open: false, drawn: true };
function drawSign(open) { R.sign.userData.draw([open ? 'GEÖFFNET' : 'GESCHLOSSEN'], open ? { fg: '#6aff7a', bg: '#102a14' } : { fg: '#ff5a4a', bg: '#2a1a1a' }); }
function flipSign(open) { signAnim.t = 0.45; signAnim.open = open; signAnim.drawn = false; Snd.click(); }
W.addIA(R.lightSwitch, () => !power ? '!Kein Strom' : (groupOn.main ? 'Licht aus' : 'Licht an'), () => {
  if (!power) return;
  const on = !groupOn.main; setGroup('main', on); setGroup('kitchen', on); if (S.anbau) setGroup('anbau', on); setGroup('bath', on);
  Snd.click(); if (on) fire('light');
});
W.addIA(R.door, () => {
  if (allow.frontDoor) return 'Tür öffnen';
  if (finale.active || LV() >= 9) return '!Abgeschlossen. Von außen.';
  return doorS.open ? 'Tür schließen' : 'Tür öffnen';
}, () => {
  if (allow.frontDoor) { allow.frontDoor = false; flags.doorOpen = true; Snd.door(); fire('frontDoor'); return; }
  if (finale.active || LV() >= 9) { Snd.error(); return; }
  doorS.open = !doorS.open; Snd.door();
});
W.addIA(R.sign, () => {
  if (!day.open) return allow.open ? 'Schild umdrehen: GEÖFFNET' : '!Schild: GESCHLOSSEN';
  if (!allow.close) return '!Schild: GEÖFFNET';
  if (custs.length) return '!Es sind noch Gäste da';
  return 'Schild umdrehen: GESCHLOSSEN';
}, () => {
  if (!day.open && allow.open) { day.open = true; allow.open = false; flipSign(true); fire('open'); }
  else if (day.open && allow.close && !custs.length) { day.open = false; allow.close = false; flipSign(false); fire('close'); }
});
W.addIA(R.note, () => 'Papas Zettel lesen', () => { showNote(papaNote()).then(() => fire('note')); });
W.addIA(R.backDoor, () => allow.back ? 'Feierabend machen' : '!Noch nicht Feierabend', () => { if (allow.back) { allow.back = false; Snd.door(); fire('back'); } });
W.addIA(R.coldDoor, () => {
  if (flags.coldOpen) return null;
  if (allow.cold) return 'Kühlraum aufschließen';
  return '!Die Tür klemmt';
}, () => {
  if (allow.cold) { allow.cold = false; flags.coldOpen = true; R.coldCol.on = false; Snd.creak(); fire('cold'); }
  else Snd.error();
});
W.addIA(R.fuse, () => allow.fuse ? 'Sicherung wieder einschalten' : '!Sicherungskasten', () => { if (allow.fuse) { allow.fuse = false; fire('fuse'); } }, 2);
W.addIA(R.toilet, () => 'Spülen', () => Snd.flush());
W.addIA(R.radio, () => 'Radio ' + (flags.radio ? 'aus' : 'an'), () => {
  flags.radio = !flags.radio; Snd.click();
  if (flags.radio) {
    if (LV() >= 7 || finale.active) { Snd.radio(3); say('RADIO', '… heute, am Samstag, den 14. März 1998 … Sturmwarnung … bleiben Sie zu Hause …', 4); flags.radio = false; }
    else Snd.music(true, 0);
  } else Snd.music(S.upg.juke && musicJuke, 0);
});
let musicJuke = false;
W.addIA(R.juke, () => 'Musik ' + (musicJuke ? 'aus' : 'an'), () => { musicJuke = !musicJuke; Snd.music(musicJuke, LV() >= 6 ? 0.06 : 0); Snd.click(); });
W.addIA(R.jacket, () => allow.jacket ? 'Dions Jacke durchsuchen' : '!Dions Jacke', () => { if (allow.jacket) { allow.jacket = false; fire('jacket'); } });
W.addIA(R.diary, () => flags.coldOpen ? 'Notizbuch lesen' : null, () => { showNote(diaryNote(), 'diary').then(() => fire('diary')); });
W.addIA(R.newspaper, () => 'Zeitung lesen', () => { showNote(newsNote(), 'news').then(() => fire('news')); });
W.addIA(R.menuBoard, () => '!Speisekarte: ' + menuDishes().join(', '), () => {});
W.addIA(helpSign, () => allow.helpSign ? 'Schild „Koch gesucht“ ins Fenster hängen' : null, () => {
  allow.helpSign = false; helpSign.rotation.set(0, Math.PI, 0); helpSign.position.set(-3.2, 1.5, 7.85); Snd.click(); fire('helpSign');
});
// Finale-Zutaten
const ingredient = (obj, name, label) => W.addIA(obj, () => finale.active && !inv.has(name) && obj.visible ? label : null, () => {
  inv.add(name); obj.visible = false; Snd.coin(); updateHandHUD(); fire('item');
  if (name === 'Kartoffeln') R.potatoes.visible = true;
});
ingredient(R.herbs, 'Kräuter', 'Kräuter nehmen');
ingredient(R.recipe, 'Rezept', 'Dions Rezeptkarte nehmen');
const potIA = W.addIA(R.potatoes, () => finale.active && !inv.has('Kartoffeln') ? 'Kartoffeln nehmen' : null, () => { inv.add('Kartoffeln'); Snd.coin(); updateHandHUD(); fire('item'); });
W.addIA(R.table7, () => finale.active && P.hand && P.hand.type === 'plate' && P.hand.order.special ? 'Dions Suppe servieren' : (finale.active ? '!Tisch 7' : null), () => {
  if (P.hand && P.hand.order.special) { const m = P.hand.mesh; setHand(null); m.position.set(0, 0.78, 5.75); setLayer(m, 0); R.table7.parent.add(m); m.position.set(0, 0.78, 5.75); finale.soup = m; fire('served7'); }
});

// ---------- Texte ----------
function papaNote() {
  return `<h3>Für ${NAME()} ❤</h3>Herzlichen Glückwunsch zum Abschluss! Ab heute gehört der Laden dir.

<b>So geht's:</b>
1. Schild an der Tür umdrehen: <b>GEÖFFNET</b>.
2. Gäste setzen sich → hingehen und <b>Bestellung aufnehmen</b>. Du bist jetzt unser(e) <b>Kellner(in)</b>!
3. Bestellungen an der <b>DURCHREICHE</b> an Karl geben. Karl kocht.
4. Fertige Teller an der Durchreiche holen und zum richtigen Tisch bringen.
   (Notfalls kannst du am <b>HERD</b> auch selbst kochen. Nicht anbrennen lassen!)
   Getränke schenkst du selbst an der <b>BAR</b> hinter der Theke ein.
5. Nach dem Essen kommen sie zur <b>KASSE</b>.
6. Schmutzige Teller → <b>Spüle</b>. Flecken → <b>Mopp</b> (Küche, rechts).
7. Abends Schild auf <b>GESCHLOSSEN</b> drehen, aufräumen, Hintertür.

Mit dem Geld kannst du den Laden jeden Abend verbessern.

Und bitte: <b>Geh nicht in den Kühlraum.</b> Die Tür klemmt seit Jahren, wir benutzen ihn nicht.

Papa`;
}
function dionPhoto() {
  const c = document.createElement('canvas'); c.width = c.height = 24; const g = c.getContext('2d');
  g.fillStyle = '#9a9a90'; g.fillRect(0, 0, 24, 24); g.fillStyle = '#d9b08a'; g.fillRect(6, 5, 12, 13); g.fillStyle = '#1a1410'; g.fillRect(6, 3, 12, 4);
  g.fillStyle = '#111'; g.fillRect(8, 10, 2, 2); g.fillRect(14, 10, 2, 2); g.fillStyle = '#7a3a2a'; g.fillRect(9, 14, 6, 1);
  g.fillStyle = '#e9e9df'; g.fillRect(3, 18, 18, 6);
  const d = g.getImageData(0, 0, 24, 24); for (let i = 0; i < d.data.length; i += 4) { const l = (d.data[i] + d.data[i + 1] + d.data[i + 2]) / 3; d.data[i] = d.data[i + 1] = d.data[i + 2] = l; } g.putImageData(d, 0, 0);
  return c.toDataURL();
}
function newsNote() {
  return `<h3>STADTANZEIGER · 16. März 1998</h3><img src="${dionPhoto()}"><b>JUNGER KOCH SPURLOS VERSCHWUNDEN</b>

Der 17-jährige <b>Dion K.</b>, Aushilfskoch im Restaurant <b>SONNE</b>, wird seit Samstagnacht vermisst. Er wurde zuletzt beim Abschließen der Küche gesehen.

In der Nacht zog ein schwerer Sturm über die Stadt. Die Polizei bittet um Hinweise.

Das Restaurant bleibt bis auf Weiteres geschlossen.`;
}
function diaryNote() {
  return `<h3>14. März 1998</h3>Der Chef ist schon weg. Ich mach noch die letzte Bestellung fertig – Tisch 7, meine Suppe. Draußen stürmt es.

Ich hol nur schnell Kartoffeln aus dem Kühlraum.

…

Die Tür ist zugefallen. Sie klemmt. Ich klopfe und klopfe, aber keiner hört mich.

Es ist so kalt.

Wenn das hier jemand findet: Bitte mach meine letzte Bestellung fertig. Kartoffeln, Kräuter, mein Rezept. Tisch 7.

Ich will doch nur, dass meine Schicht endlich vorbei ist.

– Dion`;
}

// ---------- Tagesablauf ----------
let day = {};
let fear = 0, fearTarget = 0, warm = 0;
const finale = { active: false };
function resetDay() {
  gen++; waiters = [];
  custs.slice().forEach(c => c.remove()); custs = [];
  orders = []; payQueue.length = 0;
  passPlates.forEach(p => scene.remove(p.mesh)); passPlates = [];
  spills.forEach(s => { scene.remove(s.m); W.removeIA(s.ia); }); spills = [];
  ghosts.forEach(g => { if (g.parent) g.parent.remove(g); if (g.userData.ia) W.removeIA(g.userData.ia); }); ghosts = [];
  TABLES.forEach(t => { if (t.dirty) scene.remove(t.dirty); t.dirty = null; t.cust = null; t.reserved = false; });
  for (const k in APP) { const a = APP[k]; a.state = null; clearAppDish(a); a.smoke.visible = false; a.prog.userData.set(''); }
  P.hand2 = null; setHand(null); inv.clear(); R.mop.children.forEach(c => c.visible = true);
  allow = {}; flags = {}; objs = []; renderObjs();
  power = true; flashOn = false; flickerRate = 0; fear = fearTarget = 0; warm = 0;
  Object.assign(groupOn, { main: true, kitchen: true, bath: true, anbau: S.anbau, cold: true, street: true });
  LIGHTS.forEach(l => l.flick = 0);
  day = { open: false, toServe: 0, spawned: 0, served: 0, lost: 0, spawnT: 3, gap: 25, specials: {}, kind: null, earned: 0, streak: 0 }; renderStreak();
  drawSign(false); signAnim.t = 0; R.sign.rotation.set(0, 0, 0); R.door.rotation.y = 0; doorS.open = false;
  R.table7.visible = false; R.newspaper.visible = false; R.jacket.visible = false; R.herbs.visible = false; R.recipe.visible = false; R.potatoes.visible = true;
  R.coldDoor.rotation.y = 0; R.coldCol.on = true;
  helpSign.visible = false;
  mirrorGhost.visible = false;
  dion.root.visible = false; dion.mode = 'off'; dion.task = null; dion.path = []; dion.then = null; dion.sitting = false; dion.creepyHead = false; dion.headLock = false; dion.extraT7 = 0; dion.look = '';
  if (dion.model) { dion.root.remove(dion.model); dion.model = null; }
  finale.active = false; finale.cooked = false; finale.calm = false; finale.soup = null;
  scene.fog.near = 5; scene.fog.far = 20; scene.background.set('#0a120c'); scene.fog.color.set('#0a120c');
  ambBase = 0.5; lightMult = S.upg.lamps ? 1.3 : 1; darkAmb = 0.1; darkHemi = 0.06;
  if (LV() >= 4 && LV() <= 8) { const k = LV() - 3; ambBase = 0.5 - k * 0.065; lightMult *= 1 - k * 0.06; scene.fog.far = 20 - k * 1.6; scene.fog.near = 5 - k * 0.5; }
  scareT = rand(35, 55); shade.visible = false; scaring = false; fearTarget = baseFear(); resetHorror();
  Snd.drone(0); Snd.heart(0); Snd.music(false); musicJuke = false;
  $('sub').classList.add('hidden'); P.lockMove = false;
  R.regScreen.userData.draw(['0.00']);
  // Ausbau-Stufe
  setupTables();
  if (S.anbau) openAnbau(W, R);
  NAV.dirty = true;
  APP.fryer.g.visible = APP.fryer.on = S.upg.fryer;
  APP.oven.g.visible = APP.oven.on = S.upg.oven;
  R.decor.visible = S.upg.decor; R.decorCols.forEach(c => c.on = S.upg.decor);
  R.juke.visible = S.upg.juke; R.jukeCol.on = S.upg.juke;
  R.cloths.forEach(c => c.visible = !!S.upg.cloth); R.flowers.forEach(f => f.visible = !!S.upg.flowers);
  R.pics.visible = !!S.upg.pics; R.coffee.visible = !!S.upg.coffee;
  applyDeco();
  R.mWall.color.set(S.upg.paint ? '#ffdcb8' : '#ffffff'); R.mLow.color.set(S.upg.paint ? '#d8b088' : '#ffffff');
  R.diningFloor.material = S.upg.floor ? R.floorWood : R.floorTile;
  R.shopSign.visible = true; SCH.S.visible = false; R.R.visible = true; applyFacade(R, EXT());
  drawMenuBoard();
  buildAvatar(); buildHands();
  updateMoney(); renderOrders();
  $('dayLbl').textContent = S.day === 0 ? 'PROLOG' : S.day >= LAST_DAY ? 'NACHT' : 'TAG ' + S.day;
}
async function serveTask(n, opts = {}) {
  day.toServe = n; day.spawned = 0; day.served = 0; day.lost = 0; day.spawnT = opts.first || 4;
  day.gap = opts.gap || 24; day.specials = opts.specials || {}; day.kind = opts.kind || null;
  addObj('serve', `Bediene die Gäste (0/${n})`);
  await waitFor(() => { objText('serve', `Bediene die Gäste (${day.served + day.lost}/${n})`); return day.served + day.lost >= n && custs.length === 0 && day.spawned >= n; });
  doneObj('serve');
}
function dirtLeft() { return TABLES.filter(t => t.dirty).length + spills.length + (P.hand && P.hand.type === 'dirty' ? (P.hand.n || 1) : P.hand && P.hand.type === 'plate' ? 1 : 0) + (P.hand2 ? 1 : 0) + passPlates.length; }
async function cleanTask() {
  addObj('clean', `Räum auf (${dirtLeft()} übrig)`);
  await waitFor(() => { const n = dirtLeft(); objText('clean', `Räum auf: Teller, Flecken (${n} übrig)`); return n === 0; });
  doneObj('clean');
}
async function openClose(n, opts) {
  allow.open = true; await taskEv('open', 'Dreh das Türschild um: GEÖFFNET', 'open');
  await serveTask(n, opts);
  allow.close = true; await taskEv('close', 'Dreh das Schild um: GESCHLOSSEN', 'close');
}
async function goHome(text = 'Feierabend: Hintertür in der Küche') {
  allow.back = true; await taskEv('back', text, 'back');
}
function startDay(d) {
  S.day = d; save();
  mode = 'play'; hud.classList.remove('hidden'); $('menu').classList.add('hidden');
  document.body.classList.add('playing');
  resetDay();
  const fn = DAYS[d] || DAYS[1];
  const g = gen;
  fn().catch(e => { if (g === gen) { console.error(e); $('fade').style.opacity = 0; modal = null; showErr('Fehler in Tag ' + d + ': ' + (e && e.message || e)); } });
}
function endDay() {
  const g = gen;
  fade(1, 700).then(() => {
    if (g !== gen) return;
    openShop();
  });
}

// ---------- Die Tage ----------
const DAYS = {};
DAYS[0] = async () => { // Prolog: Schule
  const ox = SCH.ox;
  SCH.S.visible = true; R.R.visible = false;
  placePlayer(ox - 3.5, 10.6, Math.PI / 2 + 0.3);
  R.shopSign.visible = false;
  scene.background.set('#c8d8c0'); scene.fog.color.set('#9aa894'); scene.fog.near = 8; scene.fog.far = 40;
  ambBase = 0.9;
  // Lehrerin & Mitschüler
  const teacher = makePerson({ skin: '#e8c4a0', hair: '#8a6a4a', hairStyle: 'bun', shirt: '#6a3a5a', pants: '#2a2a3a', face: 'smile', faceOpts: { lash: true } });
  teacher.position.set(ox - 8.9, 0, 8); teacher.rotation.y = Math.PI / 2; scene.add(teacher); ghosts.push(teacher);
  const kids = [[ox + 0.6, 2.5, -Math.PI / 2], [ox - 0.4, 3.1, Math.PI / 2], [ox + 0.5, 15, -Math.PI / 2]].map(([x, z, r]) => {
    const k = makePerson({ skin: pick(SKINS), hair: pick(HAIRS), hairStyle: pick(['short', 'long', 'ponytail', 'buzz']), shirt: pick(['#7a3a2a', '#2a4a6a', '#4a6a2a', '#8a8a7a']), face: 'smile', scale: 0.95 });
    k.position.set(x, 0, z); k.rotation.y = r; scene.add(k); ghosts.push(k); return k;
  });
  await dayCard('PROLOG', 'Der letzte Schultag');
  await fade(0, 900);
  say('FRAU BERGER', `So, ${NAME()}! Komm nach vorne, dein Zeugnis liegt hier.`);
  await task('report', 'Hol dein Zeugnis bei Frau Berger', () => flags.report);
  await say('FRAU BERGER', 'Herzlichen Glückwunsch! Du hast die Schule geschafft.');
  await say('FRAU BERGER', 'Und viel Glück im Restaurant deiner Eltern!');
  await task('exit', 'Verlass die Schule (Ausgang am Ende vom Flur)', () => flags.exit);
  await fade(0.55, 700);
  await showPhone('Mama ❤️', [
    'Hast du dein Zeugnis? 🎓 Wir sind sooo stolz auf dich!',
    'Schatz, wir müssen dir was sagen. Oma geht es nicht gut. Papa und ich fliegen heute Abend zu ihr – für ein paar Wochen.',
    'Das heißt: DU übernimmst ab morgen unser Restaurant „Sonne“ – als Kellner(in). Karl kocht wie immer. 😅',
    'Der Schlüssel liegt unter der Matte. Papa hat dir einen Zettel an die Kasse gelegt.',
    'Du schaffst das! ❤️ Ach ja, und geh nicht in den Kühlraum. Die Tür klemmt.',
  ]);
  S.day = 1; save(); startDay(1);
};
W.addIA(SCH.report, () => flags.report ? null : 'Zeugnis nehmen', () => {
  flags.report = true; SCH.report.visible = false;
  showNote(`<h3>ABSCHLUSSZEUGNIS</h3>${NAME()} hat die Schule erfolgreich abgeschlossen.\n\nVerhalten: sehr gut\nMathe: gut\nDeutsch: gut\nSport: sehr gut\nKochen (AG): sehr gut\n\n<b>BESTANDEN</b>`);
});
W.addIA(SCH.exit, () => flags.report ? 'Nach Hause gehen' : '!Erst das Zeugnis holen', () => { if (flags.report) { Snd.door(); flags.exit = true; } });

DAYS[1] = async () => {
  setGroup('main', false); setGroup('kitchen', false); setGroup('bath', false);
  darkAmb = 0.65; darkHemi = 0.45;
  placePlayer(0, 7.2, 0);
  await dayCard('TAG 1', 'Der erste Tag');
  await fade(0, 900);
  dionLook('karl'); dion.root.visible = true; dion.mode = 'still'; dion.root.position.copy(DION_IDLE); dion.root.rotation.y = 0; dionFace(0);
  say(ME(), 'Okay. Unser Laden. Erst mal Licht.');
  await task('light', 'Mach das Licht an (Schalter neben der Tür)', () => groupOn.main);
  Snd.sting && (fearTarget = 0.15); await sleep(0.6); fearTarget = 0;
  await say('KARL', `Ah, da bist du ja, ${NAME()}! Ich bin Karl, ich koch hier schon seit Jahren.`);
  await say('KARL', 'Du bist ab heute unser Kellner' + (S.char.g === 'f' ? 'in' : '') + '. Bring mir einfach die Bestellungen.');
  dion.mode = 'work';
  await taskEv('note', 'Lies Papas Zettel an der Kasse', 'note');
  await openClose(3, { gap: 28 });
  say(ME(), 'Geschafft! Jetzt noch aufräumen.');
  await cleanTask();
  await goHome();
  endDay();
};
DAYS[2] = async () => {
  placePlayer(-4.2, -4.1, -Math.PI / 2);
  await dayCard('TAG 2', 'Der neue Koch');
  await fade(0, 900);
  dionLook('karl'); dion.root.visible = true; dion.mode = 'still'; dion.root.position.copy(DION_IDLE); dionFace(0);
  await say('KARL', `Morgen, ${NAME()}. Gut, dass du da bist … ich muss dir was sagen. Ich hör auf.`);
  await say('KARL', 'Nachts klopft es im Kühlraum. Und manchmal steht da jemand in der Küche. Ich bin zu alt dafür.');
  await say(ME(), 'Was?! Und wer kocht jetzt?');
  await say('KARL', 'Such dir einen Neuen. Mach\'s gut, Kind.');
  dionTo(-4.2, -4.1, () => { dion.root.visible = false; dion.mode = 'off'; Snd.door(); }, 1.3); dion.mode = 'walk';
  helpSign.rotation.set(-Math.PI / 2, 0, 0); helpSign.position.set(-4.3, 1.068, 1.5); helpSign.visible = true; allow.helpSign = true;
  await sleep(2);
  say(ME(), 'Ich brauch einen neuen Koch. Ich häng ein Schild ins Fenster.');
  await taskEv('help', 'Häng das Schild „Koch gesucht“ ins Fenster (liegt an der Kasse)', 'helpSign');
  await Promise.race([waitFor(() => dion.mode === 'off'), sleep(12)]);
  dion.root.visible = false; dion.mode = 'off';
  await windowFace(-2.6);
  await say(ME(), 'War da … gerade jemand am Fenster?');
  await sleep(3);
  Snd.knock(); await sleep(0.8);
  await say(ME(), 'Wer klopft denn so früh?');
  dionLook('hoodie'); dion.root.visible = true; dion.mode = 'arrive'; dion.root.position.set(0.3, 0, 9.0); dion.root.rotation.y = Math.PI; dionFace(Math.PI);
  allow.frontDoor = true;
  await taskEv('door', 'Geh zur Eingangstür', 'frontDoor');
  dionTo(0, 6.6, () => dionFace(Math.atan2(P.x - dion.root.position.x, P.z - dion.root.position.z)), 1.2);
  await sleep(2); flags.doorOpen = false;
  allow.talkDion = true;
  await taskEv('talk', 'Sprich mit dem Fremden', 'talkDion');
  allow.talkDion = false;
  await say('???', 'Hi! Ich bin Dion. Ich hab euer Schild im Fenster gesehen.');
  await say('DION', 'Ich kann kochen. Richtig gut. Ich hab früher schon mal in so einem Laden gearbeitet.');
  await say('DION', 'Lange her. Fühlt sich an wie ein anderes Leben.');
  const c = await showChoice(['Du bist eingestellt!', 'Okay … ein Probetag.']);
  await say(ME(), c === 0 ? 'Du bist eingestellt!' : 'Okay … ein Probetag.');
  await say('DION', `Danke, ${CHEF()}. Du wirst es nicht bereuen.`);
  helpSign.visible = false;
  S.dion = true; save();
  dionTo(4.1, 1.0, () => dionTo(4.1, -0.8, () => { dionLook('chef'); dion.mode = 'work'; }), 1.6);
  toast('Neu: Bestellungen an der Durchreiche an Dion geben!');
  await say(ME(), 'Ab jetzt: Bestellung aufnehmen und an der Durchreiche an Dion geben.');
  await openClose(5, { gap: 24 });
  say('DION', 'Ich mach die Küche, du den Gastraum.');
  await cleanTask();
  await say('DION', `Geh ruhig nach Hause, ${CHEF()}. Ich bleib noch ein bisschen.`);
  await goHome();
  endDay();
};
async function plainDay(title, n, intro, mid, outro) {
  placePlayer(-4.2, -4.1, -Math.PI / 2);
  await dionArrives();
  await dayCard('TAG ' + S.day, title);
  await fade(0, 900);
  fearTarget = baseFear();
  if (intro) await intro();
  allow.open = true; await taskEv('open', 'Dreh das Türschild um: GEÖFFNET', 'open');
  const sv = serveTask(n, { gap: 21 });
  if (mid) waitFor(() => day.served >= Math.ceil(n / 2)).then(mid);
  await sv;
  allow.close = true; await taskEv('close', 'Dreh das Schild um: GESCHLOSSEN', 'close');
  await cleanTask();
  if (outro) await outro();
  await goHome();
  endDay();
}
async function dionArrives() {
  dionLook('chef'); dion.root.visible = true; dion.mode = 'work'; dion.root.position.copy(DION_IDLE); dionFace(0);
}
DAYS[3] = async () => {
  placePlayer(-4.2, -4.1, -Math.PI / 2);
  await dionArrives();
  await dayCard('TAG 3', 'Tisch 7');
  await fade(0, 900);
  say('DION', `Morgen, ${CHEF()}!`);
  setTimeout(() => Snd.hum2(), 3000);
  allow.open = true; await taskEv('open', 'Dreh das Türschild um: GEÖFFNET', 'open');
  const sv = serveTask(7, { gap: 21 });
  // Ein Teller für „Tisch 7“ taucht auf
  waitFor(() => day.served >= 2).then(async () => {
    await sleep(3);
    if (passPlates.length >= 3) return;
    addPassPlate({ id: nextOrderId++, dish: 'Suppe', t7: true });
    flicker('kitchen', 0.8);
    await waitFor(() => flags.t7taken);
    await say(ME(), 'Tisch 7? Wir haben gar keinen Tisch 7 …');
    await say('DION', 'Den hab ich nicht gemacht. Ehrlich.');
    flicker(null, 1.2); peek();
    addObj('t7', 'Wirf den Teller für „Tisch 7“ weg (Mülleimer, Küche)');
    await waitFor(() => !(P.hand && P.hand.order && P.hand.order.t7) && !(P.hand2 && P.hand2.order.t7)); doneObj('t7');
  });
  flickerRate = 0.01;
  await sv;
  allow.close = true; await taskEv('close', 'Dreh das Schild um: GESCHLOSSEN', 'close');
  await cleanTask();
  await say('DION', 'Bis morgen. Ich mach das Licht aus.');
  await goHome();
  endDay();
};
DAYS[6] = () => plainDay('Stimmen im Radio', 9,
  async () => { setTimeout(() => { Snd.radio(3); say('RADIO', '… wird weiterhin vermisst: ein junger Koch, zuletzt gesehen in einem Restaurant am Marktplatz …', 4); }, 6000); },
  async () => { flicker(null, 0.9); await sleep(1.2); say('DION', 'Hörst du das auch? Das Flüstern?'); Snd.whisper(); },
  async () => { await say(ME(), 'Dion, hast du das im Radio gehört? Der vermisste Koch?'); await say('DION', 'Ich hör kein Radio, ' + CHEF() + '.'); });
DAYS[8] = () => plainDay('Der Brief', 10,
  async () => { await showPhone('Mama ❤️', ['Schatz, Papa hat im Keller alte Fotos vom Restaurant gefunden.', 'Auf einem steht ein junger Koch vor der Küche. Datiert: März 1998.', 'Der sieht aus wie dein neuer Koch 😅 Komischer Zufall, oder?']); await say(ME(), '… Zufall. Ganz sicher.'); },
  async () => { Snd.sting(); fearTarget = Math.max(fearTarget, 0.35); await sleep(0.8); fearTarget = baseFear(); await say('DION', 'Du schaust mich so komisch an.'); },
  async () => { await say('DION', 'Morgen ist ein besonderer Tag. Morgen ist der vierzehnte.'); await say(ME(), 'Der vierzehnte …? Der Tag auf dem Foto …'); });
DAYS[4] = async () => {
  placePlayer(-4.2, -4.1, -Math.PI / 2);
  await dionArrives();
  await dayCard('TAG 4', 'Der Anbau');
  const hadAnbau = S.anbau;
  if (!S.anbau) {
    await showPhone('Mama ❤️', ['Wie läuft es im Restaurant? 😊', 'Papa hat dir Geld überwiesen – die Handwerker waren heute Nacht da. Der ANBAU ist fertig!', 'Jetzt habt ihr 3 Tische mehr. Viel Erfolg! ❤️']);
    S.anbau = true; save(); openAnbau(W, R); setupTables(); setGroup('anbau', true);
  }
  await fade(0, 900);
  if (!hadAnbau) say(ME(), 'Wow, der Anbau ist echt fertig. Über Nacht?');
  await sleep(4);
  await say('DION', `${CHEF()} … geh bitte nicht in den Kühlraum. Der Kompressor ist kaputt.`);
  await say('DION', 'Die Tür klemmt. Man kommt dann nicht mehr raus.');
  setTimeout(() => { Snd.knock(); }, 9000);
  flickerRate = 0.02;
  // Spiegel-Schreck wird scharf
  flags.mirrorArmed = true;
  await openClose(8, { gap: 20 });
  await cleanTask();
  if (!flags.mirrorSeen) {
    say(ME(), 'Ein Gast meinte, im Bad stand jemand hinter ihm … Ich schau mal nach.');
    await task('bath', 'Kontrollier das Bad (Spiegel)', () => flags.mirrorSeen);
    await sleep(2.2);
  }
  await say(ME(), 'Da war … nein. Ich bin einfach müde.');
  await goHome();
  endDay();
};
DAYS[5] = async () => {
  placePlayer(-4.2, -4.1, -Math.PI / 2);
  await dionArrives();
  await dayCard('TAG 5', 'Der Mann im Mantel');
  await fade(0, 900);
  flickerRate = 0.025; fearTarget = 0.05;
  say('DION', 'Morgen. Heute wird ein ruhiger Tag. Glaub ich.');
  allow.open = true; await taskEv('open', 'Dreh das Türschild um: GEÖFFNET', 'open');
  const sv = serveTask(9, { gap: 20, specials: { 4: 'mantel' } });
  waitFor(() => flags.mantelOrdered).then(async () => {
    await waitFor(() => orders.some(o => o.cust && o.cust.kind === 'mantel' && o.status === 'dion'));
    dion.mode = 'still'; dion.headLock = false; dionFace(0);
    await say('DION', 'Die Suppe … wie immer?');
    await say('DION', 'Woher … woher kennt der mich?');
    dion.mode = 'work';
  });
  waitFor(() => flags.mantelGone).then(async () => {
    await say(ME(), 'Wo ist er hin?! Da liegt eine alte Zeitung …');
    addObj('news', 'Lies die Zeitung auf dem Tisch');
    await waitFor(() => flags.news); doneObj('news');
    await say(ME(), 'Das … das ist Dion. Aber das war vor fast 30 Jahren.');
  });
  await sv;
  if (!flags.news) { addObj('news', 'Lies die Zeitung auf dem Tisch'); await waitFor(() => flags.news); doneObj('news'); await say(ME(), 'Das ist Dion … 1998?!'); }
  allow.close = true; await taskEv('close', 'Dreh das Schild um: GESCHLOSSEN', 'close');
  await cleanTask();
  dion.creepyHead = true;
  await say('DION', `Bis morgen, ${CHEF()}.`);
  await goHome();
  endDay();
};
DAYS[7] = async () => {
  placePlayer(-4.2, -4.1, -Math.PI / 2);
  dionLook('pale'); dion.root.visible = true; dion.mode = 'stare'; dion.root.position.set(4.4, 0, -5.55); dion.root.rotation.y = Math.PI; dionFace(Math.PI); dion.headLock = true;
  await dayCard('TAG 7', 'Stromausfall');
  await fade(0, 900);
  flickerRate = 0.03; fearTarget = 0.12;
  say(ME(), 'Dion? Was macht er da in der Ecke?');
  allow.talkDion = true;
  await taskEv('talk', 'Sprich mit Dion', 'talkDion');
  allow.talkDion = false;
  // Kopf dreht sich zuerst – ganz herum
  const hg = dion.model.userData.headG;
  await waitFor(() => { hg.rotation.y += 0.035; return hg.rotation.y >= Math.PI; });
  Snd.sting(); fearTarget = 0.4;
  await sleep(1.2);
  dion.root.rotation.y = 0; dion.faceYaw = 0; hg.rotation.y = 0; dion.headLock = false; fearTarget = 0.12;
  await say('DION', `Oh. Morgen, ${CHEF()}. Ich hab dich gar nicht gehört.`);
  dion.mode = 'work'; dion.extraT7 = 2;
  await openClose(8, { gap: 20 });
  addObj('clean', 'Räum auf');
  await sleep(3);
  // Stromausfall
  power = false; Snd.switchOff(); flashOn = true; fearTarget = 0.45; Snd.drone(0.6);
  dion.root.visible = false; dion.mode = 'off';
  await say(ME(), 'Stromausfall?! Ich mach mein Handylicht an …');
  setTimeout(() => Snd.whisper(), 2500); setTimeout(() => Snd.knock(), 7000);
  allow.fuse = true;
  await taskEv('fuse', 'Geh zum Sicherungskasten (Küche, linke Wand)', 'fuse');
  power = true; flashOn = false; Snd.click(); fearTarget = 0.1; Snd.drone(0.1);
  await jumpscare('dion', 550);
  // Dion steht direkt hinter dir
  dion.root.visible = true; dion.mode = 'still';
  dion.root.position.set(P.x + Math.sin(P.yaw) * 1.0, 0, P.z + Math.cos(P.yaw) * 1.0);
  dion.root.rotation.y = Math.atan2(P.x - dion.root.position.x, P.z - dion.root.position.z); dion.faceYaw = dion.root.rotation.y;
  await sleep(1.5);
  await say('DION', `Alles okay, ${CHEF()}? Du siehst blass aus.`);
  dion.mode = 'work';
  await cleanTask();
  await goHome();
  endDay();
};
DAYS[9] = async () => {
  placePlayer(-4.2, -4.1, -Math.PI / 2);
  await dayCard('TAG 9', 'Keine Gesichter');
  await fade(0, 900);
  flickerRate = 0.035; fearTarget = 0.15; Snd.drone(0.2);
  setFace(avatar, 'blank');
  const dn = textPlane(0.25, 0.18, ['Bin heute', 'nicht da.', '– D.'], { bg: '#efe8c8', fg: '#333', fs: 9 });
  dn.rotation.x = -Math.PI / 2; dn.position.set(1.2, 1.06, 0.15); R.R.add(dn); ghosts.push(dn);
  W.addIA(dn, () => 'Zettel lesen', () => showNote('<h3>Zettel</h3>Bin heute nicht da. Tut mir leid.\nIch muss etwas zu Ende bringen.\n\n– D.').then(() => fire('dnote')));
  say(ME(), 'Kein Dion heute? Ich bin Kellner' + (S.char.g === 'f' ? 'in' : '') + ', kein Koch … egal, dann koch ich eben selbst.');
  await taskEv('dnote', 'Lies den Zettel an der Durchreiche', 'dnote');
  setTimeout(() => { Snd.radio(3); say('RADIO', '… Samstag, der 14. März 1998 … Sturmwarnung für die ganze Region …', 4); }, 4000);
  await openClose(7, { gap: 22, kind: 'faceless' });
  await say(ME(), 'Die hatten keine … Gesichter. Ich will nur noch nach Hause.');
  await cleanTask();
  R.jacket.visible = true; allow.jacket = true;
  await say(ME(), 'Moment. Dions Jacke hängt da am Haken.');
  await taskEv('jacket', 'Durchsuche Dions Jacke (Küche)', 'jacket');
  await say(ME(), 'Ein alter Schlüssel. Anhänger: „KÜHLRAUM“.');
  allow.cold = true;
  await taskEv('cold', 'Öffne den Kühlraum', 'cold');
  await waitFor(() => { R.coldDoor.rotation.y += 0.02; return R.coldDoor.rotation.y >= 1.5; });
  fearTarget = 0.3; Snd.drone(0.5);
  await taskEv('diary', 'Untersuche den Kühlraum', 'diary');
  await say(ME(), 'Dion … du bist nie hier rausgekommen.');
  await sleep(1);
  // Cliffhanger
  power = false; Snd.slam(); fearTarget = 0.8; flashOn = false;
  await sleep(1.2);
  await say('DION', 'Du hättest nicht reingehen sollen.', 2.6);
  await jumpscare('dion', 1000);
  await fade(1, 400);
  S.day = LAST_DAY; save();
  setTimeout(() => startDay(LAST_DAY), 1200);
};
DAYS[10] = async () => { // FINALE
  finale.active = true;
  placePlayer(5.6, -2.6, Math.PI / 2 + 0.6);
  scene.background.set('#05080a'); scene.fog.color.set('#05080a'); scene.fog.near = 2; scene.fog.far = 13;
  ambBase = 0.25; lightMult = 0.6; flickerRate = 0.12; power = true; setGroup('anbau', true);
  R.coldDoor.rotation.y = 1.5; R.coldCol.on = false; flags.coldOpen = true;
  R.table7.visible = true; R.herbs.visible = true; R.recipe.visible = true;
  setFace(avatar, 'dark');
  // Schatten-Gäste an allen Tischen
  TABLES.filter(t => t.active).forEach(t => {
    const s = makePerson({ skin: '#111', shirt: '#0a0a0a', pants: '#050505', hair: '#000', face: 'blank', hairStyle: pick(['short', 'long']) });
    s.position.set(t.seat.x, 0, t.seat.z); s.rotation.y = Math.PI; animPerson(s, 0, 0, true); scene.add(s); ghosts.push(s);
  });
  await dayCard('NACHT', 'Die letzte Bestellung');
  await fade(0, 1200);
  dionLook('dark'); dion.root.visible = true; dion.root.position.set(8.6, 0, 7.2); dion.mode = 'stalk';
  buildGraph();
  Snd.drone(0.7);
  say('DION', `Bring es zu Ende, ${NAME()} … oder bleib hier. Für immer.`, 4);
  addObj('i1', 'Hol Kartoffeln (Kühlraum)');
  addObj('i2', 'Hol Kräuter (Anbau, Tisch 8)');
  addObj('i3', 'Hol Dions Rezeptkarte (Bad)');
  await waitFor(() => { if (inv.has('Kartoffeln')) doneObj('i1'); if (inv.has('Kräuter')) doneObj('i2'); if (inv.has('Rezept')) doneObj('i3'); return inv.size >= 3; });
  await say(ME(), 'Ich hab alles. Jetzt kochen!');
  await taskEv('cook', 'Koch Dions Suppe am Herd', 'cookStart');
  addObj('wait', 'Überlebe, bis die Suppe fertig ist');
  await waitFor(() => APP.stove.state && APP.stove.state.t >= APP.stove.state.cook); doneObj('wait');
  await taskEv('take', 'Nimm die Suppe vom Herd', 'soupTaken');
  await taskEv('serve7', 'Servier die Suppe an Tisch 7', 'served7');
  // Erlösung
  finale.calm = true; Snd.heart(0); Snd.drone(0); flickerRate = 0; fearTarget = 0;
  ghosts.forEach(g => { if (g.userData && g.userData.legs) g.visible = false; });
  await fade(1, 600);
  dionLook('chef'); dion.mode = 'end'; dion.sitting = true;
  dion.root.position.set(0, 0, 5.15); dion.root.rotation.y = 0; dion.faceYaw = 0;
  dion.model.userData.armsFixed = false;
  placePlayer(0, 7.4, 0); P.pitch = -0.25;
  lightMult = 1; ambBase = 0.6; warm = 1; scene.fog.near = 6; scene.fog.far = 22;
  setFace(avatar, 'normal');
  await fade(0, 1200);
  Snd.music(true, 0);
  await say('DION', 'Das … schmeckt genau wie damals.');
  await say('DION', `Danke, ${NAME()}. Jetzt ist meine Schicht endlich vorbei.`);
  await say('DION', 'Pass gut auf die Sonne auf.');
  // Dion verblasst
  dion.model.traverse(o => { if (o.material) [].concat(o.material).forEach(m => { m.transparent = true; }); });
  let op = 1;
  await waitFor(() => { op -= 0.006; dion.model.traverse(o => { if (o.material) [].concat(o.material).forEach(m => m.opacity = Math.max(0, op)); }); return op <= 0; });
  dion.root.visible = false;
  await sleep(1.5);
  await fade(1, 1500);
  await showPhone('Mama ❤️', ['Guten Morgen, Schatz! ☀️', 'Oma geht es wieder besser. Wir kommen morgen nach Hause!', 'Wie war es im Restaurant? Ist irgendwas passiert? 😊']);
  S.done = true; save();
  showEnding();
};
function showEnding() {
  mode = 'end'; hud.classList.add('hidden'); document.body.classList.remove('playing');
  $('endTitle').textContent = 'ENDE';
  $('endTxt').textContent = `Dions letzte Bestellung ist serviert.\nDas Restaurant „Sonne“ ist wieder ein ganz normales Restaurant.\n\nVerdient: ${S.earned} €   ·   Gäste bedient: ${S.served}\nGeheimnisse gefunden: ${(S.secrets || []).length}/${SECRET_DEF.length}${(S.secrets || []).length >= SECRET_DEF.length ? '\n\nDu kennst die ganze Wahrheit: In jener Nacht hat Karl den Kühlraum abgeschlossen.' : ''}\n\nDanke fürs Spielen, ${NAME()}!`;
  $('ending').classList.remove('hidden'); Snd.music(false);
  $('fade').style.opacity = 0;
}
$('endBtn').onclick = () => { $('ending').classList.add('hidden'); openMenu(); };

// Spiegel-Schreck (Tag 5)
function updateMirrorEvent(dt) {
  if (!flags.mirrorArmed || flags.mirrorSeen) return;
  if (P.x > -5.2 || P.z < 4) return;
  const fx = -Math.sin(P.yaw), fz = -Math.cos(P.yaw);
  const tx = -7.9 - P.x, tz = 6 - P.z, l = Math.hypot(tx, tz);
  if ((fx * tx + fz * tz) / l > 0.85 && l < 3) {
    flags.mirrorSeen = true;
    mirrorGhost.visible = true;
    mirrorGhost.position.set(P.x + Math.sin(P.yaw) * 0.9, 0, P.z + Math.cos(P.yaw) * 0.9);
    mirrorGhost.rotation.y = P.yaw + Math.PI;
    Snd.sting(); fearTarget = Math.max(fearTarget, 0.5);
    setTimeout(() => { mirrorGhost.visible = false; fearTarget = 0.05; jumpscare('dion', 600); }, 1400);
  }
}

// ---------- Laden-Upgrades ----------
function applyDeco() {
  const anb = (g) => g.children.forEach(c => { if (c.userData.anbau) c.visible = !!S.anbau; });
  R.chand.visible = !!S.upg.chand; anb(R.chand);
  R.aqua.visible = !!S.upg.aqua; R.aquaCol.on = !!S.upg.aqua; NAV.dirty = true;
  R.curtains.visible = !!S.upg.curtains; anb(R.curtains);
  R.rugs.visible = !!S.upg.rugs; anb(R.rugs);
  R.cushions.visible = !!S.upg.cushions;
}
const UPG = [
  { id: 'anbau', name: 'ANBAU (Restaurant vergrößern)', desc: 'Durchbruch zum Nebenraum: ein ganzer neuer Gastraum mit 3 Tischen!', cost: () => 150, owned: () => !!S.anbau },
  { id: 'tables', name: 'Neuer Tisch', desc: 'Mehr Platz für mehr Gäste gleichzeitig.', cost: () => [0, 0, 40, 70, 100][S.upg.tables], owned: () => S.upg.tables >= 5, lvl: () => `${S.upg.tables}/5` },
  { id: 'fryer', name: 'Fritteuse', desc: 'Neues Gericht: Pommes (5 €). Mehr Auswahl.', cost: () => 60 },
  { id: 'oven', name: 'Pizzaofen', desc: 'Neues Gericht: Pizza (12 €). Bringt viel Geld!', cost: () => 140 },
  { id: 'decor', name: 'Pflanzen & Deko', desc: 'Gemütlicher. Gäste geben mehr Trinkgeld.', cost: () => 50 },
  { id: 'juke', name: 'Musikbox', desc: 'Musik! Gäste haben mehr Geduld.', cost: () => 80 },
  { id: 'lamps', name: 'Neue Lampen', desc: 'Heller. Angeblich weniger gruselig.', cost: () => 45 },
  { id: 'shoes', name: 'Bequeme Schuhe', desc: 'Du läufst schneller.', cost: () => 35 },
  { id: 'neon', name: 'Leuchtreklame', desc: 'Gäste kommen öfter.', cost: () => 90 },
  { id: 'terrace', name: 'Terrassentisch', desc: 'Tisch mit Sonnenschirm draußen vor dem Laden.', cost: () => [60, 80, 100][S.upg.terrace || 0], owned: () => (S.upg.terrace || 0) >= 3, lvl: () => `${S.upg.terrace || 0}/3` },
  { id: 'coffee', name: 'Kaffeemaschine', desc: 'Neues Getränk an der Bar: Kaffee (3 €).', cost: () => 50 },
  { id: 'cloth', name: 'Tischdecken', desc: 'Schöner! Etwas mehr Trinkgeld.', cost: () => 40 },
  { id: 'flowers', name: 'Blumen auf den Tischen', desc: 'Schöner! Etwas mehr Trinkgeld.', cost: () => 35 },
  { id: 'paint', name: 'Neue Wandfarbe', desc: 'Warme Farben statt grau. Mehr Trinkgeld.', cost: () => 60 },
  { id: 'floor', name: 'Holzboden', desc: 'Echter Holzboden im Gastraum. Mehr Trinkgeld.', cost: () => 80 },
  { id: 'pics', name: 'Bilder an den Wänden', desc: 'Gemälde für den Gastraum. Mehr Trinkgeld.', cost: () => 30 },
  { id: 'fairy', name: 'Lichterkette', desc: 'Bunte Lichter unter der Decke. Mehr Trinkgeld.', cost: () => 45 },
  { id: 'chand', name: 'Kronleuchter', desc: 'Glitzernde Leuchter über den Tischen. Mehr Trinkgeld.', cost: () => 70 },
  { id: 'aqua', name: 'Aquarium', desc: 'Bunte Fische an der Wand. Mehr Trinkgeld.', cost: () => 90 },
  { id: 'curtains', name: 'Vorhänge', desc: 'Rote Samtvorhänge an den Fenstern. Mehr Trinkgeld.', cost: () => 40 },
  { id: 'rugs', name: 'Teppiche', desc: 'Weiche Teppiche im Gastraum. Mehr Trinkgeld.', cost: () => 55 },
  { id: 'cushions', name: 'Polster für die Stühle', desc: 'Bequeme Stühle. Mehr Trinkgeld.', cost: () => 50 },
];
function openShop() {
  openModal('shop'); hud.classList.add('hidden');
  $('summary').innerHTML = `TAG ${S.day} GESCHAFFT<br>Verdient heute: <b>${day.earned} €</b> · Gäste bedient: ${day.served} · Gegangen: ${day.lost}`;
  renderShop();
  $('shop').classList.remove('hidden');
  $('fade').style.opacity = 0;
}
function renderShop() {
  $('shopMoney').textContent = 'Kasse: ' + S.money + ' €';
  $('shopGrid').innerHTML = '';
  UPG.forEach(u => {
    const owned = u.owned ? u.owned() : S.upg[u.id];
    const cost = owned ? 0 : u.cost();
    const d = document.createElement('div'); d.className = 'card' + (owned ? ' own' : '');
    d.innerHTML = `<b>${u.name}${u.lvl ? ' · ' + u.lvl() : ''}</b><small>${u.desc}</small>`;
    const b = document.createElement('button'); b.className = 'btn';
    b.textContent = owned ? 'GEKAUFT' : `KAUFEN · ${cost} €`; b.disabled = owned || S.money < cost;
    b.onclick = () => {
      if (S.money < cost) return;
      S.money -= cost; if (u.id === 'anbau') { S.anbau = true; openAnbau(W, R); setupTables(); setGroup('anbau', true); applyDeco(); } else if (u.id === 'tables') S.upg.tables++; else if (u.id === 'terrace') S.upg.terrace = (S.upg.terrace || 0) + 1; else S.upg[u.id] = true;
      Snd.cash(); save(); renderShop();
    };
    d.appendChild(b); $('shopGrid').appendChild(d);
  });
}
$('shopNext').onclick = () => {
  $('shop').classList.add('hidden'); modal = null;
  S.day++; save();
  $('fade').style.opacity = 1;
  startDay(S.day);
  if (!isMobile) canvas.requestPointerLock?.();
};

// ---------- Fassade von außen gestalten ----------
const FAC_PRICE = { logo: 20, scheme: 15, wall: 30, awning: 20 };
const FAC_EXTRA = [
  { id: 'boxes', name: 'Blumenkästen', cost: 30 }, { id: 'plants', name: 'Pflanzkübel an der Tür', cost: 25 }, { id: 'lights', name: 'Lichterkette an der Fassade', cost: 35 },
];
W.addIA(R.paintKit, () => finale.active ? null : 'Fassade gestalten (Logo, Name, Farben)', () => openFacade());
function openFacade() {
  openModal('facade');
  placePlayer(1.6, 13.2, 0.08); P.pitch = 0.12;
  camera.position.set(P.x, P.eye, P.z); camera.rotation.set(P.pitch, P.yaw, 0, 'YXZ');
  renderFacade(); $('facade').classList.remove('hidden');
}
function facBuy(key, val, cost) {
  const e = EXT(); if (e[key] === val) return;
  if (S.money < cost) { Snd.error(); toast('Nicht genug Geld!', '#ff8d80'); return; }
  S.money -= cost; e[key] = val; updateMoney(); Snd.cash(); save(); applyFacade(R, e); renderFacade();
}
function renderFacade() {
  const e = EXT(), box = $('facRows'); box.innerHTML = '';
  $('facMoney').textContent = 'Kasse: ' + S.money + ' €';
  const row = (title, price) => { const d = document.createElement('div'); d.className = 'frow'; d.innerHTML = `<b>${title}</b>${price ? ` <small>je ${price} €</small>` : ''}`; const o = document.createElement('div'); o.className = 'opts'; d.appendChild(o); box.appendChild(d); return o; };
  const opt = (parent, label, cur, onClick, style) => { const b = document.createElement('button'); b.className = 'opt' + (cur ? ' cur' : ''); b.innerHTML = label; if (style) b.style.cssText = style; b.onclick = onClick; parent.appendChild(b); return b; };
  const n = row('Name auf dem Schild (gratis)', 0);
  const inp = document.createElement('input'); inp.id = 'facName'; inp.maxLength = 20; inp.value = e.name;
  inp.oninput = () => { e.name = inp.value.toUpperCase().replace(/[^A-ZÄÖÜ0-9 &'.!-]/g, '').slice(0, 20) || 'RESTAURANT'; applyFacade(R, e); save(); };
  inp.onkeydown = (ev) => ev.stopPropagation(); inp.onkeyup = (ev) => ev.stopPropagation();
  n.appendChild(inp);
  const l = row('Logo', FAC_PRICE.logo);
  LOGOS.forEach(id => {
    const c = document.createElement('canvas'); c.width = c.height = 34; const g = c.getContext('2d'); const sc = SIGN_SCHEMES[e.scheme] || SIGN_SCHEMES[0];
    g.fillStyle = sc.bg; g.fillRect(0, 0, 34, 34); drawLogo(g, id, 3, 3, 28, sc.fg);
    const b = opt(l, '', e.logo === id, () => facBuy('logo', id, FAC_PRICE.logo)); b.title = LOGO_NAMES[id]; b.appendChild(c);
  });
  const sc = row('Schild-Farbe', FAC_PRICE.scheme);
  SIGN_SCHEMES.forEach((x, i) => opt(sc, x.name, e.scheme === i, () => facBuy('scheme', i, FAC_PRICE.scheme), `background:${x.bg};color:${x.fg}`));
  const w = row('Fassadenfarbe', FAC_PRICE.wall);
  FACADE_COLS.forEach((x, i) => opt(w, x.name, e.wall === i, () => facBuy('wall', i, FAC_PRICE.wall), x.brick ? 'background:repeating-linear-gradient(0deg,#8a3a2a 0 6px,#c8b8a0 6px 7px);color:#fff' : `background:${x.col};color:#222`));
  const a = row('Markise', FAC_PRICE.awning);
  AWNING_COLS.forEach((x, i) => opt(a, x.name, e.awning === i, () => facBuy('awning', i, FAC_PRICE.awning), `background:repeating-linear-gradient(90deg,${x.col} 0 8px,#efe6d0 8px 16px);color:#111;font-weight:bold`));
  const ex = row('Extras (locken mehr Gäste an)', 0);
  FAC_EXTRA.forEach(x => opt(ex, e[x.id] ? x.name + ' ✓' : `${x.name} · ${x.cost} €`, e[x.id], () => facBuy(x.id, true, x.cost)));
}
$('facDone').onclick = () => { $('facade').classList.add('hidden'); closeModal(); };

// ---------- Hauptmenü mit Charakter-Vorschau ----------
let menuAvatar = null, menuDion = null, menuT = 0;
function buildMenuAvatar() {
  if (menuAvatar) scene.remove(menuAvatar);
  menuAvatar = makePerson(lookOf(S.char)); menuAvatar.position.set(1.0, 0, 5.2); scene.add(menuAvatar);
  $('mnName').textContent = ME(); $('mnRole').textContent = (S.char.g === 'f' ? 'KELLNERIN' : 'KELLNER') + ' · ' + EXT().name;
}
function swatches(id, list, key) {
  const el = $(id); el.innerHTML = '';
  list.forEach((c, i) => {
    const b = document.createElement('button'); b.className = 'sw' + (S.char[key] === i ? ' sel' : ''); b.style.background = c;
    b.onclick = () => { S.char[key] = i; buildMenuUI(); buildMenuAvatar(); Snd.init(); Snd.click(); };
    el.appendChild(b);
  });
}
function buildMenuUI() {
  document.querySelectorAll('#pGender .pick').forEach(b => b.classList.toggle('sel', b.dataset.g === S.char.g));
  swatches('pSkin', SKINS, 'skin'); swatches('pHair', HAIRS, 'hair'); swatches('pShirt', SHIRTS, 'shirt');
  const st = $('pStyle'); st.innerHTML = '';
  STYLES[S.char.g].forEach((s, i) => {
    const b = document.createElement('button'); b.className = 'pick' + (S.char.style === i ? ' sel' : ''); b.textContent = STYLE_NAMES[s];
    b.onclick = () => { S.char.style = i; buildMenuUI(); buildMenuAvatar(); Snd.init(); Snd.click(); };
    st.appendChild(b);
  });
  const sv = loadSave();
  const can = !!(sv && sv.day >= 1 && !sv.done);
  $('contBtn').disabled = !can; $('contInfo').textContent = can ? '· ' + (sv.day >= LAST_DAY ? 'NACHT' : 'TAG ' + sv.day) : '';
}
// Menü-Seiten: Titel, Charakter, Einstellungen, Infos
let menuPanel = 'pTitle', settingsInGame = false;
function showPanel(id) {
  menuPanel = id;
  ['pTitle', 'pChar', 'pSettings', 'pInfo'].forEach(p => $(p).classList.toggle('hidden', p !== id));
  $('menuName').classList.toggle('hidden', id !== 'pChar' || settingsInGame);
  if (menuAvatar) menuAvatar.visible = id === 'pChar';
  if (id === 'pSettings') renderSettings();
}
document.querySelectorAll('#menu [data-back]').forEach(b => b.onclick = () => { Snd.click(); showPanel(b.dataset.back); });
function renderSettings() {
  $('volSlider').value = Math.round(SETTINGS.vol * 100); $('volVal').textContent = Math.round(SETTINGS.vol * 100);
  $('sensSlider').value = Math.round(SETTINGS.sens * 100);
  $('musOn').classList.toggle('sel', SETTINGS.music); $('musOff').classList.toggle('sel', !SETTINGS.music);
  $('sfxOn').classList.toggle('sel', SETTINGS.sfx); $('sfxOff').classList.toggle('sel', !SETTINGS.sfx);
  document.querySelectorAll('#gfxRow .pick').forEach(b => b.classList.toggle('sel', b.dataset.q === SETTINGS.gfx));
}
function applyAudio() { Snd.configure({ vol: SETTINGS.vol, music: SETTINGS.music, sfx: SETTINGS.sfx }); saveSettings(); renderSettings(); }
$('volSlider').oninput = e => { SETTINGS.vol = e.target.value / 100; applyAudio(); };
$('volSlider').onchange = () => Snd.click();
$('sensSlider').oninput = e => { SETTINGS.sens = e.target.value / 100; saveSettings(); };
$('musOn').onclick = () => { SETTINGS.music = true; applyAudio(); Snd.click(); };
$('musOff').onclick = () => { SETTINGS.music = false; applyAudio(); Snd.click(); };
$('sfxOn').onclick = () => { SETTINGS.sfx = true; applyAudio(); Snd.click(); };
$('sfxOff').onclick = () => { SETTINGS.sfx = false; applyAudio(); Snd.click(); };
document.querySelectorAll('#gfxRow .pick').forEach(b => b.onclick = () => { setGfx(b.dataset.q); renderSettings(); Snd.click(); });
function openSettings(inGame) {
  settingsInGame = !!inGame;
  if (inGame) { $('menu').classList.remove('hidden'); $('menu').classList.add('inGame'); modal = 'settings'; }
  showPanel('pSettings');
}
$('setBack').onclick = () => {
  Snd.click();
  if (settingsInGame) { settingsInGame = false; $('menu').classList.add('hidden'); $('menu').classList.remove('inGame'); $('pause').classList.remove('hidden'); modal = 'pause'; showPanel('pTitle'); return; }
  showPanel('pTitle');
};
$('startBtn').onclick = () => { Snd.click(); showPanel('pChar'); };
$('setBtn').onclick = () => { Snd.click(); openSettings(false); };
$('infoBtn').onclick = () => { Snd.click(); showPanel('pInfo'); };
document.querySelectorAll('.mbtn').forEach(b => b.addEventListener('pointerenter', () => { if (!b.disabled) Snd.tick(); }));
document.querySelectorAll('#pGender .pick').forEach(b => b.onclick = () => { S.char.g = b.dataset.g; S.char.style = 0; buildMenuUI(); buildMenuAvatar(); Snd.init(); Snd.click(); });
function openMenu() {
  mode = 'menu'; modal = 'menu'; unlock();
  hud.classList.add('hidden'); document.body.classList.remove('playing');
  resetDay();
  const sv = loadSave(); if (sv) S.char = { ...sv.char };
  dion.root.visible = false;
  // dunkle Gestalt in der Durchreiche
  if (!menuDion) { menuDion = makePerson({ skin: '#bdb8aa', hair: '#111', shirt: '#e9e9df', apron: true, hat: 'chef', face: 'dark' }); scene.add(menuDion); }
  menuDion.visible = true; menuDion.position.set(1.4, 0, -1.2);
  setGroup('kitchen', true); flickerRate = 0.08;
  buildMenuUI(); buildMenuAvatar();
  $('menu').classList.remove('hidden', 'leaving', 'inGame'); settingsInGame = false; showPanel('pTitle');
  Snd.theme(true); menuCamPos = null;
  $('fade').style.opacity = 0;
}
function leaveMenu() {
  if (menuAvatar) { scene.remove(menuAvatar); menuAvatar = null; }
  if (menuDion) menuDion.visible = false;
  modal = null;
}
// Vollbild/Maus müssen direkt im Klick angefragt werden
function grabInput() {
  if (isMobile) { try { document.documentElement.requestFullscreen?.()?.then?.(() => screen.orientation?.lock?.('landscape').catch(() => {})).catch?.(() => {}); } catch (e) {} }
  else canvas.requestPointerLock?.();
}
// Atmosphärischer Übergang: Licht flackert, Bild stört, Flüstern – dann Schwärze
let leaving = false;
async function menuTransition() {
  leaving = true; Snd.init(); Snd.theme(false);
  $('menu').classList.add('leaving');
  Snd.whisper(); flicker(null, 1.3); glitchFx(0.7);
  if (menuDion) { menuDion.visible = true; menuDion.position.set(0.6, 0, 3.4); menuDion.rotation.y = 0; }
  await new Promise(r => setTimeout(r, 650));
  Snd.sub(); glitchFx(1); $('fade').style.transition = 'opacity 1s'; $('fade').style.opacity = 1;
  await new Promise(r => setTimeout(r, 1050));
  $('fade').style.transition = ''; leaving = false;
}
async function startGame(fresh) {
  Snd.init(); Snd.theme(false); worldDirty = true;
  const ch = { ...S.char };
  if (fresh) { S = freshState(ch); save(); }
  else { const sv = loadSave(); if (sv) { S = sv; S.char = ch; save(); } }
  leaveMenu();
  $('menu').classList.add('hidden'); $('menu').classList.remove('leaving');
  $('fade').style.opacity = 1;
  if (!isMobile && !locked) canvas.requestPointerLock?.();
  startDay(S.day);
}
$('newBtn').onclick = () => {
  const sv = loadSave();
  if (sv && sv.day >= 1 && !sv.done && !confirm('Neues Spiel starten? Dein alter Spielstand wird überschrieben.')) return;
  if (worldDirty) { freshRestart(); return; }
  if (leaving) return; grabInput(); menuTransition().then(() => startGame(true));
};
$('contBtn').onclick = () => { if (leaving || $('contBtn').disabled) return; grabInput(); menuTransition().then(() => startGame(false)); };
let menuCamPos = null; const menuLook = new THREE.Vector3(), menuLookT = new THREE.Vector3(), menuPosT = new THREE.Vector3();
function menuCam(dt) {
  menuT += dt;
  // Titel: langsame Fahrt durch den dunklen Gastraum Richtung Durchreiche – Charakter: Blick auf die eigene Figur
  if (menuPanel === 'pChar') { menuPosT.set(-0.3 + Math.sin(menuT * 0.15) * 0.2, 1.4, 7.6); menuLookT.set(0.2, 1.1, 4.6); }
  else { const k = Math.sin(menuT * 0.035) * 0.5 + 0.5;
    menuPosT.set(-2.4 + Math.sin(menuT * 0.05) * 0.9, 1.5 + Math.sin(menuT * 0.13) * 0.06, 7.3 - k * 1.6);
    menuLookT.set(1.0 + Math.sin(menuT * 0.07) * 0.6, 1.25 + Math.sin(menuT * 0.11) * 0.08, -1.0); }
  if (!menuCamPos) { menuCamPos = menuPosT.clone(); menuLook.copy(menuLookT); }
  // Stimmung: Titel dunkel und neblig, bei der Charakterwahl etwas heller
  const lit = menuPanel === 'pChar' ? 1 : 0, kl = 1 - Math.exp(-dt * 2);
  lightMult += ((lit ? 0.85 : 0.32) - lightMult) * kl; ambBase += ((lit ? 0.42 : 0.1) - ambBase) * kl;
  scene.fog.near += ((lit ? 5 : 1.5) - scene.fog.near) * kl; scene.fog.far += ((lit ? 18 : 11) - scene.fog.far) * kl;
  const kk = 1 - Math.exp(-dt * 1.6); menuCamPos.lerp(menuPosT, kk); menuLook.lerp(menuLookT, kk);
  camera.position.copy(menuCamPos); camera.lookAt(menuLook);
  if (menuAvatar) { menuAvatar.rotation.y = 0.35 + Math.sin(menuT * 0.5) * 0.4; animPerson(menuAvatar, dt, 0); }
  if (menuDion && !leaving) { menuDion.userData.headG.rotation.y = Math.sin(menuT * 0.3) * 0.2; menuDion.visible = Math.sin(menuT * 0.7) > -0.6; }
}

// ---------- Hauptschleife ----------
const SPEED = Math.max(1, +params.get('speed') || 1);
let lastT = performance.now();
let errShown = false, blackT = 0;
function showErr(msg) {
  if (errShown) return; errShown = true;
  const d = document.createElement('div');
  d.style.cssText = 'position:fixed;left:8px;right:8px;bottom:8px;z-index:70;background:#3a0000;color:#fff;font:12px monospace;padding:8px;border:1px solid #f55;white-space:pre-wrap';
  d.textContent = 'Fehler (bitte Screenshot schicken): ' + msg; d.onclick = () => d.remove(); document.body.appendChild(d);
}
window.addEventListener('error', e => showErr(e.message + ' @' + (e.filename || '').split('/').pop() + ':' + e.lineno));
window.addEventListener('unhandledrejection', e => showErr(String(e.reason && e.reason.message || e.reason)));
function loop() {
  requestAnimationFrame(loop);
  try { frame(); } catch (e) { console.error(e); showErr((e && e.message) + ' ' + ((e && e.stack) || '').split('\n')[1]); }
}
function frame() {
  const now = performance.now(), dt = Math.min(0.05, (now - lastT) / 1000); lastT = now;
  post.material.uniforms.time.value += dt;
  hands.visible = mode === 'play';
  if (mode === 'menu') { menuCam(dt); updateLights(dt); }
  else if (mode === 'play') {
    for (let k = 0; k < SPEED; k++) if (!modal) {
      GT += dt;
      updatePlayer(dt);
      updateInteract(dt);
      updateCustomers(dt);
      updateDion(dt);
      updateApps(dt); updateClock(dt);
      if (prevPZ >= 0.05 && P.z < -0.05 && P.x > 3.3 && P.x < 4.9) actScare('kitchen'); prevPZ = P.z;
      if (!S.facHint && P.z > 8.7 && S.day >= 1) { S.facHint = true; save(); say(ME(), 'Hier draußen an der Leiter kann ich die Fassade gestalten: Logo, Name, Farben …', 4); }
      updateMirrorEvent(dt);
      updateScares(dt);
      runWaiters();
      if (subT && GT > subT) { $('sub').classList.add('hidden'); subT = 0; }
      renderOrders();
    }
    updateLights(dt);
    // Sicherheitsnetz: Bildschirm darf im Spiel nicht ewig schwarz bleiben
    if (!modal && +$('fade').style.opacity >= 0.99) { blackT += dt; if (blackT > 9) { $('fade').style.opacity = 0; blackT = 0; } } else blackT = 0;
  }
  fear += (fearTarget - fear) * Math.min(1, dt * 2);
  if (!finale.active) Snd.drone(fear);
  post.material.uniforms.fear.value = fear;
  updatePsycho(dt); autoQuality(dt);
  { const U = post.material.uniforms, dt0 = Math.min(1, dt * 1.5); U.dread.value += ((mode === 'play' ? dreadLevel() : 0.15) - U.dread.value) * dt0 * 0.5; glitchV = Math.max(0, glitchV - dt * 2.2); U.glitch.value = glitchV; }
  post.material.uniforms.warm.value += (warm - post.material.uniforms.warm.value) * Math.min(1, dt);
  Snd.update(dt);
  // Spiegel nur rendern, wenn man im Bad ist
  if (mode === 'play' && P.x < -4.5 && P.z > 3.5) R.mirror.update(renderer, scene, camera);
  renderer.setRenderTarget(rt); renderer.render(scene, camera);
  renderer.setRenderTarget(null); renderer.render(postScene, postCam);
}

// ---------- Start ----------
$('loadTxt').textContent = 'BEREIT';
const sv0 = loadSave(); if (sv0) S = sv0;
openMenu();
let worldDirty = false;
// Nach „Ganz von vorne“: Spiel startet sofort beim Prolog (ein Tipp nötig für Ton/Vollbild)
if ((() => { try { return sessionStorage.getItem('lb_fresh'); } catch (e) { return null; } })()) {
  try { sessionStorage.removeItem('lb_fresh'); } catch (e) {}
  const go = document.createElement('div'); go.id = 'freshGo';
  go.style.cssText = 'position:fixed;inset:0;z-index:80;background:#000;color:#cfe8c4;display:flex;align-items:center;justify-content:center;flex-direction:column;font:bold 22px monospace;cursor:pointer;text-align:center';
  go.innerHTML = '<div style="font-size:13px;opacity:.6;margin-bottom:14px">NEUES SPIEL</div>▶ ' + (isMobile ? 'Tippen' : 'Klicken') + ' zum Starten';
  go.onclick = () => { go.remove(); grabInput(); startGame(true); }; document.body.appendChild(go);
  $('splash').classList.add('hidden');
}
// Startbildschirm: ein Klick schaltet Ton/Musik frei und blendet das Titelmenü ein
$('splashVerb').textContent = isMobile ? 'TIPPEN' : 'KLICKEN';
function splashGo() {
  const sp = $('splash'); if (sp.classList.contains('gone')) return;
  Snd.init(); Snd.theme(true); Snd.sub(); flicker(null, 0.6);
  if (isMobile) grabInput();
  sp.classList.add('gone'); setTimeout(() => sp.classList.add('hidden'), 1300);
}
$('splash').addEventListener('click', splashGo);
addEventListener('keydown', e => { if (!$('splash').classList.contains('gone') && !$('splash').classList.contains('hidden') && (e.code === 'Enter' || e.code === 'Space')) splashGo(); });
loop();
// Testhilfe: ?day=5 springt direkt zu Tag 5
if (params.has('day')) { const d = +params.get('day'); S = loadSave() || S; S.day = d; if (d >= 3) S.dion = true; if (d >= 5) S.anbau = true; leaveMenu(); $('splash').classList.add('hidden'); $('menu').classList.add('hidden'); Snd.theme(false); startDay(d); }
window.__game = { get S() { return S; }, P, W, startDay, get day() { return day; }, custs: () => custs, orders: () => orders, fire, flags: () => flags,
  get modal() { return modal; }, ev: (c) => eval(c), get mode() { return mode; }, objs: () => objs, closeNote, get hand() { return P.hand; }, spills: () => spills, passPlates: () => passPlates, dion, inv };
