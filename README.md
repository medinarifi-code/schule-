# 🥨 Schülerverkauf – Abstimmung

Schüler stimmen **ohne Anmeldung** ab, was es beim Schülerverkauf geben soll, und schreiben Wünsche für nächste Woche.
Auf der **Admin-Seite** legst du die Produkte an, siehst die Stimmen und Wünsche und setzt die Stimmen per Knopfdruck auf 0.

- `index.html` → Seite für die Schüler
- `admin.html` → deine Admin-Seite (mit Passwort)

Kostenlos: Die Seite läuft auf **GitHub Pages**, die Daten liegen in **Google Firebase** (kostenloser Spark-Tarif).

---

## Einrichtung (einmalig, ca. 15 Minuten)

### 1. Firebase-Projekt anlegen
1. Auf <https://console.firebase.google.com> mit einem Google-Konto anmelden.
2. **Projekt hinzufügen** → Namen eingeben (z. B. `schuelerverkauf`) → Google Analytics kannst du ausschalten.

### 2. Datenbank (Firestore) aktivieren
1. Links **Build → Firestore Database** → **Datenbank erstellen**.
2. Standort `eur3 (europe-west)` wählen → **Im Produktionsmodus starten**.

### 3. Anmeldung aktivieren
1. Links **Build → Authentication** → **Jetzt starten**.
2. Unter **Anmeldemethode** zwei Anbieter aktivieren:
   - **Anonym** (damit Schüler ohne Anmeldung abstimmen können – sie merken davon nichts)
   - **E-Mail-Adresse/Passwort** (für dich als Admin und für die Lava-Rush-Accounts mit Benutzername + Passwort)
3. Reiter **Nutzer** → **Nutzer hinzufügen** → deine E-Mail + ein sicheres Passwort. Das ist dein Admin-Login.

### 4. Web-App registrieren & Konfiguration einfügen
1. Zahnrad ⚙️ → **Projekteinstellungen** → unten **Meine Apps** → Web-Symbol `</>` → Namen eingeben → **App registrieren**.
2. Du siehst ein `firebaseConfig = { ... }`. Kopiere die Werte in die Datei **`js/firebase-config.js`**.
3. Trage dort bei `ADMIN_EMAIL` deine Admin-E-Mail ein.

### 5. Sicherheitsregeln einfügen
1. Öffne **`firestore.rules`** und ersetze `admin@example.com` durch **deine Admin-E-Mail**.
2. In Firebase: **Firestore Database → Regeln** → den kompletten Inhalt von `firestore.rules` hineinkopieren → **Veröffentlichen**.

> Die Regeln sorgen dafür, dass jedes Gerät nur **1 Stimme pro Runde** abgeben kann, nur du Produkte ändern darfst und nur du die Wünsche lesen kannst.

### 6. Auf GitHub Pages veröffentlichen
1. Änderungen aus Schritt 4 und 5 committen und auf den `main`-Branch pushen.
2. Im GitHub-Repo: **Settings → Pages** → *Source*: **Deploy from a branch** → Branch `main`, Ordner `/ (root)` → **Save**.
3. Nach 1–2 Minuten ist die Seite erreichbar unter
   - Schüler: `https://<dein-github-name>.github.io/schule-/`
   - Admin: `https://<dein-github-name>.github.io/schule-/admin.html`
4. In Firebase unter **Authentication → Einstellungen → Autorisierte Domains** die Domain `<dein-github-name>.github.io` hinzufügen.

Tipp: Mach aus dem Schüler-Link einen QR-Code und häng ihn in der Schule auf. 📱

---

## Bedienung (Admin)
1. `admin.html` öffnen und mit E-Mail + Passwort anmelden.
2. **Produkte hinzufügen** – sie erscheinen sofort bei den Schülern.
3. **Stimmen** siehst du live. **„Alle Stimmen auf 0 setzen"** startet eine neue Runde – alle Schüler dürfen dann wieder abstimmen.
4. **Wünsche** erscheinen live mit Datum. Einzeln mit ✕ oder alle auf einmal löschen.

