# Riesen-Prompt: „Lava Rush“ – Jump & Run fürs Handy

> Kopiere alles ab der Linie unten und gib es einer KI (z. B. Claude).

---

## 1. Deine Rolle und das Ziel

Du bist ein erfahrener Mobile-Game-Entwickler und Game-Designer. Baue mir ein **komplettes, sofort spielbares Jump-&-Run-Spiel namens „Lava Rush“**, das **im Browser auf dem Handy** (iPhone und Android) läuft.

**Technische Grundregeln:**
- Alles in **einer einzigen `index.html`-Datei** (HTML + CSS + JavaScript).
- Grafik mit **HTML5 Canvas 2D**.
- **Keine externen Bibliotheken, keine Bilder, keine Sound-Dateien, keine Fonts aus dem Internet.** Alles wird per Code gezeichnet und per Code erzeugt.
- Das Spiel muss **offline** funktionieren, sobald die Datei geladen ist.
- Name, Figuren und Design sind **komplett eigene Ideen** (keine Kopie eines bestehenden Spiels).

## 2. Spielidee

Der Spieler ist ein kleiner, mutiger Steinwicht („Kiesel“), der in einem Vulkan gefangen ist. **Von unten steigt ständig Lava nach oben.** Der Spieler muss von Plattform zu Plattform springen, so hoch wie möglich kommen und darf die Lava nie berühren.

**Zwei Spielmodi:**
1. **Endlos-Modus (Hauptmodus):** Vertikal nach oben. Plattformen werden prozedural (zufällig) erzeugt. Die Lava wird immer schneller. Ziel: Highscore.
2. **Level-Modus:** 10 handgebaute Level (als Daten-Arrays im Code), seitlich scrollend von links nach rechts, mit Lava-Seen, Lava-Fällen und einem Ziel-Portal am Ende. Jedes Level gibt 1–3 Sterne (Zeit, Münzen, kein Treffer). Level werden nacheinander freigeschaltet.

## 3. Steuerung auf dem Handy (sehr wichtig!)

- **Touch-Buttons** unten auf dem Bildschirm: links **◀** und **▶**, rechts ein großer **Sprung-Button**.
  - Mindestens 64 × 64 px, halbtransparent, mit sichtbarem Feedback beim Drücken.
  - **Multi-Touch:** Laufen und Springen gleichzeitig muss gehen.
  - Benutze `touchstart`/`touchend`/`touchcancel` (oder Pointer Events) mit `preventDefault()`.
- **Alternative Steuerung (in den Einstellungen wählbar):**
  - **Neigungssteuerung** (Handy kippen = laufen) über `DeviceOrientationEvent`. Auf iOS vorher die Berechtigung mit `DeviceOrientationEvent.requestPermission()` per Button-Klick anfragen.
  - **Wisch-Steuerung:** linke Bildschirmhälfte = Richtung, Tippen rechts = Sprung.
- **Doppelsprung** (zweiter Sprung in der Luft).
- **Variable Sprunghöhe:** kurz tippen = kleiner Sprung, lang halten = hoher Sprung.
- **Coyote-Time** (~100 ms nach Verlassen einer Plattform noch springen erlaubt) und **Jump-Buffer** (~120 ms vor der Landung gedrückt = Sprung wird ausgeführt). Das macht die Steuerung fair.
- **Tastatur als Fallback** für den PC: Pfeiltasten/A-D zum Laufen, Leertaste/W/↑ zum Springen, P/Esc für Pause.

## 4. Bildschirm und Technik

