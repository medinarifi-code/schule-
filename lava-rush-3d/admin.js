// ============================================================
//  LAVA RUSH 3D – Admin-Seite
//  Geschenk-Codes anlegen, Bestenliste zurücksetzen, Spieler entfernen/sperren.
//  Login mit demselben Admin-Konto wie die Schul-App (siehe firestore.rules → isAdmin()).
// ============================================================
import { auth, db, animateNumber, toast } from "../js/firebase.js";
import { signInWithEmailAndPassword, signOut, onAuthStateChanged } from "https://www.gstatic.com/firebasejs/10.12.2/firebase-auth.js";
import {
  collection, doc, onSnapshot, getDoc, getDocs, setDoc, updateDoc, deleteDoc, writeBatch, query, orderBy, limit, serverTimestamp,
} from "https://www.gstatic.com/firebasejs/10.12.2/firebase-firestore.js";

const $ = (id) => document.getElementById(id);
const SKINS = [
  ["kiesel", "Kiesel", "#9a96a8"], ["moos", "Moos", "#6fcf6a"], ["bonbon", "Bonbon", "#ff8fd0"], ["kristall", "Kristall", "#9ee8ff"],
  ["obsidian", "Obsidian", "#2a1f3a"], ["ritter", "Ritter", "#c9cfd8"], ["magma", "Magma", "#ff6a10"], ["zauberer", "Zauberer", "#6a4aff"],
  ["ninja", "Ninja", "#2a2a35"], ["gold", "Goldstein", "#ffd23f"], ["galaxie", "Galaxie", "#3a2a8a"], ["regenbogen", "Regenbogen", "#ff8fd0"],
];
const skinName = (id) => (SKINS.find((s) => s[0] === id) || [id, id])[1];
const skinCss = (id) => (SKINS.find((s) => s[0] === id) || [0, 0, "#999"])[2];
const nameKey = (name) => String(name).toLowerCase().replace(/ /g, ""); // wie in online.js

let unsubs = [];
let season = 0;
let players = [];

// ---------- Helfer ----------
function confirmBox(text, okLabel = "Ja, sicher") {
  const dlg = $("confirm-dialog");
  $("confirm-text").textContent = text;
  $("confirm-ok").textContent = okLabel;
  if (typeof dlg.showModal !== "function") return Promise.resolve(confirm(text));
  dlg.returnValue = "";
  dlg.showModal();
  return new Promise((resolve) => dlg.addEventListener("close", () => resolve(dlg.returnValue === "ok"), { once: true }));
}
function setBusy(btn, busy) { btn.disabled = busy; btn.classList.toggle("loading", busy); }
function fail(err, text) { console.error(err); toast(text, "error"); }
function emptyLi(text) { const li = document.createElement("li"); li.className = "empty-li muted"; li.textContent = text; return li; }
function iconBtn(icon, title, onClick, cls = "") {
  const b = document.createElement("button");
  b.className = "icon-btn " + cls; b.textContent = icon; b.title = title; b.setAttribute("aria-label", title);
  b.addEventListener("click", onClick);
  return b;
}
// Alle Dokumente einer Sammlung löschen (in Paketen à 450)
async function deleteAll(colRef) {
  const snap = await getDocs(colRef);
  for (let i = 0; i < snap.docs.length; i += 450) {
    const batch = writeBatch(db);
    snap.docs.slice(i, i + 450).forEach((d) => batch.delete(d.ref));
    await batch.commit();
  }
  return snap.size;
}

// ---------- Login ----------
$("login-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const btn = e.submitter || $("login-form").querySelector("button");
  setBusy(btn, true);
  try {
    await signInWithEmailAndPassword(auth, $("login-email").value.trim(), $("login-password").value);
  } catch (err) {
    fail(err, "Anmeldung fehlgeschlagen – E-Mail oder Passwort falsch.");
    $("login-form").classList.remove("shake"); void $("login-form").offsetWidth; $("login-form").classList.add("shake");
  } finally { setBusy(btn, false); }
});
$("logout").addEventListener("click", () => signOut(auth));

onAuthStateChanged(auth, (user) => {
  unsubs.forEach((u) => u()); unsubs = [];
  const isAdmin = user && !user.isAnonymous;
  $("loading-section").hidden = true;
  $("login-section").hidden = !!isAdmin;
  $("admin-section").hidden = !isAdmin;
  $("logout").hidden = !isAdmin;
  if (isAdmin) start();
});

