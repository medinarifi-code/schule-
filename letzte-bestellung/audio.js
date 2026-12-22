// =====================================================================
//  Sound – alles wird live mit WebAudio erzeugt (keine Sounddateien nötig)
// =====================================================================
let ctx = null, master = null, muted = false;
let humGain = null, humOsc = null, droneGain = null, droneOscs = [], sizzleGain = null, beatTimer = 0;
let musicGain = null, musicOn = false, musicT = 0, musicStep = 0, hbGain = null;
let noiseBuf = null;
let OUT = null; // Ziel für räumliche Geräusche (sonst sfxBus)
let musicBus = null, sfxBus = null;
const SET = { vol: 0.8, music: true, sfx: true };
let themeOn = false, themeT = 0, themeStep = 0;
const masterLevel = () => muted ? 0 : SET.vol;
let dreadGain = null, dreadLfo = null, dreadVol = 0, swellT = 4, duckT = 0;

function init() {
  if (ctx) { if (ctx.state === 'suspended') ctx.resume(); return; }
  const AC = window.AudioContext || window.webkitAudioContext;
  if (!AC) return;
  ctx = new AC();
  master = ctx.createGain(); master.gain.value = masterLevel(); master.connect(ctx.destination);
  musicBus = ctx.createGain(); musicBus.gain.value = SET.music ? 1 : 0; musicBus.connect(master);
  sfxBus = ctx.createGain(); sfxBus.gain.value = SET.sfx ? 1 : 0; sfxBus.connect(master);
  noiseBuf = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate);
  const d = noiseBuf.getChannelData(0);
  for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;

  // Neonröhren-Brummen
  humGain = ctx.createGain(); humGain.gain.value = 0; humGain.connect(sfxBus);
  humOsc = ctx.createOscillator(); humOsc.type = 'sawtooth'; humOsc.frequency.value = 100;
  const hf = ctx.createBiquadFilter(); hf.type = 'lowpass'; hf.frequency.value = 260;
  humOsc.connect(hf); hf.connect(humGain); humOsc.start();

  // Grusel-Drone (wird mit der Angst lauter)
  droneGain = ctx.createGain(); droneGain.gain.value = 0; droneGain.connect(musicBus);
  [55, 58.3, 82.4].forEach((f, i) => {
    const o = ctx.createOscillator(); o.type = i === 2 ? 'triangle' : 'sine'; o.frequency.value = f;
    const g = ctx.createGain(); g.gain.value = i === 2 ? 0.25 : 0.5; o.connect(g); g.connect(droneGain); o.start(); droneOscs.push(o);
  });
  const dn = noise(true); const dnf = ctx.createBiquadFilter(); dnf.type = 'bandpass'; dnf.frequency.value = 400; dnf.Q.value = 0.7;
  const dng = ctx.createGain(); dng.gain.value = 0.15; dn.connect(dnf); dnf.connect(dng); dng.connect(droneGain);

  // Brutzeln am Herd
  sizzleGain = ctx.createGain(); sizzleGain.gain.value = 0; sizzleGain.connect(sfxBus);
  const sn = noise(true); const sf = ctx.createBiquadFilter(); sf.type = 'highpass'; sf.frequency.value = 3000;
  sn.connect(sf); sf.connect(sizzleGain);

  musicGain = ctx.createGain(); musicGain.gain.value = 0.0; musicGain.connect(musicBus);
  hbGain = ctx.createGain(); hbGain.gain.value = 0; hbGain.connect(sfxBus);
  // Bedrohliche Hintergrund-Musik: tiefer, pulsierender Bass + Wind
  dreadGain = ctx.createGain(); dreadGain.gain.value = 0; dreadGain.connect(musicBus);
  const trem = ctx.createGain(); trem.gain.value = 0.6; trem.connect(dreadGain);
  dreadLfo = ctx.createOscillator(); dreadLfo.frequency.value = 0.35; const lg = ctx.createGain(); lg.gain.value = 0.4; dreadLfo.connect(lg); lg.connect(trem.gain); dreadLfo.start();
  [36.7, 38.1, 73.4].forEach((fr, i) => { const o = ctx.createOscillator(); o.type = i === 2 ? 'triangle' : 'sine'; o.frequency.value = fr; const g = ctx.createGain(); g.gain.value = i === 2 ? 0.12 : 0.5; o.connect(g); g.connect(trem); o.start(); });
  const wn = noise(true); const wf = ctx.createBiquadFilter(); wf.type = 'lowpass'; wf.frequency.value = 280; wf.Q.value = 2;
  const wlfo = ctx.createOscillator(); wlfo.frequency.value = 0.07; const wlg = ctx.createGain(); wlg.gain.value = 160; wlfo.connect(wlg); wlg.connect(wf.frequency); wlfo.start();
  const wg = ctx.createGain(); wg.gain.value = 0.5; wn.connect(wf); wf.connect(wg); wg.connect(dreadGain);
}

