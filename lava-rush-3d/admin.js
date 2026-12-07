// ============================================================
//  LAVA RUSH 3D – Admin-Seite
//  Geschenk-Codes anlegen, Bestenliste zurücksetzen, Spieler entfernen/sperren, Spielzeit ansehen.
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
  ["sand", "Sandstein", "#e2c48a"], ["wolke", "Wolke", "#f4f6ff"], ["eiszapfen", "Eiszapfen", "#d8f6ff"], ["pirat", "Pirat", "#b07a4a"],
  ["gift", "Giftschleim", "#5ad02a"], ["roboter", "Roboter", "#9aa2b4"], ["phoenix", "Phönix", "#ff6a1f"],
  ["dion", "Dion (mythisch)", "#c03bff"], ["drache", "Drache (mythisch)", "#c0202a"], ["neymar14", "Neymar 2014 (legendär)", "#a50044"], ["ronaldo17", "Ronaldo 2017 (legendär)", "#d4af37"], ["messi18", "Messi 2018 (legendär)", "#004d98"], ["nebula", "Nebula (mythisch)", "#8a40ff"], ["lavakoenig", "Lavakönig (mythisch)", "#ffb020"],
];
const ALL_SKINS = "*alle*"; // Code schenkt alle Skins auf einmal
const skinName = (id) => id === ALL_SKINS ? "ALLE Skins" : (SKINS.find((s) => s[0] === id) || [id, id])[1];
const skinCss = (id) => (SKINS.find((s) => s[0] === id) || [0, 0, "#999"])[2];
const nameKey = (name) => String(name).toLowerCase().replace(/ /g, ""); // wie in online.js

let unsubs = [];
let season = 0;
let players = [];
let bannedIds = new Set();
let freeze = 0;            // > 0: Bestätigungsfenster offen oder Aktion läuft -> Liste nicht umbauen
let pendingRender = false;

// ---------- Helfer ----------
// Eigenes Bestätigungsfenster (statt <dialog>, das auf manchen Handys nicht zuverlässig geht)
function confirmBox(text, okLabel = "Ja, sicher") {
  const box = $("confirm-box"), ok = $("confirm-ok"), cancel = $("confirm-cancel");
  $("confirm-text").textContent = text;
  ok.textContent = okLabel;
  box.hidden = false; freeze++;
  setTimeout(() => ok.focus(), 50);
  return new Promise((resolve) => {
    const done = (v) => {
      box.hidden = true; ok.onclick = cancel.onclick = box.onclick = document.onkeydown = null;
      unfreeze(); resolve(v);
    };
    ok.onclick = () => done(true);
    cancel.onclick = () => done(false);
    box.onclick = (e) => { if (e.target === box) done(false); };
    document.onkeydown = (e) => { if (e.key === "Escape") done(false); };
  });
}
function unfreeze() { freeze = Math.max(0, freeze - 1); if (!freeze && pendingRender) { pendingRender = false; renderPlayers(); } }
function setBusy(btn, busy) { btn.disabled = busy; btn.classList.toggle("loading", busy); }
// Verständliche Fehlermeldung mit Grund
function reason(err) {
  const c = String((err && (err.code || err.message)) || err);
  if (c.includes("permission-denied")) return "Kein Zugriff – sind die neuen Firestore-Regeln veröffentlicht und bist du mit der Admin-E-Mail angemeldet?";
  if (c.includes("unavailable") || !navigator.onLine) return "Keine Internetverbindung.";
  return c.slice(0, 120);
}
function fail(err, text) { console.error(err); toast(`${text} ${reason(err)}`, "error"); }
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
    onSnapshot(query(collection(db, "lavaPlaytime"), orderBy("lastSeen", "desc"), limit(500)), (snap) => {
      playtime = snap.docs.map((d) => ({ id: d.id, ...d.data() }));
      renderPlaytime();
    }, denied),
    onSnapshot(collection(db, "lavaBans"), (snap) => {
      bannedIds = new Set(snap.docs.map((d) => d.id));
      renderBans(snap.docs); renderPlayers();
    }, denied),
  );
}