function start() {
  const denied = (err) => fail(err, "Kein Zugriff. Sind die neuen Firestore-Regeln veröffentlicht und ist die Admin-E-Mail richtig?");
  unsubs.push(
    onSnapshot(doc(db, "lavaConfig", "main"), (snap) => {
      season = snap.exists() ? snap.data().season | 0 : 0;
      animateNumber($("stat-season"), season + 1);
      $("season-label").textContent = `Saison ${season + 1}`;
    }, denied),
    onSnapshot(query(collection(db, "lavaCodes"), orderBy("createdAt", "desc")), (snap) => renderCodes(snap.docs), denied),
    onSnapshot(query(collection(db, "lavaPlayers"), orderBy("best", "desc"), limit(500)), (snap) => {
      players = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
      renderPlayers();
    }, denied),
    onSnapshot(collection(db, "lavaBans"), (snap) => renderBans(snap.docs), denied),
  );
}

// ---------- Geschenk-Codes ----------
for (const [id, name] of SKINS) {
  const o = document.createElement("option"); o.value = id; o.textContent = name; $("code-skin").append(o);
}
const CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
$("code-random").addEventListener("click", () => {
  let c = ""; for (let i = 0; i < 8; i++) c += CHARS[Math.floor(Math.random() * CHARS.length)];
  $("code-name").value = c;
});
$("code-name").addEventListener("input", (e) => { e.target.value = e.target.value.toUpperCase().replace(/[^A-Z0-9]/g, ""); });

$("code-form").addEventListener("submit", async (e) => {
  e.preventDefault();
  const code = $("code-name").value.toUpperCase().replace(/[^A-Z0-9]/g, "");
  const coins = Math.max(0, Math.min(100000, parseInt($("code-coins").value, 10) || 0));
  const maxUses = Math.max(0, parseInt($("code-max").value, 10) || 0);
  const skin = $("code-skin").value;
  if (code.length < 4 || code.length > 16) return toast("Der Code braucht 4 bis 16 Buchstaben oder Zahlen.", "error");
  if (!coins && !skin) return toast("Gib Münzen oder einen Skin als Belohnung an.", "error");
  const btn = e.submitter || $("code-form").querySelector('button[type="submit"]');
  setBusy(btn, true);
  try {
    const ref = doc(db, "lavaCodes", code);
    if ((await getDoc(ref)).exists()) { toast(`Den Code ${code} gibt es schon.`, "error"); return; }
    await setDoc(ref, { coins, skin, maxUses, uses: 0, active: true, createdAt: serverTimestamp() });
    toast(`Code ${code} erstellt! 🎁`);
    $("code-name").value = "";
  } catch (err) { fail(err, "Code konnte nicht erstellt werden."); }
  finally { setBusy(btn, false); }
});

function renderCodes(docs) {
  animateNumber($("stat-codes"), docs.length);
  const list = $("code-list"); list.innerHTML = "";
  if (!docs.length) { list.append(emptyLi("Noch keine Codes – erstelle oben einen.")); return; }
  for (const d of docs) {
    const c = d.data(), li = document.createElement("li");
    const text = document.createElement("span"); text.className = "li-text";
    const tag = document.createElement("span"); tag.className = "code-tag"; tag.textContent = d.id;
    const st = document.createElement("span");
    const full = c.maxUses > 0 && c.uses >= c.maxUses;
    st.className = "pill " + (!c.active ? "off" : full ? "" : "on");
    st.textContent = !c.active ? "pausiert" : full ? "aufgebraucht" : "aktiv";
    const info = document.createElement("small"); info.className = "muted";
    const reward = [c.coins ? `🪙 ${c.coins}` : "", c.skin ? `🎨 ${skinName(c.skin)}` : ""].filter(Boolean).join(" + ");
    info.textContent = `${reward} · eingelöst ${c.uses}${c.maxUses ? " / " + c.maxUses : " (unbegrenzt)"}`;
    text.append(tag, st, document.createElement("br"), info);
    const acts = document.createElement("span"); acts.className = "row-actions";
    acts.append(
      iconBtn("📋", "Code kopieren", async () => {
        try { await navigator.clipboard.writeText(d.id); toast("Kopiert: " + d.id); } catch { toast(d.id); }
      }, "ok"),
      iconBtn(c.active ? "⏸️" : "▶️", c.active ? "Pausieren" : "Aktivieren", () =>
        updateDoc(d.ref, { active: !c.active }).catch((err) => fail(err, "Ändern fehlgeschlagen.")), "ok"),
      iconBtn("🗑️", "Löschen", async () => {
        if (!(await confirmBox(`Code ${d.id} löschen? Danach kann ihn niemand mehr einlösen.`, "Löschen"))) return;
        try { await deleteAll(collection(db, "lavaCodes", d.id, "redeemed")); await deleteDoc(d.ref); toast("Code gelöscht."); }
        catch (err) { fail(err, "Löschen fehlgeschlagen."); }
      }),
    );
    li.append(text, acts); list.append(li);
  }
}