- **Hochformat** als Hauptausrichtung. Im Querformat soll das Spiel trotzdem funktionieren (Spielfeld zentriert, Ränder schwarz) oder einen Hinweis „Bitte Handy drehen“ zeigen.
- Meta-Viewport: `width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover`.
- **Kein Scrollen, kein Zoom, kein Doppeltipp-Zoom, keine Textauswahl, kein Long-Press-Menü** (`touch-action: none`, `user-select: none`, `-webkit-touch-callout: none`, `overscroll-behavior: none`).
- **Safe-Area** beachten (Notch, Home-Leiste): `env(safe-area-inset-*)` für Buttons und Anzeigen.
- Canvas schaut auf allen Geräten scharf aus: mit `devicePixelRatio` skalieren und bei `resize` / Drehung neu berechnen.
- Eine feste **logische Spielauflösung** (z. B. 360 Einheiten breit), die auf die echte Bildschirmgröße hochskaliert wird – so ist das Spiel auf jedem Handy gleich schwer.
- **Game-Loop** mit `requestAnimationFrame` und **fixem Zeitschritt** (z. B. 1/60 s mit Akkumulator), damit die Physik auf 60-Hz- und 120-Hz-Handys gleich ist.
- **Automatische Pause**, wenn die App in den Hintergrund geht (`visibilitychange`) oder das Handy gesperrt wird.
- Optional: Button für **Vollbild** (Fullscreen API, wo verfügbar).

## 5. Physik

- Schwerkraft, maximale Fallgeschwindigkeit.
- Beschleunigung und Reibung beim Laufen (nicht sofort volle Geschwindigkeit, nicht sofort Stillstand).
- Etwas weniger Kontrolle in der Luft als am Boden.
- **Rechteck-Kollision (AABB)**, getrennt nach X- und Y-Achse aufgelöst.
- **One-Way-Plattformen:** Von unten durchspringen, von oben draufstehen.
- Im Endlos-Modus: Wer links aus dem Bild läuft, kommt rechts wieder rein (Wrap-around).
- Alle wichtigen Zahlen (Schwerkraft, Sprungkraft, Tempo …) als **Konstanten oben im Code**, damit ich sie leicht anpassen kann.

## 6. Plattform-Typen

| Typ | Aussehen | Verhalten |
|---|---|---|
| Normal | grauer Vulkanstein | stabil |
| Bröckelnd | Stein mit Rissen | wackelt nach Betreten, fällt nach 0,5 s runter |
| Beweglich | Stein mit Pfeilen | bewegt sich hin und her (Spieler fährt mit) |
| Sprungfeder | Pilz/Feder | katapultiert den Spieler extra hoch |
| Eis | hellblau, glänzend | sehr rutschig (wenig Reibung) |
| Glutstein | glüht langsam rot | nach 1,5 s zu heiß → Schaden, wenn man drauf bleibt |
| Rauchwolke | grau, halbtransparent | verschwindet nach einmaligem Betreten |

Neue Typen werden erst ab einer bestimmten Höhe freigeschaltet, damit der Anfang leicht ist.

## 7. Gefahren und Gegner

- **Lava:** Steigt von unten. Oberfläche mit **Wellen-Animation** (Sinuswellen), Blubberblasen, Glüh-Verlauf nach oben. Geschwindigkeit steigt mit der Höhe. Wenn der Spieler weit vorne ist, holt die Lava etwas schneller auf („Gummiband“), damit es spannend bleibt.
- **Lava-Spritzer / Feuerbälle:** springen aus der Lava im Bogen hoch, mit kurzer Warnung (blinkendes Ausrufezeichen) vorher.
- **Glut-Fledermäuse:** fliegen waagerecht in Wellenlinien.
- **Stachel-Steine** auf manchen Plattformen.
- **Fallende Felsbrocken** mit Schatten-Vorwarnung.
- Auf Gegner draufspringen besiegt sie (+ Punkte, kleiner Extra-Sprung).
- Spieler hat **3 Herzen**. Nach einem Treffer: kurz unverwundbar (Blinken). **Lava = sofort Game Over** (außer mit Schild).

## 8. Power-ups

- **Schild** (blaue Blase): schützt vor einem Treffer, auch einmal vor Lava (wirft den Spieler hoch).
- **Raketenstiefel:** 3 Sekunden automatisch nach oben fliegen.
- **Eiszeit:** Lava stoppt für 5 Sekunden und wird dunkler/kristallin.
- **Magnet:** zieht 8 Sekunden lang alle Münzen in der Nähe an.
- **Extraherz.**
- Aktive Power-ups oben mit **Timer-Anzeige** (kleiner Kreis, der abläuft).

## 9. Punkte, Fortschritt und Speichern

