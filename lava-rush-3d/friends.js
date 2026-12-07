// ============================================================
//  LAVA RUSH 3D – Freunde (hinzufügen, online sehen, in den Raum einladen)
//  Nutzt die Firebase Realtime Database wie der Online-Modus (multi.js).
// ============================================================
import { app } from "../js/firebase.js";
import { ensureAuth } from "./online.js";
import {
  getDatabase, ref, set, remove, onValue, onDisconnect, serverTimestamp,
} from "https://www.gstatic.com/firebasejs/10.12.2/firebase-database.js";

const DB_URL = "https://schule-c9c4f-default-rtdb.europe-west1.firebasedatabase.app";
const db = getDatabase(app, DB_URL);

const withTimeout = (p, ms = 12000) =>
  Promise.race([p, new Promise((_, reject) => setTimeout(() => reject(new Error("timeout")), ms))]);

let myUid = null, myName = "", presRef = null;
export const uid = () => myUid;
const nm = (s) => String(s || "").slice(0, 16);

// Ich bin online (wird beim Schließen / Verbindungsverlust automatisch entfernt)
export async function goOnline(name) {
  myUid = await ensureAuth(); myName = nm(name);
  if (!myName) return myUid;
  presRef = ref(db, `lavaPresence/${myUid}`);
  await onDisconnect(presRef).remove();
  await withTimeout(set(presRef, { name: myName, t: serverTimestamp() }));
  return myUid;
}
export async function goOffline() { if (presRef) { try { await remove(presRef); } catch (e) { } } }

// Posteingang beobachten: cb({ req: {uid: {name,t}}, ok: {...}, inv: {uid: {name,code,t}} })
let stops = [];
export async function watchInbox(cb) {
  myUid = await ensureAuth();
  stops.forEach((s) => s()); stops = [];
  const box = { req: {}, ok: {}, inv: {} };
  for (const [k, path] of [["req", "lavaFriendReq"], ["ok", "lavaFriendOk"], ["inv", "lavaInvites"]]) {
    stops.push(onValue(ref(db, `${path}/${myUid}`), (s) => { box[k] = s.val() || {}; cb(box); }, () => {}));
  }
}

// Wer von diesen Freunden ist gerade online? cb({ uid: true/false })
let presStops = [];
export function watchPresence(uids, cb) {
  presStops.forEach((s) => s()); presStops = [];
  const on = {};
  for (const u of uids) {
    presStops.push(onValue(ref(db, `lavaPresence/${u}`), (s) => { on[u] = s.exists() ? (s.val().name || true) : false; cb(Object.assign({}, on)); }, () => {}));
  }
}

// Freundschaftsanfrage schicken / annehmen / ablehnen
export async function sendRequest(to, name) {
  myUid = await ensureAuth();
  await withTimeout(set(ref(db, `lavaFriendReq/${to}/${myUid}`), { name: nm(name), t: serverTimestamp() }));
}
export async function accept(from, name) {
  myUid = await ensureAuth();
  await withTimeout(set(ref(db, `lavaFriendOk/${from}/${myUid}`), { name: nm(name), t: serverTimestamp() }));
  await withTimeout(remove(ref(db, `lavaFriendReq/${myUid}/${from}`)));
}
export async function decline(from) { myUid = await ensureAuth(); await withTimeout(remove(ref(db, `lavaFriendReq/${myUid}/${from}`))); }
export async function clearOk(from) { myUid = await ensureAuth(); await withTimeout(remove(ref(db, `lavaFriendOk/${myUid}/${from}`))); }

// In meinen Raum einladen / Einladung wegräumen
export async function invite(to, name, code) {
  myUid = await ensureAuth();
  await withTimeout(set(ref(db, `lavaInvites/${to}/${myUid}`), { name: nm(name), code: String(code), t: serverTimestamp() }));
}
export async function clearInvite(from) { myUid = await ensureAuth(); await withTimeout(remove(ref(db, `lavaInvites/${myUid}/${from}`))); }
