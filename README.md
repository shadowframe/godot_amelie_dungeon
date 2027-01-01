# Amélie und das versiegelte Tor

Ein 3D-Dungeon in Godot 4.8. [Im Browser spielen](https://shadowframe.github.io/godot_amelie_dungeon/) · [Spielkonzept](KONZEPT.md)

## Schnellstart im Browser

Python 3 und Godot 4.8 Standard installieren. In Godot unter **Editor → Exportvorlagen verwalten** die zur Editorversion passenden Vorlagen installieren. Im Projektordner ausführen:

```sh
python3 dev.py
```

Der Befehl importiert Assets, exportiert das Webspiel und öffnet [localhost](http://127.0.0.1:8000/). Das Terminal offen lassen. Nach Änderungen an Skripten, Szenen, Projekteinstellungen oder Assets auf „Spiel bereit“ warten und den Browser neu laden. Strg+C beendet den Server. Er bindet nur an die lokale Loopback-Adresse und liefert ausschließlich `build/web` aus.

- Alternativer Port ohne automatisches Öffnen: `python3 dev.py --port 8080 --no-open`
- Einmal exportieren und ohne Dateiüberwachung ausliefern: `python3 dev.py --no-watch`
- Eigene Godot-Installation: `GODOT="/Applications/Godot 2.app/Contents/MacOS/Godot" python3 dev.py`
- Bereits exportiertes Spiel ohne Godot starten: `python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web`

Für native Tests `project.godot` in Godot importieren und F5 drücken. Der Webexport nutzt WebGL 2 und läuft ohne Threads. Das direkte Öffnen der HTML-Datei über file:// genügt nicht.

## Levelwahl und Spielhalle

Im Startmenü zwischen **Dungeon** und **Spielhalle** wählen. Im Dungeon öffnet Start oder Esc das Inventar mit direktem Wechsel zur Spielhalle. In der Spielhalle führt das Menü zurück. Beide Level bleiben während der Sitzung erhalten. Ein Neuladen oder Neustart der Runde setzt sie zurück.

Zwei Kinder spielen bereits an ihren Geräten. An den 15 freien Stationen markieren goldene Streifen die Spielposition. Mit X, Leertaste oder **Spielen** den Zeiger starten und mit derselben Taste im grünen Feld stoppen. Pro Station gibt es ein Ticket. Erfolgreich gespielte Geräte sind türkis markiert.

## Spielen

Gehe nach Norden und öffne die Truhe rechts in der Waffenkammer durch Annähern. Sie enthält Speer und Trank. Sammle den Schlüssel am Nordende der Schatzkammer ein. Kehre zum Start zurück und gehe rechts durch das Tor zur Treppe.

| Aktion | Tastatur / Maus | Gamepad (Xbox-Layout) | Touch |
| --- | --- | --- | --- |
| Bewegung | WASD / Pfeile | Linker Stick / Steuerkreuz | Links ziehen |
| Rennen | Shift halten | A halten | Stick ganz ziehen |
| Springen | J | B | Sprung |
| Angriff | Linksklick / Leertaste | X | Waffensymbol |
| Sprungangriff | Im Sprung klicken oder Leertaste drücken | B, dann in der Luft X | Sprung, dann Waffensymbol |
| Waffenwechsel | Q | RB | Waffe |
| Heilen | E | Y | Trank |
| Inventar und Pause | I / Esc | Start | Inventar |
| Hauptmenü | Im Inventar „Hauptmenü“ wählen | Im Inventar „Hauptmenü“ wählen | Im Inventar „Hauptmenü“ antippen |
| Menü bedienen | W/S oder Pfeile, Enter | Steuerkreuz, A | Antippen |

Mit B oder Esc gehst du im Menü zurück. Die Runde bleibt beim Wechsel vom Inventar ins Hauptmenü erhalten. Im Start- und Hauptmenü lässt sich die Touch-Steuerung separat ein- und ausschalten. Die Einstellung wird lokal gespeichert. Im Querformat spielen. Bei Gamepads im Browser zuerst ins Spiel klicken und eine Controller-Taste drücken. Der Browser muss das Gerät als Gamepad erkennen.

Jeder Tastendruck löst einen Angriff aus. Für die Schwertkombo im Takt der Hiebe dreimal drücken. Der Speer trifft mehrere Gegner hintereinander. Ein Sprungangriff trifft kurz vor oder bei der Landung und verursacht mit beiden Waffen zwei Schaden pro Ziel. Pro Sprung ist ein Angriff möglich. Rote Flächen kündigen Orkangriffe an. Ein Trank heilt zwei Herzen. Das Inventar pausiert die Runde.

## GitHub Pages

[Godot Pages](../../actions/workflows/pages.yml) exportiert bei jedem Push auf main oder manuell über Actions. Unter Settings → Pages muss GitHub Actions als Quelle ausgewählt sein. Die Workflow-Datei lädt Godot und passende Exportvorlagen, baut das Web-Preset und veröffentlicht ausschließlich den Inhalt von `build/web`. Bei Versionswechsel auch die Vorlagenversion im Workflow aktualisieren.

## Assets

Kenney Mini Characters, Mini Dungeon und Mini Arcade (CC0). Die verwendeten GLB-Modelle und ihre unterschiedlichen Farbtabellen liegen getrennt unter `assets/characters` sowie `assets/dungeon` und `assets/arcade`. Lizenztexte und Waffenvorschauen liegen in `assets/`. Die vollständigen Quellpakete werden zum Spielen und Exportieren nicht benötigt.

## Automatischer Spieltest

Nach dem ersten Import mit `godot --headless -s tests/run.gd` ausführen. Der Test startet über ein simuliertes Gamepad-Ereignis, bewegt die Figur durch die Räume, besiegt die Orks mit beiden Waffen und prüft das Rundenende. Er läuft auch vor dem Webexport in GitHub Actions. Ein Hardwaretest des Controllers bleibt separat erforderlich.
