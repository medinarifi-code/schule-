# Kaugummi-Simulator

![Titelbild](bilder/titelbild.jpg)

## So geht das Spiel

1. **Tippen:** Mit jedem Tipp auf den Bildschirm wird deine Kaugummiblase größer.
2. **Arena:** Geh mit der vollen Blase in die Eier-Arena. Eier kosten Luft aus deiner Blase.
3. **Tiere:** Aus den Eiern kommen Tiere. Bis zu 3 laufen mit dir mit und machen deinen Kaugummi besser.
4. **Plopp-Platte:** Hier platzt deine Blase, und du bekommst für die Luft Münzen.
5. **Laden:** Für Münzen gibt es besseren Kaugummi (größere Blase) und mehr Klick-Power (schneller aufblasen).

Drin sind 10 Kaugummis, 20 Klick-Stufen, 4 Eier und 17 Tiere.

| | |
|---|---|
| ![](bilder/1-blase-aufblasen.jpg) | ![](bilder/2-karte.jpg) |
| ![](bilder/3-eier-arena.jpg) | ![](bilder/4-ei-geoeffnet.jpg) |
| ![](bilder/5-laden.jpg) | ![](bilder/6-meine-tiere.jpg) |
| ![](bilder/7-kaugummi-laden-aussen.jpg) | ![](bilder/8-start.jpg) |
| ![](bilder/0-ladebildschirm.jpg) | ![](bilder/4a-ei-wackelt.jpg) |

Die Bilder sind Vorschaubilder aus den Spieldaten. In Roblox sieht es etwas anders aus, zum Beispiel bei Licht und Spielfigur.

## Spiel öffnen

Du brauchst einen **PC oder Mac**. Auf Handy und Tablet läuft Roblox Studio nicht, spielen kann man dort später aber.

1. Auf <https://create.roblox.com> mit deinem Roblox-Konto anmelden und **Roblox Studio** installieren.
2. Die Datei **`KaugummiSimulator.rbxl`** herunterladen und doppelt anklicken.
3. Oben auf **Play** klicken (oder F5 drücken). Mit **Stop** hörst du wieder auf.

Beim Testen steht dort „Dein Spielstand wird gerade nicht gespeichert“. Das ist normal: Speichern geht erst, wenn das Spiel veröffentlicht ist.

## Spiel veröffentlichen

1. In Studio: **File → Publish to Roblox**, Namen eingeben, **Create**.
2. Als Bild kannst du `bilder/icon.jpg` und `bilder/titelbild.jpg` nehmen.
3. Erst mal auf **privat** lassen und selbst testen. Danach kannst du es für Freunde oder alle freigeben.

## Selbst etwas ändern

Alle Zahlen und Namen stehen an einer Stelle. In Studio rechts im **Explorer**: **ReplicatedStorage → Config** doppelt anklicken.

- **Kaugummi billiger machen:** bei `Kaugummis` die Zahl hinter `Preis` ändern.
- **Seltene Tiere öfter bekommen:** bei `Eier` die `Chance` ändern. Zusammen müssen es immer 100 sein.
- **Ein Tier stärker machen:** bei `Tiere` den `Bonus` ändern (0.5 heißt 50 % mehr).

## Wenn es auf einem alten Handy oder PC ruckelt

Die Welt hat jetzt viele Details und Lichter. Roblox stellt die Grafik meistens von selbst passend ein. Sonst im Spiel im Roblox-Menü unter **Einstellungen** die **Grafikqualität** niedriger stellen.

## Für später

- Neue Welt mit neuen Eiern
- Wiedergeburt: von vorne anfangen, dafür doppelte Münzen
- Bestenliste mit der größten Blase
- Tägliche Belohnung

## Für Technik-Fans

Mit [Lune](https://github.com/lune-org/lune) in diesem Ordner:
`lune run werkzeuge/bauen.luau` baut die Roblox-Datei neu, `lune run werkzeuge/testen.luau` testet die Spielregeln.