// ---------- Spielzeit ----------
let playtime = [], ptSort = "last";
const fmtDur = (s) => {
  s = s | 0;
  if (s < 60) return s + " s";
  const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60);
  return h ? `${h} h ${m} min` : `${m} min`;
};
const fmtAgo = (ms) => {
  const s = Math.max(0, (Date.now() - ms) / 1000);
  if (s < 120) return "gerade eben";
  if (s < 3600) return `vor ${Math.floor(s / 60)} min`;
  if (s < 86400) return `vor ${Math.floor(s / 3600)} h`;
  const d = Math.floor(s / 86400);
  return d === 1 ? "gestern" : `vor ${d} Tagen`;
};
function renderPlaytime() {
  const list = $("pt-list"); list.innerHTML = "";
  const now = Date.now(), day = new Date().toLocaleDateString("sv-SE");
  const rows = playtime.map((p) => ({
    ...p,
    last: p.lastSeen && p.lastSeen.toMillis ? p.lastSeen.toMillis() : 0,
    todayS: p.day === day ? p.today | 0 : 0,
  }));
  rows.forEach((p) => { p.online = now - p.last < 120000; });
  rows.sort((a, b) => ptSort === "total" ? b.total - a.total : ptSort === "today" ? b.todayS - a.todayS : b.last - a.last);
  $("pt-online").textContent = `🟢 ${rows.filter((p) => p.online).length} online`;
  // Summe über alle Spieler
  const sum = $("pt-sum"); sum.innerHTML = "";
  if (rows.length) {
    const tot = rows.reduce((a, p) => a + (p.total | 0), 0), today = rows.reduce((a, p) => a + p.todayS, 0);
    for (const [label, val] of [["⏱️ Gesamt", fmtDur(tot)], ["📅 Heute", fmtDur(today)], ["👥 Spieler", String(rows.length)]]) {
      const d = document.createElement("div"), b = document.createElement("b"), sm = document.createElement("small");
      b.textContent = val; sm.textContent = label; d.append(b, sm); sum.append(d);
    }
  }
  if (!rows.length) { list.append(emptyLi("Noch keine Spielzeit gemeldet.")); return; }
  for (const p of rows) {
    const li = document.createElement("li");
    const text = document.createElement("span"); text.className = "li-text";
    const nm = document.createElement("b"); nm.textContent = (p.online ? "🟢 " : "⚪ ") + (p.name || "(ohne Namen)");
    const info = document.createElement("small"); info.className = "muted";
    info.textContent = `Heute ${fmtDur(p.todayS)} · ${p.sessions | 0}× gespielt · zuletzt ${p.last ? fmtAgo(p.last) : "?"}`;
    text.append(nm, document.createElement("br"), info);
    const t = document.createElement("span"); t.className = "pt-time"; t.textContent = fmtDur(p.total); t.title = "Spielzeit insgesamt";
    li.append(text, t); list.append(li);
  }
}
for (const b of document.querySelectorAll(".pt-sort .btn")) {
  b.addEventListener("click", () => {
    ptSort = b.dataset.sort;
    for (const x of document.querySelectorAll(".pt-sort .btn")) x.classList.toggle("on", x === b);
    renderPlaytime();
  });
}
setInterval(() => { if (playtime.length) renderPlaytime(); }, 30000); // „online“ / „vor x min“ aktuell halten