- Punkte = erreichte Höhe (in Metern) + Münzen + besiegte Gegner.
- **Combo:** Schnelle Sprünge hintereinander ohne Bodenpause erhöhen einen Multiplikator (x2, x3 …).
- **Highscore, Münzen, freigeschaltete Skins, Level-Sterne und Einstellungen** in `localStorage` speichern (mit try/catch, falls nicht verfügbar).
- **Shop:** Mit Münzen Skins kaufen (z. B. Obsidian, Goldstein, Kristall, Magma, Regenbogen) und Hüte (Helm, Krone, Kappe). Alle per Code gezeichnet.
- **Erfolge (Achievements),** z. B. „100 m erreicht“, „500 Münzen gesammelt“, „10 Gegner besiegt“, „Ohne Treffer 200 m“. Beim Freischalten erscheint ein kleines Banner.
- **Tagesaufgabe** (z. B. „Sammle heute 50 Münzen“) mit Belohnung, wechselt täglich (Datum als Seed).
- Höhen-Markierung im Hintergrund bei 100 m, 250 m, 500 m … und bei der eigenen Bestmarke („Dein Rekord“-Linie).

## 10. Grafik und Stil

- Stil: **sauberer Flat-Stil oder Pixel-Art**, alles per Canvas gezeichnet.
- Farbpalette: dunkles Vulkangestein (Grau-/Violetttöne), Lava in Gelb → Orange → Rot, Akzente in Türkis für Power-ups.
- **Hintergrund mit Parallax** (3 Ebenen: ferne Vulkanwände, Felssäulen, aufsteigende Glutfunken). Je höher man kommt, desto mehr ändert sich die Stimmung (unten rot-glühend, weiter oben Höhle mit Kristallen, ganz oben Nachthimmel mit Sternen am Kraterrand).
- **Spieler-Animationen:** Stehen (leichtes Atmen), Laufen, Springen (Strecken), Fallen, Landen (Zusammendrücken = Squash & Stretch), Treffer.
- **Partikel-System:** Staub beim Landen, Funken an der Lava, Rauch, Münz-Glitzer, Explosion bei Tod.
- **Screen-Shake** bei Treffern und Sprungfeder (abschaltbar in den Einstellungen).
- Lava wirft ein **Glühen** auf alles in der Nähe (Farbverlauf über dem Bild).
- Kamera folgt dem Spieler weich (Lerp), geht im Endlos-Modus **nie nach unten zurück**.
- Gut lesbare Anzeigen (HUD): Höhe, Münzen, Herzen, Pause-Button oben, Abstand zur Lava als kleiner Balken.

## 11. Sound und Vibration

- Alle Sounds mit der **Web Audio API** per Code erzeugt (Oszillatoren + Hüllkurven): Sprung, Doppelsprung, Landung, Münze, Power-up, Treffer, Game Over, Lava-Blubbern, Knopfdruck.
- Einfache, sich wiederholende **Hintergrundmelodie** (per Code), die schneller wird, wenn die Lava nah ist.
- Audio erst nach dem **ersten Tippen** starten (Handy-Browser-Regel).
- Getrennte Schalter für **Musik** und **Effekte**, plus Lautstärke.
- **Vibration** mit `navigator.vibrate()` bei Treffer und Game Over (abschaltbar; auf iPhone einfach ignorieren, falls nicht unterstützt).

## 12. Menüs und Bildschirme

1. **Startbildschirm:** Logo „LAVA RUSH“ mit glühender Schrift, animierte Lava im Hintergrund, Buttons: *Endlos*, *Level*, *Shop*, *Erfolge*, *Einstellungen*. Highscore anzeigen.
2. **Tutorial** beim ersten Spielstart: kurze, bebilderte Schritte („Tippe ◀ ▶ zum Laufen“, „Tippe ⤒ zum Springen“, „Zweimal tippen = Doppelsprung“, „Lauf vor der Lava weg!“). Überspringbar.
3. **Countdown** 3-2-1 vor dem Start.
4. **Pause-Menü:** Weiter, Neustart, Einstellungen, Hauptmenü.
5. **Game-Over-Bildschirm:** Höhe, Münzen, Punkte, „Neuer Rekord!“-Animation, Buttons *Nochmal* (groß!) und *Menü*.
6. **Level-Auswahl:** Raster mit 10 Leveln, Schloss-Symbol bei gesperrten, Sterne bei geschafften.
7. **Einstellungen:** Steuerungsart, Button-Größe, Buttons links/rechts tauschen (Linkshänder), Musik, Effekte, Vibration, Screen-Shake, Schwierigkeit, Spielstand zurücksetzen (mit Sicherheitsabfrage).
- Alle Buttons groß und gut tippbar, mit kleiner Animation beim Drücken. Sprache: **Deutsch**.