// ---------- Bestenliste ----------
function renderPlayers() {
  animateNumber($("stat-players"), players.length);
  const list = $("player-list"); list.innerHTML = "";
  if (!players.length) { list.append(emptyLi("Die Bestenliste ist leer.")); return; }
  players.forEach((p, i) => {
    const li = document.createElement("li");
    const text = document.createElement("span"); text.className = "li-text";
    const rk = document.createElement("span"); rk.className = "rank-no"; rk.textContent = ["🥇", "🥈", "🥉"][i] || i + 1 + ".";
    const dot = document.createElement("span"); dot.className = "dot"; dot.style.background = skinCss(p.skin);
    const nm = document.createElement("span"); nm.textContent = " " + (p.name || "???");
    const info = document.createElement("small"); info.className = "muted";
    info.textContent = ` · ${p.best | 0} m · ${p.score | 0} Punkte${p.groups && p.groups.length ? " · Gruppen: " + p.groups.join(", ") : ""}`;
    text.append(rk, dot, nm, info);
    const acts = document.createElement("span"); acts.className = "row-actions";
    acts.append(
      iconBtn("🗑️", "Entfernen", async () => {
        if (!(await confirmBox(`„${p.name}“ aus der Bestenliste entfernen? Der Name wird wieder frei.`, "Entfernen"))) return;
        try { await removePlayer(p, true); toast(`„${p.name}“ entfernt.`); } catch (err) { fail(err, "Entfernen fehlgeschlagen."); }
      }),
      iconBtn("⛔", "Sperren", async () => {
        if (!(await confirmBox(`„${p.name}“ sperren? Die Person kann nie wieder in die Bestenliste (bis du sie entsperrst).`, "Sperren"))) return;
        try {
          await setDoc(doc(db, "lavaBans", p.id), { name: String(p.name || "").slice(0, 16), at: serverTimestamp() });
          await removePlayer(p, false); // Name bleibt reserviert -> kann nicht von jemand anderem benutzt werden
          toast(`„${p.name}“ gesperrt. ⛔`);
        } catch (err) { fail(err, "Sperren fehlgeschlagen."); }
      }),
    );
    li.append(text, acts); list.append(li);
  });
}

async function removePlayer(p, freeName) {
  await deleteDoc(doc(db, "lavaPlayers", p.id));
  if (freeName && p.name) {
    const ref = doc(db, "lavaNames", nameKey(p.name));
    const snap = await getDoc(ref);
    if (snap.exists() && snap.data().owner === p.id) await deleteDoc(ref);
  }
}

$("reset-board").addEventListener("click", async () => {
  if (!(await confirmBox("Wirklich die GANZE Bestenliste zurücksetzen? Alle Einträge werden gelöscht und alle fangen bei 0 m an. Namen und Gruppen bleiben.", "Zurücksetzen"))) return;
  const btn = $("reset-board");
  setBusy(btn, true);
  try {
    // Neue Saison zuerst -> alte Rekorde können nicht mehr hochgeladen werden
    await setDoc(doc(db, "lavaConfig", "main"), { season: season + 1 });
    const n = await deleteAll(collection(db, "lavaPlayers"));
    toast(`Bestenliste zurückgesetzt (${n} Einträge gelöscht). 🔄`);
  } catch (err) { fail(err, "Zurücksetzen fehlgeschlagen."); }
  finally { setBusy(btn, false); }
});

// ---------- Gesperrte ----------
function renderBans(docs) {
  const list = $("ban-list"); list.innerHTML = "";
  if (!docs.length) { list.append(emptyLi("Niemand ist gesperrt. 👍")); return; }
  for (const d of docs) {
    const li = document.createElement("li");
    const text = document.createElement("span"); text.className = "li-text"; text.textContent = d.data().name || d.id;
    const acts = document.createElement("span"); acts.className = "row-actions";
    acts.append(iconBtn("✅", "Entsperren", async () => {
      if (!(await confirmBox(`„${d.data().name || d.id}“ entsperren?`, "Entsperren"))) return;
      deleteDoc(d.ref).then(() => toast("Entsperrt.")).catch((err) => fail(err, "Entsperren fehlgeschlagen."));
    }, "ok"));
    li.append(text, acts); list.append(li);
  }
}