## Hinweise
- „1 Stimme pro Gerät" gilt pro Browser. Ohne Anmeldung ist das nicht 100 % fälschungssicher (z. B. mit privatem Fenster könnte jemand nochmal abstimmen) – für den Schulalltag reicht es.
- Die Werte in `firebase-config.js` sind **keine Geheimnisse** – sie dürfen öffentlich sein. Die Sicherheit kommt aus den Regeln in `firestore.rules`.

## Lokal testen (optional, für Entwickler)
Mit dem Firebase-Emulator: `firebase emulators:start --only auth,firestore`, dann die Seiten mit `?emulator` aufrufen, z. B. `http://localhost:5000/index.html?emulator`.

## 🔥 Lava Rush 3D – Spiel mit Online-Bestenliste
Das Spiel liegt in `lava-rush-3d/`. Die Bestenliste (weltweit + Freundes-Gruppen mit Code)
nutzt **dasselbe Firebase-Projekt** wie die Abstimmung.

**Einmalig nötig:** Die neuen Regeln für `lavaPlayers` und `lavaGroups` aus `firestore.rules` in der Firebase-Konsole
unter **Firestore → Regeln** einfügen und **Veröffentlichen** (einfach die komplette Datei hineinkopieren).

- **Admin-Seite:** `lava-rush-3d/admin.html` (Login mit dem Admin-Konto der Schul-App): Geschenk-Codes erstellen
  (Münzen und/oder Skin), Bestenliste zurücksetzen, Spieler entfernen oder sperren. Spieler lösen Codes im Spiel
  über „🎁 Code einlösen“ ein (jeder Code pro Spieler nur einmal).
- Einladungslink für Freunde: `…/lava-rush-3d/?join=CODE` (wird im Spiel über „Code teilen“ erzeugt).
- Lokal testen: wie oben mit dem Emulator und `lava-rush-3d/?emulator`.

### 👥 Online-Modus (Räume mit Code) einrichten
Der Online-Modus nutzt die **Firebase Realtime Database**, weil sie schnell genug für Live-Positionen ist.
1. Firebase-Konsole → **Build → Realtime Database** → **Datenbank erstellen**.
2. Standort **Belgien (europe-west1)** wählen → **Im gesperrten Modus starten**.
3. Reiter **Regeln** → alles ersetzen durch den Inhalt von **`database.rules.json`** → **Veröffentlichen**.
4. Steht oben eine andere Adresse als `https://schule-c9c4f-default-rtdb.europe-west1.firebasedatabase.app`, trage sie in **`lava-rush-3d/multi.js`** bei `DB_URL` ein.

## 🍜 Letzte Bestellung – 3D-Horrorspiel
Liegt in `restaurant-horror/` (öffnen: `…/schule-/restaurant-horror/`). Braucht kein Firebase.

- **Story:** Du hast die Schule geschafft (Prolog) und arbeitest als Kellner(in) im Restaurant „Sonne“ deiner Eltern.
  Erst ein kleiner Restaurant-Simulator (Bestellungen aufnehmen, servieren, kassieren, putzen, abends Upgrades kaufen) – Tag 1–2 kocht der alte Koch Karl,
  ab Tag 3 hilft dir der Koch **Dion**, und es wird von Tag zu Tag gruseliger. 8 Tage + Finale (ca. 1–1,5 Stunden).
- **Figur:** Junge (Medin) oder Mädchen (Lina), Haut, Haare, Frisur und Pulli im Startbildschirm einstellbar.
- **Steuerung PC:** WASD laufen, Maus umsehen, E / Klick benutzen, Shift rennen, Esc Pause.
- **Steuerung Handy (Querformat):** links Joystick, rechts wischen zum Umsehen, Knopf „Benutzen“.
- Der Spielstand wird automatisch im Browser gespeichert (Weiterspielen ab dem letzten Tag).
- Test-Abkürzung: `restaurant-horror/?day=5` startet direkt an Tag 5.
