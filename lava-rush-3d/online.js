// ============================================================
//  LAVA RUSH 3D – Online-Bestenliste
//  Nutzt das Firebase-Projekt der Schul-App (js/firebase.js).
//  Wird vom Spiel erst geladen, wenn die Bestenliste gebraucht wird,
//  damit das Spiel auch ohne Internet funktioniert.
// ============================================================
import { auth, db } from "../js/firebase.js";
import {
  signInAnonymously,
  onAuthStateChanged,
} from "https://www.gstatic.com/firebasejs/10.12.2/firebase-auth.js";
import {
  doc, getDoc, setDoc, deleteDoc, runTransaction, serverTimestamp, collection, query, where, orderBy, limit, getDocs, getCountFromServer,
} from "https://www.gstatic.com/firebasejs/10.12.2/firebase-firestore.js";

const PLAYERS = "lavaPlayers"; // ein Dokument pro Spieler (Dokument-ID = anonyme Nutzer-ID)
const GROUPS = "lavaGroups";   // Freundes-Gruppen (Dokument-ID = 6-stelliger Code)
const CODES = "lavaCodes";     // Geschenk-Codes vom Admin
const NAMES = "lavaNames";     // reservierte Namen (Dokument-ID = Name klein, ohne Leerzeichen) -> jeder Name nur einmal

let uidPromise = null;
let myUid = null;

// Bricht ab, wenn der Server nicht antwortet (z. B. kein Internet)
const withTimeout = (p, ms = 12000) =>
  Promise.race([p, new Promise((_, reject) => setTimeout(() => reject(new Error("timeout")), ms))]);

// Anonym anmelden (wie die Schul-App) und die Nutzer-ID liefern
function ready() {
  if (!uidPromise) {
    uidPromise = new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error("timeout")), 15000);
      const stop = onAuthStateChanged(auth, (user) => {
        if (user) { clearTimeout(timer); stop(); myUid = user.uid; resolve(user.uid); }
      });
      signInAnonymously(auth).catch((e) => { clearTimeout(timer); reject(e); });
    }).catch((e) => { uidPromise = null; throw e; });
  }
  return uidPromise;
}

export const uid = () => myUid;
const fail = (code, msg) => { const e = new Error(msg || code); e.code = code; return e; };

// Aktuelle Saison der Bestenliste (der Admin erhöht sie beim Zurücksetzen)
export async function season() {
  await ready();
  const snap = await withTimeout(getDoc(doc(db, "lavaConfig", "main")));
  return snap.exists() ? (snap.data().season | 0) : 0;
}

// Wann hat mich der Admin zuletzt aus der Bestenliste entfernt? (0 = nie)
export async function kickedAt() {
  const id = await ready();
  const snap = await withTimeout(getDoc(doc(db, "lavaKicks", id)));
  const at = snap.exists() && snap.data().at;
  return at && at.toMillis ? at.toMillis() : 0;
}

// Wurde ich vom Admin gesperrt?
export async function isBanned() {
  const id = await ready();
  const snap = await withTimeout(getDoc(doc(db, "lavaBans", id)));
  return snap.exists();
}

// Geschenk-Code einlösen. Liefert { coins, skin } oder wirft einen Fehler mit code:
// code-unknown, code-inactive, code-used-up, code-redeemed
export async function redeemCode(raw) {
  const id = await ready();
  const code = String(raw).toUpperCase().replace(/[^A-Z0-9]/g, "");
  if (code.length < 4 || code.length > 16) throw fail("code-unknown");
  const ref = doc(db, CODES, code), mine = doc(db, CODES, code, "redeemed", id);
  return withTimeout(runTransaction(db, async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists()) throw fail("code-unknown");
    const c = snap.data();
    if ((await tx.get(mine)).exists()) throw fail("code-redeemed");
    if (!c.active) throw fail("code-inactive");
    if (c.maxUses > 0 && c.uses >= c.maxUses) throw fail("code-used-up");
    tx.update(ref, { uses: c.uses + 1 });
    tx.set(mine, { at: serverTimestamp() });
    return { code, coins: c.coins | 0, skin: c.skin || "" };
  }));
}