function noise(loop) {
  const s = ctx.createBufferSource(); s.buffer = noiseBuf; s.loop = !!loop;
  if (loop) s.start(0, Math.random() * 1.5);
  return s;
}
function env(g, t, a, peak, dec) {
  g.gain.setValueAtTime(0.0001, t);
  g.gain.exponentialRampToValueAtTime(peak, t + a);
  g.gain.exponentialRampToValueAtTime(0.0001, t + a + dec);
}
function tone(freq, dur, type = 'sine', vol = 0.3, when = 0, slide = 0, dest = OUT || sfxBus) {
  if (!ctx) return;
  const t = ctx.currentTime + when;
  const o = ctx.createOscillator(); o.type = type; o.frequency.setValueAtTime(freq, t);
  if (slide) o.frequency.exponentialRampToValueAtTime(Math.max(20, freq + slide), t + dur);
  const g = ctx.createGain(); env(g, t, 0.01, vol, dur);
  o.connect(g); g.connect(dest); o.start(t); o.stop(t + dur + 0.05);
}
function burst(dur, vol, ftype, freq, when = 0, q = 1) {
  if (!ctx) return;
  const t = ctx.currentTime + when;
  const s = noise(false); const f = ctx.createBiquadFilter(); f.type = ftype; f.frequency.value = freq; f.Q.value = q;
  const g = ctx.createGain(); env(g, t, 0.005, vol, dur);
  s.connect(f); f.connect(g); g.connect(OUT || sfxBus); s.start(t); s.stop(t + dur + 0.05);
}
// Langsam anschwellender Ton (für Bedrohungs-Musik)
function swell(freq, dur, vol, type = 'sawtooth', dest = dreadGain) {
  if (!ctx) return; const t = ctx.currentTime;
  const o = ctx.createOscillator(); o.type = type; o.frequency.setValueAtTime(freq, t); o.frequency.linearRampToValueAtTime(freq * (Math.random() < 0.5 ? 0.97 : 1.03), t + dur);
  const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = 900;
  const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(vol, t + dur * 0.6); g.gain.linearRampToValueAtTime(0.0001, t + dur);
  o.connect(f); f.connect(g); g.connect(dest); o.start(t); o.stop(t + dur + 0.1);
}

// Musikbox-Melodie (fröhlich, später schief)
const MEL = [523, 659, 784, 659, 587, 698, 880, 698, 523, 659, 784, 1046, 988, 784, 659, 587];
let musicDetune = 0;
const THEME = [523, 622, 784, 622, 587, 698, 830, 698, 523, 622, 784, 1046, 932, 784, 622, 587];