// ---------- Geschenk-Codes ----------
for (const [id, name] of SKINS) {
  const o = document.createElement("option"); o.value = id; o.textContent = name; $("code-skin").append(o);
}
{ const o = document.createElement("option"); o.value = ALL_SKINS; o.textContent = "🌈 ALLE Skins auf einmal"; $("code-skin").insertBefore(o, $("code-skin").options[1]); }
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
// Zeilen werden pro Spieler wiederverwendet (nicht bei jeder Live-Änderung neu gebaut),
// damit ein Knopf nicht genau beim Antippen ausgetauscht wird.
const rowCache = new Map();
function playerRow(id) {
  let r = rowCache.get(id);
  if (r) return r;
  const li = document.createElement("li"); li.className = "player-li";
  const text = document.createElement("span"); text.className = "li-text";
  const rk = document.createElement("span"); rk.className = "rank-no";
  const dot = document.createElement("span"); dot.className = "dot";
  const nm = document.createElement("span");
  const info = document.createElement("small"); info.className = "muted";
  text.append(rk, dot, nm, info);
  const acts = document.createElement("span"); acts.className = "player-acts";
  const rm = document.createElement("button"); rm.type = "button"; rm.className = "btn act-btn rm"; rm.innerHTML = "<span>🗑️ Entfernen</span>";
  const ban = document.createElement("button"); ban.type = "button"; ban.className = "btn act-btn ban"; ban.innerHTML = "<span>⛔ Sperren</span>";
  acts.append(rm, ban); li.append(text, acts);
  r = { li, rk, dot, nm, info, rm, ban, p: null };
  rm.addEventListener("click", () => removeClicked(r));
  ban.addEventListener("click", () => banClicked(r));
  rowCache.set(id, r);
  return r;
}
function renderPlayers() {
  if (freeze) { pendingRender = true; return; }
  const visible = players.filter((p) => !bannedIds.has(p.id));
  animateNumber($("stat-players"), visible.length);
  const list = $("player-list");
  list.querySelector(".empty-li")?.remove();
  const keep = new Set(visible.map((p) => p.id));
  for (const [id, r] of rowCache) if (!keep.has(id)) { r.li.remove(); rowCache.delete(id); }
  if (!visible.length) { list.append(emptyLi("Die Bestenliste ist leer.")); return; }
  visible.forEach((p, i) => {
    const r = playerRow(p.id); r.p = p;
    r.rk.textContent = ["🥇", "🥈", "🥉"][i] || i + 1 + ".";
    r.dot.style.background = skinCss(p.skin);
    r.nm.textContent = " " + (p.name || "???");
    r.info.textContent = ` · ${p.best | 0} m · ${p.score | 0} Punkte${p.groups && p.groups.length ? " · Gruppen: " + p.groups.join(", ") : ""}`;
    if (list.children[i] !== r.li) list.insertBefore(r.li, list.children[i] || null);
  });
}
async function removeClicked(r) {
  const p = r.p; if (!p) return;
  if (!(await confirmBox(`„${p.name}“ aus der Bestenliste entfernen? Der Name wird wieder frei.`, "Entfernen"))) return;
  freeze++; setBusy(r.rm, true);
  try { await removePlayer(p, true); toast(`„${p.name}“ entfernt. ✅`); }
  catch (err) { fail(err, "Entfernen fehlgeschlagen."); }
  finally { setBusy(r.rm, false); unfreeze(); }
}
async function banClicked(r) {
  const p = r.p; if (!p) return;
  if (!(await confirmBox(`„${p.name}“ sperren? Die Person kann nie wieder in die Bestenliste (bis du sie entsperrst).`, "Sperren"))) return;
  freeze++; setBusy(r.ban, true);
  try {
    await setDoc(doc(db, "lavaBans", p.id), { name: String(p.name || "").slice(0, 16), at: serverTimestamp() });
    await removePlayer(p, false); // Name bleibt reserviert -> kann nicht von jemand anderem benutzt werden
    toast(`„${p.name}“ gesperrt. ⛔✅`);
  } catch (err) { fail(err, "Sperren fehlgeschlagen."); }
  finally { setBusy(r.ban, false); unfreeze(); }
}

async function removePlayer(p, freeName) {
  // Merken, dass der Spieler entfernt wurde -> sein alter Rekord wird nicht wieder hochgeladen
  await setDoc(doc(db, "lavaKicks", p.id), { name: String(p.name || "").slice(0, 16), at: serverTimestamp() });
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
