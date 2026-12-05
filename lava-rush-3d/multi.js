// ============================================================
//  LAVA RUSH 3D – Online-Modus (Räume mit Code, gemeinsam gegeneinander spielen)
//  Nutzt die Firebase Realtime Database (schnell genug für Live-Positionen).
//  Wird vom Spiel erst geladen, wenn man „Online“ öffnet.
// ============================================================
import { app } from "../js/firebase.js";
import { ensureAuth } from "./online.js";
import {
  getDatabase, ref, set, update, get, onValue, remove, runTransaction, onDisconnect, serverTimestamp,
} from "https://www.gstatic.com/firebasejs/10.12.2/firebase-database.js";

// >>> Adresse der Realtime Database (Firebase-Konsole → Realtime Database → oben steht sie).
//     Anpassen, falls beim Einschalten ein anderer Standort als „Belgien (europe-west1)“ gewählt wurde.
const DB_URL = "https://schule-c9c4f-default-rtdb.europe-west1.firebasedatabase.app";
const ROOMS = "lavaRooms";
export const MAX_PLAYERS = 8;

const db = getDatabase(app, DB_URL);
let offset = 0;
onValue(ref(db, ".info/serverTimeOffset"), (s) => { offset = s.val() || 0; });
export const serverNow = () => Date.now() + offset;

const withTimeout = (p, ms = 12000) =>
  Promise.race([p, new Promise((_, reject) => setTimeout(() => reject(new Error("timeout")), ms))]);
const fail = (code) => { const e = new Error(code); e.code = code; return e; };

let myUid = null, code = null, stopWatch = null, discRef = null;
export const uid = () => myUid;
export const roomCode = () => code;

// Raum anlegen. me = { name, skin }
const CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
export async function createRoom(me) {
  myUid = await ensureAuth();
  await leaveRoom();
  for (let i = 0; i < 6; i++) {
    let c = "";
    for (let k = 0; k < 6; k++) c += CHARS[Math.floor(Math.random() * CHARS.length)];
    const r = await withTimeout(runTransaction(ref(db, `${ROOMS}/${c}/host`), (cur) => (cur ? undefined : myUid)));
    if (!r.committed) continue; // Code schon vergeben
    await withTimeout(update(ref(db, `${ROOMS}/${c}`), { state: "lobby", round: 0, seed: 0, startAt: 0, created: serverTimestamp() }));
    await enter(c, me);
    return c;
  }
  throw fail("no-code");
}

// Raum beitreten
export async function joinRoom(raw, me) {
  myUid = await ensureAuth();
  const c = String(raw).toUpperCase().replace(/[^A-Z0-9]/g, "");
  if (c.length !== 6) throw fail("room-unknown");
  const snap = await withTimeout(get(ref(db, `${ROOMS}/${c}`)));
  if (!snap.exists() || !snap.val().host) throw fail("room-unknown");
  const room = snap.val(), players = room.players || {};
  if (!players[myUid]) {
    if (Object.keys(players).length >= MAX_PLAYERS) throw fail("room-full");
    if (room.state === "play") throw fail("room-playing");
  }
  if (code !== c) await leaveRoom();
  await enter(c, me);
  return c;
}

async function enter(c, me) {
  code = c;
  const pr = ref(db, `${ROOMS}/${c}/players/${myUid}`);
  discRef = onDisconnect(pr); await discRef.remove(); // Verbindung weg -> aus dem Raum
  await withTimeout(set(pr, { name: String(me.name).slice(0, 16), skin: String(me.skin).slice(0, 16), j: serverTimestamp(), r: 0, h: 0, dead: false, x: 0, y: 0, z: 2, f: 0 }));
}

// Raumdaten beobachten: cb(room | null) bei jeder Änderung
export function watch(cb) {
  if (stopWatch) stopWatch();
  if (!code) return;
  stopWatch = onValue(ref(db, `${ROOMS}/${code}`), (s) => cb(s.exists() ? s.val() : null), () => cb(null));
}

// Raum verlassen. Der Host löscht dabei den ganzen Raum.
export async function leaveRoom() {
  if (stopWatch) { stopWatch(); stopWatch = null; }
  if (!code) return;
  const c = code; code = null;
  try {
    if (discRef) { await discRef.cancel(); discRef = null; }
    const h = await withTimeout(get(ref(db, `${ROOMS}/${c}/host`)), 5000);
    if (h.val() === myUid) await withTimeout(remove(ref(db, `${ROOMS}/${c}`)), 5000);
    else await withTimeout(remove(ref(db, `${ROOMS}/${c}/players/${myUid}`)), 5000);
  } catch (e) { /* offline – der Eintrag verschwindet über onDisconnect */ }
}

// Nur Host: neue Runde starten (alle starten gleichzeitig in 4 Sekunden)
export async function startRound(round) {
  if (!code) return;
  await withTimeout(update(ref(db, `${ROOMS}/${code}`), {
    state: "play", round, seed: Math.floor(Math.random() * 2147483647) + 1, startAt: serverNow() + 4000,
  }));
}
// Nur Host: zurück in den Warteraum
export async function backToLobby() {
  if (!code) return;
  await withTimeout(update(ref(db, `${ROOMS}/${code}`), { state: "lobby" }));
}

// Eigenen Stand senden (Position, Höhe, Runde, ausgeschieden)
export function sendMe(o) {
  if (!code || !myUid) return Promise.resolve();
  return update(ref(db, `${ROOMS}/${code}/players/${myUid}`), o).catch(() => {});
}