export const Snd = {
  init,
  get on() { return !muted; },
  toggle() { muted = !muted; if (master) { master.gain.cancelScheduledValues(ctx.currentTime); master.gain.value = masterLevel(); } return !muted; },
  // Einstellungen: Lautstärke 0..1, Musik an/aus, Effekte an/aus
  get settings() { return { ...SET }; },
  configure(o) { Object.assign(SET, o); if (!ctx) return; const t = ctx.currentTime;
    master.gain.cancelScheduledValues(t); master.gain.setTargetAtTime(masterLevel(), t, 0.05);
    musicBus.gain.setTargetAtTime(SET.music ? 1 : 0, t, 0.08); sfxBus.gain.setTargetAtTime(SET.sfx ? 1 : 0, t, 0.08); },
  // Menü-Thema: die Musikbox-Melodie, langsam und in Moll
  theme(on) { themeOn = on; if (on) { themeT = 0.2; } },
  // Räumlicher Klang: pan -1 (links) … 1 (rechts), dist in Metern, muffle = hinter einer Wand
  at(pan, dist, muffle, fn) {
    if (!ctx) return;
    const p = ctx.createStereoPanner ? ctx.createStereoPanner() : null;
    const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = (muffle ? 700 : 9000) / (1 + dist * 0.12);
    const g = ctx.createGain(); g.gain.value = Math.min(1.3, 2.2 / (1 + dist * 0.45));
    f.connect(g); if (p) { p.pan.value = Math.max(-1, Math.min(1, pan)); g.connect(p); p.connect(sfxBus); } else g.connect(sfxBus);
    OUT = f; try { fn(); } finally { OUT = null; }
    setTimeout(() => { try { g.disconnect(); p && p.disconnect(); } catch (e) {} }, 9000);
  },
  // Alles wird kurz still (vor einem Schreck)
  duck(sec = 1.5, level = 0.08) {
    if (!ctx || muted) return; const t = ctx.currentTime;
    master.gain.cancelScheduledValues(t); master.gain.setTargetAtTime(masterLevel() * level, t, 0.08);
    master.gain.setTargetAtTime(masterLevel(), t + sec, 0.04);
  },
  unduck() { if (!ctx) return; const t = ctx.currentTime; master.gain.cancelScheduledValues(t); master.gain.setValueAtTime(masterLevel(), t); },
  dread(v) { if (!dreadGain) return; if (Math.abs(v - dreadVol) < 0.02) return; dreadVol = v; dreadGain.gain.setTargetAtTime(v * 0.22, ctx.currentTime, 1.2); },
  hum(v) { if (humGain) humGain.gain.setTargetAtTime(v * 0.05, ctx.currentTime, 0.1); },
  drone(v) { if (droneGain) droneGain.gain.setTargetAtTime(v * 0.35, ctx.currentTime, 0.5); },
  sizzle(v) { if (sizzleGain) sizzleGain.gain.setTargetAtTime(v * 0.06, ctx.currentTime, 0.1); },
  heart(v) { hbVol = v; },
  music(on, detune = 0) { musicOn = on; musicDetune = detune; if (musicGain) musicGain.gain.setTargetAtTime(on ? 0.07 : 0, ctx.currentTime, 0.3); },
  update(dt) {
    if (!ctx) return;
    if (musicOn) {
      musicT -= dt;
      if (musicT <= 0) {
        musicT = 0.28;
        const f = MEL[musicStep % MEL.length] * (1 + (Math.random() - 0.5) * musicDetune);
        tone(f, 0.25, 'square', 0.5, 0, 0, musicGain);
        if (musicStep % 4 === 0) tone(f / 4, 0.5, 'triangle', 0.6, 0, 0, musicGain);
        musicStep++;
      }
    }
    if (themeOn) {
      themeT -= dt;
      if (themeT <= 0) {
        themeT = 0.62;
        const f = THEME[themeStep % THEME.length] / 2 * (1 + (Math.random() - 0.5) * 0.008);
        tone(f, 1.6, 'triangle', 0.075, 0, 0, musicBus); tone(f, 1.2, 'triangle', 0.03, 0.31, 0, musicBus);
        if (themeStep % 8 === 0) tone(f / 4, 4.5, 'sine', 0.14, 0, 0, musicBus);
        if (themeStep % 16 === 13) tone(f * 1.06, 2.2, 'sine', 0.035, 0.1, 0, musicBus); // schiefer Ton
        themeStep++;
      }
    }
    if (dreadVol > 0.15) {
      swellT -= dt;
      if (swellT <= 0) {
        swellT = 5 + Math.random() * 9 / dreadVol;
        const base = [622, 659, 932, 988, 1244][Math.floor(Math.random() * 5)];
        swell(base, 6 + Math.random() * 4, 0.05 * dreadVol); if (Math.random() < 0.5) swell(base * 1.06, 7, 0.035 * dreadVol);
        if (Math.random() < 0.35) swell(55, 8, 0.25 * dreadVol, 'sine');
      }
    }
    if (hbVol > 0.02) {
      beatTimer -= dt;
      if (beatTimer <= 0) {
        beatTimer = 1.1 - hbVol * 0.55;
        tone(60, 0.12, 'sine', 0.5 * hbVol, 0, -20); tone(55, 0.12, 'sine', 0.4 * hbVol, 0.18, -20);
      }
    }
  },
  step(soft) { burst(0.06, soft ? 0.05 : 0.1, 'lowpass', 500 + Math.random() * 300); },
  click() { tone(1800, 0.03, 'square', 0.15); burst(0.03, 0.15, 'highpass', 2000); },
  ding() { tone(1568, 0.9, 'sine', 0.25); tone(2093, 0.7, 'sine', 0.12, 0.01); },
  chime() { for (let i = 0; i < 4; i++) tone(2637 + (i % 2) * 320, 0.35, 'triangle', 0.07, i * 0.09); },
  bell() { tone(1318, 0.6, 'triangle', 0.18); tone(1760, 0.6, 'triangle', 0.14, 0.12); },
  cash() { tone(2600, 0.06, 'square', 0.12); burst(0.12, 0.2, 'bandpass', 3000, 0.05, 3); tone(1975, 0.5, 'sine', 0.2, 0.12); },
  tick() { tone(1400, 0.025, 'sine', 0.04); },
  pop() { tone(500, 0.08, 'sine', 0.2, 0, 400); },
  plate() { tone(2400, 0.12, 'triangle', 0.1); tone(3100, 0.1, 'triangle', 0.07, 0.02); },
  water() { burst(1.0, 0.12, 'bandpass', 900, 0, 0.6); },
  mop() { burst(0.25, 0.08, 'bandpass', 700, 0, 0.8); },
  flush() { burst(1.8, 0.18, 'lowpass', 900); },
  buzz() { tone(120, 0.15, 'sawtooth', 0.1); },
  error() { tone(220, 0.15, 'square', 0.1); tone(180, 0.2, 'square', 0.1, 0.12); },
  coin() { tone(1318, 0.08, 'square', 0.12); tone(1975, 0.25, 'square', 0.12, 0.07); },
  door() { burst(0.4, 0.15, 'lowpass', 300); tone(90, 0.3, 'sine', 0.2, 0, -30); },
  slam() { burst(0.5, 0.6, 'lowpass', 200); tone(50, 0.6, 'sine', 0.6, 0, -20); },
  knock() { for (let i = 0; i < 3; i++) { burst(0.08, 0.4, 'lowpass', 260, i * 0.22); tone(80, 0.08, 'sine', 0.3, i * 0.22); } },
  switchOff() { tone(80, 0.4, 'sawtooth', 0.25, 0, -50); burst(0.2, 0.3, 'lowpass', 400); },
  sting() {  // Schreck-Akkord
    if (!ctx) return;
    [311, 330, 466, 622, 659].forEach((f, i) => tone(f, 1.8, i % 2 ? 'sawtooth' : 'square', 0.09, 0, -f * 0.1));
    burst(0.8, 0.4, 'highpass', 1500);
  },
  scream() {
    if (!ctx) return;
    for (let i = 0; i < 6; i++) tone(400 + Math.random() * 900, 1.2, 'sawtooth', 0.12, 0, -300);
    burst(1.4, 0.7, 'bandpass', 1200, 0, 0.5);
  },
  // Heftiger Jumpscare: Knall, tiefer Bass, kreischende Stimmen, die nach oben schießen
  scream2() {
    if (!ctx) return;
    tone(55, 1.4, 'sine', 0.5, 0, -40); tone(80, 0.6, 'square', 0.18, 0, -60);
    burst(0.25, 0.9, 'lowpass', 400, 0, 0.7);
    for (let i = 0; i < 8; i++) tone(300 + Math.random() * 1400, 1.5, i % 2 ? 'sawtooth' : 'square', 0.09, 0.03, 900 + Math.random() * 900);
    burst(1.6, 0.8, 'bandpass', 2600, 0.02, 0.6); burst(1.2, 0.5, 'highpass', 5000, 0.1, 0.4);
  },
  // Schweres Atmen direkt am Ohr
  breath() { for (let i = 0; i < 3; i++) { burst(1.0, 0.16, 'bandpass', 650, i * 1.7, 1.3); burst(0.8, 0.1, 'bandpass', 480, i * 1.7 + 1.0, 1.3); } },
  // Tiefes Knurren
  growl() { if (!ctx) return; tone(46, 2.2, 'sawtooth', 0.22, 0, -8); tone(49, 2.2, 'sawtooth', 0.18, 0, 10); tone(92, 1.6, 'square', 0.05, 0.2, -20); burst(2.0, 0.3, 'lowpass', 200, 0, 3); },
  // Entfernte, unverständliche Stimmen
  voices() { for (let i = 0; i < 7; i++) { const w = i * 0.32 + Math.random() * 0.15; tone(140 + Math.random() * 90, 0.28, 'sawtooth', 0.025, w, (Math.random() - 0.5) * 40); burst(0.25, 0.03, 'bandpass', 700 + Math.random() * 900, w, 6); } },
  // Metallisches Klopfen in den Rohren
  pipe() { for (let i = 0; i < 3; i++) { tone(310 + i * 7, 0.35, 'triangle', 0.12, i * 0.45); tone(620, 0.2, 'sine', 0.05, i * 0.45); } },
  // Stuhl wird über den Boden geschoben
  scrape() { tone(95, 0.7, 'sawtooth', 0.07, 0, -35); burst(0.7, 0.12, 'bandpass', 600, 0, 3); },
  drip() { tone(1800, 0.06, 'sine', 0.08, 0, -900); },
  // Tiefer Schlag vor einem Schreck
  sub() { tone(38, 1.6, 'sine', 0.6, 0, -10); burst(0.6, 0.2, 'lowpass', 120); },
  // Kind summt die Melodie der Musikbox, verzerrt
  lullaby() { [523, 659, 784, 659, 587, 523].forEach((fr, i) => tone(fr * 0.5 * (1 + (Math.random() - 0.5) * 0.03), 0.5, 'sine', 0.06, i * 0.55)); },
  whisper() { for (let i = 0; i < 5; i++) burst(0.18 + Math.random() * 0.2, 0.06, 'bandpass', 2500 + Math.random() * 2500, i * 0.25 + Math.random() * 0.1, 4); },
  hum2() { // Dion summt seine Melodie
    const m = [392, 440, 392, 330, 294, 330, 392];
    m.forEach((f, i) => tone(f, 0.45, 'sine', 0.07, i * 0.45));
  },
  radio(dur = 2.5) { burst(dur, 0.12, 'bandpass', 1800, 0, 0.3); },
  creak() { tone(140, 1.0, 'sawtooth', 0.05, 0, 60); },
  ring() { for (let i = 0; i < 12; i++) tone(i % 2 ? 940 : 760, 0.05, 'square', 0.07, i * 0.055); },
  glass() { burst(0.5, 0.35, 'highpass', 3000); for (let i = 0; i < 5; i++) tone(3000 + Math.random() * 2500, 0.15, 'triangle', 0.06, Math.random() * 0.2); },
    fridge() { burst(0.6, 0.05, 'lowpass', 150); },
};
let hbVol = 0;
