# Kaugummi-Simulator

![Titelbild](bilder/titelbild.jpg)

## So geht das Spiel

1. **Tippen:** Mit jedem Tipp auf den Bildschirm wird deine Kaugummiblase größer.
2. **Eier fangen:** In der Arena erscheinen überall Eier. Berühre eins mit deiner Blase, dann wird es eingesaugt und geht von selbst auf. Es kostet Luft. Je größer die Blase, desto weiter reicht sie.
3. **Nur gute Eier:** Wenn in deine Blase mehr Luft passt, verschwinden die schlechten Eier, und es kommen nur noch gute. Jeder Spieler hat seine eigenen Eier.
4. **Tiere:** Bis zu 3 Tiere laufen mit dir mit und machen deinen Kaugummi besser.
5. **Plopp-Platte:** Hier platzt deine Blase, und du bekommst Münzen.
6. **Laden:** besserer Kaugummi und mehr Klick-Power.
7. **Welten:** Am Portal hinter dem Start oder mit dem Knopf „Welten“ schaltest du mit Münzen neue Welten frei.
8. **🎁 Tägliches Geschenk:** Jeden Tag gibt es Münzen, am 7. Tag auch ein Tier. Verpasst du einen Tag, geht es wieder bei Tag 1 los.
9. **✨ Goldene Tiere:** Aus 5 gleichen Tieren machst du ein goldenes. Es zählt doppelt. Der Knopf „Gold“ ist bei „Tiere“.
10. **🏆 Bestenliste:** Auf der Tafel am Start stehen die 10 Spieler, die am meisten Münzen verdient haben.

Der Verkäufer im Laden und die Besucher sind nur Deko. Sie winken dir zu, stehen aber nie im Weg.

Ein roter Punkt an einem Knopf heißt: Hier gibt es etwas Neues. Nichts im Spiel kostet echtes Geld.

| Welt | Preis | Eier |
|---|---|---|
| Bonbon-Land | frei | Bonbon, Zucker, Lolli |
| Dschungel | 5K Münzen | Dschungel, Bananen, Tempel |
| Eis-Welt | 150K Münzen | Eis, Schnee, Kristall |
| Galaxie | 3M Münzen | Galaxie, Stern, Kosmos |

Drin sind 4 Welten, 12 Eier, 41 Tiere, 10 Kaugummis und 20 Klick-Stufen.

| | |
|---|---|
| ![](bilder/04-ei-fangen.jpg) | ![](bilder/05-ei-geht-auf.jpg) |
| ![](bilder/02-start.jpg) | ![](bilder/14-dschungel.jpg) |
| ![](bilder/16-eis-welt.jpg) | ![](bilder/18-galaxie.jpg) |
| ![](bilder/08-laden.jpg) | ![](bilder/31-laden-innen.jpg) |
| ![](bilder/24-riesenrad.jpg) | ![](bilder/25-wasserfall.jpg) |
| ![](bilder/26-eisschloss.jpg) | ![](bilder/27-rakete.jpg) |
| ![](bilder/21-geschenk.jpg) | ![](bilder/22-goldene-tiere.jpg) |
| ![](bilder/11-welten.jpg) | ![](bilder/20-alle-tiere.jpg) |

Die Bilder sind Vorschaubilder aus den Spieldaten. In Roblox sieht es etwas anders aus, zum Beispiel bei Licht und Spielfigur.

## Spiel öffnen

Du brauchst einen **PC oder Mac**. Auf Handy und Tablet läuft Roblox Studio nicht, spielen kann man dort später aber.

1. Auf <https://create.roblox.com> mit deinem Roblox-Konto anmelden und **Roblox Studio** installieren.
2. Die Datei **`KaugummiSimulator.rbxl`** herunterladen und doppelt anklicken.
3. Oben auf **Play** klicken (oder F5 drücken). Mit **Stop** hörst du wieder auf.

Beim Testen steht dort „Dein Spielstand wird gerade nicht gespeichert“. Das ist normal: Speichern geht erst, wenn das Spiel veröffentlicht ist. Auch die Bestenliste bleibt bis dahin leer.

**Wichtig:** Berge, Wiesen, Wasser, Himmel, Eier und Menüs siehst du erst, wenn du auf **Play** drückst. Vorher sieht die Karte leer aus. Nach dem Start kann es ein paar Sekunden dauern, bis die ganze Landschaft da ist.

## Spiel veröffentlichen

1. In Studio: **File → Publish to Roblox**, Namen eingeben, **Create**.
2. Als Bild kannst du `bilder/icon.jpg` und `bilder/titelbild.jpg` nehmen.
3. Erst mal auf **privat** lassen und selbst testen. Danach kannst du es für Freunde oder alle freigeben.

## Selbst etwas ändern

Alle Zahlen und Namen stehen an einer Stelle. In Studio rechts im **Explorer**: **ReplicatedStorage → Config** doppelt anklicken.

- **Welt billiger machen:** bei `Welten` die Zahl hinter `Preis` ändern.
- **Mehr Eier in der Arena:** `EierInDerArena` ändern.
- **Seltene Tiere öfter bekommen:** bei `Eier` die `Chance` ändern. Zusammen müssen es immer 100 sein.
- **Größere Geschenke:** bei `Geschenke` die Zahlen ändern.
- **Ein Tier stärker machen:** bei `Tiere` den `Bonus` ändern (0.5 heißt 50 % mehr).

## Wenn es auf einem alten Handy oder PC ruckelt

Im Spiel im Roblox-Menü unter **Einstellungen** die **Grafikqualität** niedriger stellen.

## Für Technik-Fans

Mit [Lune](https://github.com/lune-org/lune) in diesem Ordner:
`lune run werkzeuge/bauen.luau` baut die Roblox-Datei neu, `lune run werkzeuge/testen.luau` testet die Spielregeln.