// „Lava Lena“, „lavalena“ und „LAVA LENA“ sind derselbe Name (gleiche Regel wie in firestore.rules)
export const nameKey = (name) => String(name).toLowerCase().replace(/ /g, "");

// Namen für mich reservieren. Gehört er schon jemand anderem -> Fehler mit code "name-taken".
// oldName: mein bisheriger Name, der danach wieder freigegeben wird.
export async function claimName(name, oldName) {
  const id = await ready();
  const key = nameKey(name);
  const ref = doc(db, NAMES, key);
  await withTimeout(runTransaction(db, async (tx) => {
    const snap = await tx.get(ref);
    if (snap.exists()) {
      if (snap.data().owner !== id) throw fail("name-taken", "Name schon vergeben");
      return; // gehört schon mir
    }
    tx.set(ref, { owner: id, name: String(name).slice(0, 16), createdAt: serverTimestamp() });
  }));
  if (oldName && nameKey(oldName) !== key) {
    try {
      const oref = doc(db, NAMES, nameKey(oldName));
      const old = await withTimeout(getDoc(oref));
      if (old.exists() && old.data().owner === id) await withTimeout(deleteDoc(oref));
    } catch (e) { /* alter Name bleibt reserviert – nicht schlimm */ }
  }
}

// Eigenen Eintrag speichern. Der Rekord wird nie kleiner.
export async function submit({ name, best, score, skin, groups, season = 0 }) {
  const id = await ready();
  if (await isBanned()) throw fail("banned");
  await claimName(name); // ohne eigenen Namen kein Eintrag (Fehler "name-taken", wenn ihn jemand anderes hat)
  const ref = doc(db, PLAYERS, id);
  const old = await withTimeout(getDoc(ref));
  // nur Werte aus derselben Saison zählen (nach dem Zurücksetzen fängt jeder bei 0 an)
  const o = old.exists() && (old.data().season | 0) === season ? old.data() : {};
  const data = {
    name: String(name).slice(0, 16),
    best: Math.min(5000, Math.max(best | 0, o.best | 0)),
    score: Math.min(10000000, Math.max(score | 0, o.score | 0)),
    skin: String(skin).slice(0, 16),
    groups: groups.slice(0, 5),
    season,
    updatedAt: serverTimestamp(),
  };
  await withTimeout(setDoc(ref, data));
  return data;
}

// Weltweite Top-Liste
export async function top(n = 25) {
  await ready();
  const snap = await withTimeout(getDocs(query(collection(db, PLAYERS), orderBy("best", "desc"), limit(n))));
  return snap.docs.map((d) => ({ id: d.id, ...d.data() }));
}

// Eigener Platz weltweit = Anzahl Spieler mit mehr Metern + 1
export async function worldRank(best) {
  await ready();
  const snap = await withTimeout(getCountFromServer(query(collection(db, PLAYERS), where("best", ">", best | 0))));
  return snap.data().count + 1;
}

// Alle Mitglieder einer Gruppe, sortiert nach Rekord
export async function groupMembers(code) {
  await ready();
  const snap = await withTimeout(getDocs(query(collection(db, PLAYERS), where("groups", "array-contains", code), limit(200))));
  return snap.docs
    .map((d) => ({ id: d.id, ...d.data() }))
    .sort((a, b) => (b.best - a.best) || (b.score - a.score));
}

export async function getGroup(code) {
  await ready();
  const snap = await withTimeout(getDoc(doc(db, GROUPS, code)));
  return snap.exists() ? snap.data() : null;
}

// Neue Gruppe mit zufälligem Code (ohne verwechselbare Zeichen wie 0/O, 1/I)
const CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
export async function createGroup(name) {
  const id = await ready();
  for (let i = 0; i < 5; i++) {
    let code = "";
    for (let k = 0; k < 6; k++) code += CHARS[Math.floor(Math.random() * CHARS.length)];
    const ref = doc(db, GROUPS, code);
    const ex = await withTimeout(getDoc(ref));
    if (ex.exists()) continue;
    await withTimeout(setDoc(ref, { name: String(name).slice(0, 20), owner: id, createdAt: serverTimestamp() }));
    return code;
  }
  throw new Error("Kein freier Code gefunden – bitte nochmal versuchen.");
}
