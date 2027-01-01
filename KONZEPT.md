# Amélie und das versiegelte Tor

## Spielidee

Amélie ist eine Schatzsucherin. Beim Abstieg in eine alte Waffenkammer fällt das Gitter hinter ihr zu. Durch die Gitterstäbe des nächsten Tors sieht sie schon die Treppe ins Freie. Der Schlüssel liegt in der bewachten Schatzkammer. Eine Runde dauert ungefähr drei Minuten.

Die Kamera folgt Amélie schräg von oben mit fester Ausrichtung. Niedrige Vorderwände halten den Blick auf Figur und Gegner frei. Alle Räume entstehen aus den GLB-Modellen in `kenney_mini-dungeon`. Amélie verwendet `character-female-b` aus `kenney_mini-characters`. Sie trägt die aktive Waffe sichtbar am rechten Arm.

## Der erste Dungeon

1. **Eingang** – Amélie beginnt mit fünf Herzen und dem Schwert. Eine Münzspur führt zum verschlossenen Tor. Beim Annähern erscheint „Finde den goldenen Schlüssel“. Ein seitlicher Gang führt zum ersten Ork.
2. **Waffenkammer** – Der Ork hebt vor jedem Schlag für 0,7 Sekunden die Waffe. Ein roter Bodenbogen zeigt die Gefahr. Amélie kann aus dem Bogen laufen oder den Ork mit drei Schwerttreffern besiegen. Die Truhe dahinter enthält Speer und Heiltrank.
3. **Schatzkammer** – Zwei Orks bewachen den Schlüssel. Im engen Zugang kann Amélie sie mit dem Speer hintereinander treffen. In der Raummitte hat sie Platz für breite Schwerthiebe. Der Schlüssel öffnet auf dem Rückweg automatisch das Tor. Die Treppe beendet die Runde und zeigt Zeit und Münzen.

Ein Treffer kostet ein Herz. Danach ist Amélie 0,8 Sekunden unverwundbar. Bei null Herzen spielt die Todesanimation und ein Button startet die Runde neu.

## Steuerung

| Aktion | Touch im Querformat | Desktop |
| --- | --- | --- |
| Bewegen | Linken Daumen aufsetzen und ziehen | WASD oder Pfeiltasten |
| Angreifen | Großen Button rechts antippen | Linksklick oder Leertaste |
| Waffe wechseln | Waffensymbol antippen | Q |
| Trank trinken | Tranksymbol antippen | E |
| Inventar öffnen und schließen | Rucksack antippen | I |

Der virtuelle Joystick entsteht unter dem linken Daumen. Die Auslenkung bestimmt das Tempo. Loslassen stoppt Amélie und behält ihre Blickrichtung bei. Bewegung und Angriff funktionieren gleichzeitig. Bei Angriffsbeginn dreht sie sich höchstens 45 Grad zum nächsten erreichbaren Gegner vor ihr. Ohne Ziel schlägt sie in Blickrichtung. Während des Hiebs bleibt die Richtung fest.

## Kampfrhythmus

Jedes Tippen löst einen Angriff aus. Gedrückthalten wiederholt ihn nicht. In den letzten 150 Millisekunden eines Angriffs merkt sich das Spiel genau einen weiteren Tipp. Nach 0,6 Sekunden Pause ab Angriffsende beginnt die Folge wieder von vorn.

| Schwertfolge | Bewegung | Dauer | Trefferfenster | Schaden |
| --- | --- | --- | --- | --- |
| 1 | Diagonal von rechts oben | 0,36 s | 0,12–0,22 s | 1 |
| 2 | Rückhand nach rechts | 0,36 s | 0,12–0,22 s | 1 |
| 3 | Weiter Rundhieb mit kleinem Schritt | 0,55 s | 0,20–0,36 s | 2 |

Das Schwert erreicht 1,5 Godot-Einheiten in einem Bogen von 110 Grad, beim Abschluss 160 Grad. Der Speer stößt 2,4 Einheiten geradeaus und trifft alle Gegner in einer 0,6 Einheiten breiten Bahn. Ein Stoß dauert 0,5 Sekunden und verursacht 2 Schaden. Ein Ork hat 4 Lebenspunkte. Jede Attacke trifft jeden Gegner höchstens einmal. Wände blockieren Treffer. Ein kurzer Lichtbogen folgt der Klinge. Getroffene Orks blitzen auf und weichen zurück.

Das Figurenmodell enthält unter anderem `idle`, `walk`, `sprint`, `die` und `attack-melee-right`. Der erste Hieb baut auf dem Nahkampfclip auf. Für Rückhand, Abschluss und Speerstoß sind eigene Bewegungen am rechten Arm vorgesehen. Beim ersten Animationstest Griffposition, Klingenspitze und Trefferzeit abgleichen.

## Inventar

Beide Waffen stammen für den ersten Test aus `kenney_mini-characters`, da beide Pakete gleichnamige Modelle enthalten. Das Schwert bleibt verfügbar. Die Truhe schaltet den Speer frei. Ein Wechsel zwischen Angriffen setzt die Schlagfolge zurück. Das pausierende Inventar zeigt beide Waffen mit Reichweite, Schaden und aktiver Auswahl. Die vorhandenen PNG-Vorschauen dienen als Symbole.

Münzen, Schlüssel und Tränke werden bei Berührung eingesammelt. Bis zu drei Tränke heilen jeweils zwei Herzen. Bei voller Gesundheit bleibt der Trank erhalten. Der Schlüssel verschwindet beim Öffnen des Tors. Alle Gegenstände gelten für die aktuelle Runde.

## Webtest und Veröffentlichung

1. Godot-4-Projekt mit Compatibility-Renderer anlegen. Zuerst einen Testraum mit Amélie, beiden Waffen und einem Ork bauen. Prüfen, ob drei schnelle Eingaben bei laufender Figur drei erkennbare Hiebe ergeben und Dauerdruck nur einen auslöst.
2. Räume, Inventar und Rundenziel ergänzen. Web-Preset ohne Threads nach `build/web/index.html` exportieren. Lokal mit `python3 -m http.server 8000 --directory build/web` unter `http://localhost:8000/` testen. Auf dem Handy gleichzeitige Eingaben, Bildschirmränder und Inventarpause prüfen.
3. Vor dem ersten Push den vorhandenen Stand von [shadowframe/godot_amelie_dungeon](https://github.com/shadowframe/godot_amelie_dungeon) übernehmen. Godot-Version und Exportvorlagen auf dieselbe Version festlegen. GitHub Actions soll bei Änderungen am Hauptbranch und manuell den Webexport erzeugen, als Pages-Artefakt hochladen und über GitHub Pages veröffentlichen.
4. Unter dem Projektpfad `/godot_amelie_dungeon/` den vollständigen Durchlauf testen, einschließlich Neuladen und Neustart nach Niederlage.