## 13. Schwierigkeit und Level-Generierung

- Drei Stufen: **Leicht / Normal / Schwer** (Lava-Tempo, Gegner-Häufigkeit, Plattform-Abstände).
- Der Generator muss **immer erreichbare Plattformen** erzeugen: Berechne aus Sprungkraft und Schwerkraft die maximale Sprunghöhe und -weite und halte die Abstände darunter (mit Sicherheitsabstand). Es darf **nie eine unschaffbare Stelle** geben.
- Schwierigkeit steigt langsam und gleichmäßig mit der Höhe.
- Ab und zu „Ruhezonen“ mit vielen Münzen zum Durchatmen.

## 14. Performance

- Muss auf **älteren Handys** (z. B. iPhone 8, günstige Android-Geräte) flüssig mit 60 FPS laufen.
- **Objekt-Pooling** für Partikel, Münzen und Plattformen (keine ständigen neuen Objekte → kein Ruckeln durch Garbage Collection).
- Nur zeichnen, was sichtbar ist. Objekte weit unter der Lava löschen.
- Statische Hintergründe in Offscreen-Canvas vorrendern.
- Partikel-Anzahl begrenzen; in den Einstellungen eine Option „Grafik: Hoch / Niedrig“.
- Optional: FPS-Anzeige zum Debuggen (über Einstellung einschaltbar).

## 15. Code-Qualität

- Übersichtlich gegliedert mit Klassen/Modulen: `Game`, `Player`, `Platform`, `Lava`, `Enemy`, `PowerUp`, `Coin`, `ParticleSystem`, `Camera`, `Input`, `AudioManager`, `UI`, `SaveManager`, `LevelGenerator`.
- Zustandsmaschine für die Bildschirme (`MENU`, `TUTORIAL`, `COUNTDOWN`, `PLAYING`, `PAUSED`, `GAME_OVER`, `SHOP`, …).
- **Kommentare auf Deutsch**, damit ich als Schüler/in verstehe, was passiert.
- Keine Fehler und Warnungen in der Konsole.
- Keine Platzhalter wie „// hier Code einfügen“ – **alles muss fertig ausprogrammiert sein**.

## 16. Optional: Als App installierbar (PWA)

Wenn möglich: Zeige mir zusätzlich, wie ich ein `manifest.json` und einen kleinen Service Worker hinzufüge, damit man das Spiel über „Zum Startbildschirm hinzufügen“ wie eine App starten kann (Icon per Canvas erzeugt oder als einfaches SVG).

## 17. Was du mir abgeben sollst

1. Die **komplette `index.html`** in einem einzigen Codeblock – vollständig, ohne Kürzungen.
2. Eine kurze **Anleitung**, wie ich das Spiel auf meinem Handy spiele (z. B. über GitHub Pages: Datei ins Repository hochladen → Settings → Pages aktivieren → Link auf dem Handy öffnen).
3. Eine **Liste der wichtigsten Konstanten**, mit denen ich das Spiel leichter/schwerer machen kann.
4. Eine **Test-Checkliste**: Steuerung mit zwei Fingern gleichzeitig, Drehen des Handys, App in den Hintergrund schicken, Highscore nach Neuladen noch da, Ton erst nach Tippen, keine unschaffbaren Sprünge.

Wenn die Antwort zu lang für eine Nachricht wird, teile den Code in **nummerierte Teile** auf und sage mir genau, wie ich sie zusammensetze. Fang an, sobald du alles gelesen hast – stelle keine Rückfragen, sondern triff sinnvolle Entscheidungen selbst.
