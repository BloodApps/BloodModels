# Modal

Ein kleines Desktop-Fenster für das auf Modal bereitgestellte Sprachmodell, ohne Kommandozeile:

Links steht die Seitenleiste: die sechs Seiten, der Zustand des Servers (Farbe und Text) und die Knöpfe, die zum Zustand passen («Bereitstellen», «Starten», «Stoppen», «Bereitstellen abbrechen»; während des Stoppens der Fortschritt). «Stoppen» hat seinen festen Platz zuoberst und ist nutzbar, wenn ein Container läuft oder gerade geweckt wird. Fehler und Fortschritt stehen oben auf jeder Seite.

| Seite | Inhalt |
|---|---|
| Chat | mit dem Modell chatten, die Antwort erscheint, während sie entsteht (neueste Nachricht zuunterst, das Modell links, du rechts; der Gedankengang des Modells auf Wunsch; «Abbrechen», solange eine Anfrage läuft; «Neuer Chat» leert den Verlauf, sobald keine Antwort mehr aussteht); darüber Status, Kosten heute und diesen Monat, Restguthaben; in breiten Fenstern daneben Live-Werte |
| Modelle | die Modelle verwalten, siehe «Modelle» |
| Status | Container, Laufzeit, Stundensatz und dessen Herkunft, geschätzte Kosten, Anfragen, Tokens, Antwortzeit |
| Verbrauch & Guthaben | Restguthaben und Verbrauch laut Modal, nach App und Ressource; «Aktualisieren», «Nutzung bei Modal öffnen» |
| Verbindungen | OpenCode, Claude Code (inoffiziell, gegen diesen Server nicht getestet) und OpenAI-kompatible Programme «Verbinden», «Testen» (kostet Geld) und «Trennen» |
| Einstellungen | den API-Schlüssel einrichten; darunter die übrigen wirksamen Werte und die Variablen, mit denen man sie ändert (nur Ansicht) |

Das Fenster ist mindestens 900 × 600 gross.

**Laufende Container:** Sobald einer läuft, steht oben auf jeder Seite eine Liste der Container aller beobachteten Apps: Ende der Container-ID, GPU, Modell, Laufzeit, «bereit» oder «startet noch» und die geschätzten Kosten bisher, darüber die Anzahl und der Stundensatz zusammen. Ab zwei Containern ist sie gelb umrandet; eine lange Liste lässt sich darin scrollen. Was unbekannt ist, steht als Wort da, nicht als 0. «vermutlich» vor der GPU heisst: Sie stammt aus dem Eintrag, weil nicht feststeht, womit der Container bereitgestellt wurde. Ein Bereitstellen ausserhalb der App, etwa im Terminal, kann sie nicht bemerken; die angezeigte GPU kann dann falsch sein. Als «bereit» gilt ein Container, wenn sein Log es zeigt oder er als einziger geantwortet haben kann; «Zustand wird geprüft», wenn ein Server geantwortet hat, aber vielleicht ein anderer (die App fragt dann nacheinander die Logs ab, nach je drei Versuchen nur noch alle 5 Minuten). Ohne Startzeit «wartet auf Start». Gibt es zugleich eine Fehlermeldung im Chat und wenig Höhe, bleibt von der Liste eine Zeile zum Scrollen. Jede Zeile hat ein eigenes «Stoppen», siehe unten; der Hinweis dazu steht dann kurz in der Titelzeile.

**Einzelne Container stoppen:** Das «Stoppen» einer Zeile führt nur `modal container stop <id> --yes` für diesen Container aus (ohne `--graceful`); die App und die anderen Container laufen weiter. Anfragen, die der Container gerade bearbeitet, brechen ab (Modal gibt sie allenfalls an einen anderen weiter), und treffen weiter Anfragen ein, kann Modal sofort einen neuen starten; das gilt auch für die eigenen Anfragen der App, solange «Starten» oder eine Nachricht wartet. Ein Container, der in den 2 Minuten nach einem angenommenen Befehl erscheint, ist 3 Minuten lang mit «neu» markiert. Ein fehlgeschlagener Befehl steht mit der Meldung von Modal unter der Zeile. Während ein Befehl läuft, warten weitere («Wartet …»). 30 Sekunden nach einem angenommenen Befehl lässt sich der Knopf wieder drücken, falls der Container noch in der Liste steht; liess sich die Liste nicht lesen, sagt die App, dass sie nicht weiss, ob er beendet ist. Ein einzelnes Stoppen wird nie von selbst wiederholt und führt nie zu `modal app stop`. Ganz aus: «Stoppen» in der Seitenleiste (aktives Modell) oder in der Zeile des anderen Modells oben auf der Seite.

## Voraussetzungen

- Blood 0.0.30 und Clang 16 oder neuer
- curl, nur zum Bauen: Blood lädt damit AWS-LC herunter. Zum Laufen braucht die App es nicht.
- wgpu-native: `paru -S wgpu-native`
- Modal-CLI, angemeldet
- ein API-Schlüssel (siehe «API-Schlüssel»)
- `secret-tool` (Paket `libsecret`) und ein Schlüsselbund wie KWallet oder GNOME Keyring; ohne sie wird der Schlüssel in einer Datei gespeichert
- `xdg-open` für den Knopf «Nutzung bei Modal öffnen»

Optional:

| Variable | Bedeutung |
|---|---|
| `VLLM_API_KEY` | API-Schlüssel. Hat Vorrang vor dem gespeicherten. |
| `DASHBOARD_USD_PER_HOUR` | Stundensatz für die Kostenschätzung. Hat Vorrang vor dem Satz aus `modal billing rates`. Ist beides nicht verfügbar, gilt 2.0. |
| `DASHBOARD_USD_CREDITS` | Gratisguthaben pro Monat in USD, Standard 30. |
| `DASHBOARD_PROJECT_DIR` | Datenordner mit `serve.py` und `models.json`. Ohne Angabe gilt `~/bloodmodels`, und nur dieser Ordner (siehe «Datenordner»). |
| `LLM_CONTEXT` | Kontextgrösse in Tokens, eine positive ganze Zahl; mit etwas anderem wird nicht bereitgestellt. Ohne sie gilt der Wert des Modells in `models.json`. `serve.py` liest sie beim Bereitstellen; das Dashboard liest dieselbe Variable für «Verbindungen». Sie gilt für jedes Modell. Wurde mit einem anderen Wert bereitgestellt, muss er auch hier gesetzt sein. |

Der Wert von 131072 Tokens für `qwen4-35b` beruht auf einer Schätzung mit `llama-fit-params` (rund 26 von 48 GB Grafikspeicher). Auf der L40S gemessen ist er nicht.

Beim Bereitstellen und Herunterladen setzt das Dashboard `MODEL_ID` selbst auf das gewählte Modell; ein in der Umgebung gesetztes `MODEL_ID` zählt nicht. Im Terminal wählt `MODEL_ID=<id> modal deploy serve.py`, im Datenordner ausgeführt, ein anderes als das aktive Modell.

## Installieren

Im Repo (dort, wo `install.sh` liegt):

```sh
./install.sh
```

Danach startet die App mit `bloodmodels` oder im Anwendungsmenü über «BloodModels». 

Das Skript prüft die Voraussetzungen und sagt, was fehlt und wie du es bekommst. Es ruft weder `sudo` noch Modal auf und installiert keine Systempakete. Es baut das Programm in `dashboard/`, richtet den Datenordner ein und legt an:

- `~/.local/bin/bloodmodels`: ein Startskript
- `~/.local/share/applications/bloodmodels.desktop` (oder unter `$XDG_DATA_HOME`): der Menüeintrag
- `~/.local/share/icons/hicolor/scalable/apps/bloodmodels.svg` (ebenso): das Symbol, falls das Repo `assets/bloodmodels.svg` enthält

Die App braucht weiterhin das Programm im Repo: führe das Skript im Hauptordner aus, nicht in einem Git-Worktree, und nach dem Verschieben des Repos nochmals.

Ist `~/.local/bin` nicht im PATH, einmal in fish ausführen:

```sh
fish_add_path ~/.local/bin
```

Beim Start aus dem Menü gelten Variablen nicht, die nur deine Shell setzt (etwa `VLLM_API_KEY`, `LLM_CONTEXT`, `HF_TOKEN`). Den API-Schlüssel richtest du darum besser unter «Einstellungen» ein.

### Datenordner

Im Datenordner liegen `serve.py` und `models.json` mit deinen Modellen. Er ist vom Repo getrennt: was du in der App hinzufügst, landet nie im Repo. Standard ist `~/bloodmodels`. Einen anderen wählst du beim Installieren, mit einem absoluten Pfad ausserhalb des Repos:

```sh
env DASHBOARD_PROJECT_DIR=$HOME/anderer-ordner ./install.sh
```

Das Skript merkt sich den Ordner im Startskript; spätere Aufrufe ohne die Variable verwenden ihn wieder. Eine beim Start der App gesetzte `DASHBOARD_PROJECT_DIR` hat Vorrang.

Im Terminal führst du Modal im Datenordner aus:

```sh
cd ~/bloodmodels
modal deploy serve.py
modal run serve.py::download
```

### Nochmals ausführen

Du kannst `./install.sh` jederzeit nochmals ausführen, etwa nach `git pull`:

- Das Programm wird neu gebaut, Startskript, Menüeintrag und Symbol werden neu geschrieben.
- `serve.py` im Datenordner wird auf den Stand des Repos gebracht. War es anders, bleibt die bisherige Fassung als `serve.py.bak` erhalten (weitere als `serve.py.bak2` und so fort; keine wird überschrieben). Eigene Änderungen an `serve.py` musst du also von dort zurückholen.
- `models.json` wird nur aus dem Repo übernommen, wenn der Datenordner noch keine hat. Danach wird sie nie überschrieben, auch wenn sie fehlerhaft ist. Wählst du später einen anderen Datenordner, ziehen deine Modelle nicht mit: kopiere `models.json` selbst hinüber.
- Dateien, die nicht von `install.sh` stammen (auch ein fremdes `serve.py`), werden nicht überschrieben; das Skript bricht dann ab, bevor es etwas ändert.
- Die Dateien früherer Fassungen (`~/.local/bin/bloodcloud` samt Menüeintrag und Symbol, `~/.local/bin/modal-app`, `applications/modal-app.desktop` samt Symbol, davor `modell-dashboard`) werden entfernt, sofern sie von deren `install.sh` stammen.

### Deinstallieren

`~/.local/bin/bloodmodels`, `applications/bloodmodels.desktop` und das Symbol löschen. Der Datenordner enthält deine Modelle: lösche ihn nur, wenn du sie nicht mehr brauchst.

## Bauen und starten

Von Hand, ohne Installation, im Ordner `dashboard`:

```sh
blood pkg fetch   # nur beim ersten Mal
blood build -o bloodmodels
./bloodmodels
```

Ohne `DASHBOARD_PROJECT_DIR` verwendet auch dieses Programm `~/bloodmodels`; dort müssen `serve.py` und `models.json` liegen. Ein anderer Ordner: `env DASHBOARD_PROJECT_DIR=/pfad ./bloodmodels`. Zeigt die Variable ins Repo, schreibt die App dorthin.

## Modelle

Die Seite «Modelle» zeigt die Liste aus `models.json` im Datenordner: Name, GPU mit Stundenpreis (samt Speicher und CPU, sobald Modal die Tarife genannt hat), Zustand, Dateien im Speicher und die Markierung «aktiv». Das aktive Modell ist das, mit dem der Chat spricht und auf das sich Seitenleiste und «Verbindungen» beziehen.

| Knopf | Wirkung |
|---|---|
| Aktivieren | das Fenster wechselt zu diesem Modell. Ein laufender Server des vorherigen läuft weiter und kostet Geld |
| Herunterladen / Erneut herunterladen / Download abbrechen | lädt die Dateien von Hugging Face in das Volume `modelle`, eines aufs Mal. Erneut geht es immer; was schon richtig da ist, wird nicht nochmals übertragen |
| Bereitstellen / Bereitstellen abbrechen | `modal deploy` für dieses Modell, auch erneut; nach Änderungen nötig |
| Starten | macht das Modell zuerst aktiv und weckt den Server. Kostet Geld |
| Stoppen | beendet die laufenden Container dieses Modells |
| Bearbeiten | Name, Repo, Revision, Dateien, GPU, Kontext, Abschaltzeit |
| Entfernen | nimmt das Modell nach einer Rückfrage aus der Liste. Heruntergeladene Dateien bleiben im Volume; das Dashboard löscht dort nie etwas. Eine bereitgestellte App bleibt bei Modal (beenden: `modal app stop <app>`) |

Was gerade nicht geht, steht mit dem Grund unter den Knöpfen. Laufen mehrere Modelle, zeigt jede Seite für die nicht aktiven eine Zeile mit «Stoppen»; «Status» und «Verbrauch & Guthaben» führen alle laufenden mit geschätzten Kosten auf.

**Herkunft der Dateien:** Beim Herunterladen vermerkt die Bibliothek von Hugging Face neben jeder Datei im Volume den Commit. Das Dashboard liest diesen Vermerk und warnt, wenn er nicht zur Revision des Modells passt oder fehlt. Nach einer Änderung von Repo oder Revision also «Erneut herunterladen»; sonst verwendet der Server weiter die alten Dateien.

**Bereitgestellt und eingetragen:** Das Dashboard merkt sich in `~/.config/bloodmodels/apps.json` (oder unter `$XDG_CONFIG_HOME`), mit welchen Dateien, GPU, Kontext und Abschaltzeit es jede App zuletzt bereitgestellt hat, und zeigt auch nach einem Neustart an, wenn ein erneutes Bereitstellen nötig ist. Schlüssel und Token stehen dort nicht. Weiss es das nicht, etwa nach dem Bereitstellen im Terminal, sagt die Karte das. Hat das Dashboard eine App einmal selbst bereitgestellt, bemerkt es ein späteres Bereitstellen im Terminal mit anderen Angaben nicht.

**Entfernte Modelle:** Ist die App eines entfernten Modells noch bereitgestellt, behält das Dashboard sie im Auge, auch nach einem Neustart. Weckt sie jemand, erscheint sie mit «Stoppen», bis sie endet. Entfernen lässt sich ein Modell erst, wenn sicher nichts mehr läuft: nicht kurz nach einem Weckversuch und erst 5 Minuten nach einem «Stoppen».

**`models.json`:** Fehlt die Datei plötzlich, ändert das Dashboard nichts, statt eine neue Liste anzulegen. Wurde ein Modell anderswo geändert, während hier das Formular offen war, wird nicht gespeichert. Eine Sperre zwischen mehreren Fenstern gibt es nicht: Speichern zwei im selben Augenblick, gilt die letzte Änderung.

**Hinzufügen:** bei Hugging Face suchen oder die Adresse eines Repos einfügen und eine GGUF-Datei wählen, einen Vorschlag übernehmen oder alles von Hand eingeben. Bei geteilten Modellen genügt ein Teil oder ein Muster wie `name-*-of-00004.gguf`. Vorgewählt ist die günstigste GPU, auf die Modell und Kontext schon nach der tiefen Schätzung mit Reserve passen; kostet eine sicher passende höchstens das 1,3-Fache, ist es diese. Ohne bekannte Preise gilt die Reihenfolge von günstig nach teuer. Eine knappe Wahl ist mit «knapp» markiert, samt Aufpreis zur günstigsten sicher passenden GPU. Beim Bearbeiten bleibt die GPU, bis du sie änderst («Vorschlag wählen»); eine geänderte steht vor dem Speichern mit altem und neuem Preis da. Passt es auf keine, ist auch keine vorgewählt. Die Angabe, ob etwas passt, ist aus Dateigrösse und Kontext geschätzt, nicht gemessen.

**Token für Hugging Face:** nur für geschützte oder private Repos, deren Bedingungen du auf huggingface.co angenommen hast. Eingetippt bleibt es nur im Speicher, bis das Fenster geschlossen oder «Entfernen» gedrückt wird; sonst gilt `HF_TOKEN`. Die Eingabe ist beim Tippen lesbar. Beim Herunterladen geht es nur an den Download, nicht an die bereitgestellte App.

**Eine App pro Modell:** Jedes Modell hat eine eigene Modal-App mit eigener Adresse, statt dass eine App umgeschaltet wird. So bleiben Modelle unabhängig bereitgestellt, und ein Wechsel braucht kein erneutes Bereitstellen. Dafür können mehrere gleichzeitig laufen und Geld kosten.

## API-Schlüssel

Geprüft wird der Schlüssel allein von Modal; der Server selbst hat keinen und braucht kein Modal-Secret. Das Dashboard nimmt den ersten, den es findet:

1. die Umgebungsvariable `VLLM_API_KEY`
2. den Schlüsselbund des Systems
3. die Datei `~/.config/bloodmodels/key` (oder unter `$XDG_CONFIG_HOME`), die nur du lesen kannst. Sie entsteht nur, wenn der Schlüsselbund nicht erreichbar oder gesperrt ist, und wandert von selbst in den Schlüsselbund, sobald er es nicht mehr ist. Lag dort ein anderer Schlüssel, kommt dieser zu den vorherigen. Vor jeder Änderung prüft das Dashboard mit einem Probeeintrag, ob der Schlüsselbund wirklich offen ist; er fragt dann vielleicht nach dem Passwort.

Der Schlüssel ist ein **Proxy-Token** deines Modal-Workspace. Modal weist jede Anfrage ohne ihn ab, bevor ein Container startet. So erzeugst du ihn:

```sh
modal workspace proxy-tokens create --name bloodmodels
```

Gib beide Teile mit einem Punkt verbunden ein: `wk-….ws-…`. Das Geheimnis zeigt Modal nur beim Erzeugen. Danach einmal für die Umgebung freigeben, sonst antwortet Modal mit 401: `modal workspace proxy-tokens allow wk-… main`. Sperren kannst du ihn nur bei Modal (`modal workspace proxy-tokens delete`).

**Wer schon bereitgestellt hat:** Alte Bereitstellungen bleiben offen, bis du jedes Modell neu bereitstellst oder seine App stoppst (`modal app stop <app>`). Gib zuerst den Token ein und stelle dann neu bereit.

Eingerichtet wird er unter «Einstellungen»: eintippen und «Übernehmen» (die Eingabe ist beim Tippen lesbar). «Anzeigen» zeigt ihn höchstens eine Minute lang, «Kopieren» legt ihn in die Zwischenablage. «Neu einlesen» fragt den Schlüsselbund nochmals, etwa nach dem Entsperren. «Schlüssel hier entfernen» löscht die gespeicherten Schlüssel auf diesem Rechner, nicht den bei Modal. Ist der Schlüsselbund dabei nicht erreichbar, meldet das Fenster, dass dort noch ein Schlüssel liegen kann. Fehlt der Schlüssel oder lehnt ihn der Server ab, führt auf jeder anderen Seite ein Knopf dorthin. Was einen Schlüssel ersetzt oder die gespeicherten löscht, muss ein zweites Mal bestätigt werden.

Ein neuer Schlüssel ist zuerst nur vorgemerkt; der bisherige bleibt in Gebrauch, bis du «Diesen Schlüssel verwenden» drückst. Der ersetzte Schlüssel kommt zu den «vorherigen», ebenso ein vorgemerkter, den ein neuer ablöst. «Wieder verwenden» tauscht einen davon mit dem jetzigen. Vorherige Schlüssel bleiben, bis du sie einzeln oder mit «Schlüssel hier entfernen» löschst. Das Dashboard überschreibt nie einen gespeicherten Schlüssel, der nicht noch an einer anderen Stelle gespeichert ist.

Gut zu wissen:

- Mehrere Dashboard-Fenster können sich die Schlüssel teilen. Ändern kann sie immer nur eines aufs Mal; hat ein anderes sie inzwischen geändert, liest das Fenster sie neu ein und führt nichts aus.
- Ob der Schlüssel stimmt, zeigt erst eine Chat-Antwort.
- Ist `VLLM_API_KEY` gesetzt, wird ein gespeicherter Schlüssel hier erst benutzt, wenn die Variable entfernt und das Dashboard neu gestartet ist.

## Verbindungen

Je eine Karte für OpenCode, Claude Code und OpenAI-kompatible Programme. Sie zeigt den Zustand (nicht installiert, nicht verbunden, verbunden mit einem Modell, veraltet, fremde Datei im Weg), den eigenen Befehl und, falls eine Aktion nicht geht, den Grund. Agent-Werkzeuge halten den Server wach und kosten Geld, solange sie arbeiten.

- **«Verbinden»** zeigt zuerst eine Vorschau: jede Datei, ob sie neu angelegt, geändert oder gelöscht wird, den Text, der dazukommt und wegfällt, den Ort der Sicherung und Warnungen. Geschrieben wird erst mit «Jetzt ändern»; «Abbrechen» ändert nichts. Hat sich seit der Vorschau eine Datei oder das Modell geändert, wird nichts geschrieben und eine neue Vorschau gezeigt. Nach einem Modellwechsel steht die Karte auf «Veraltet»: nochmals verbinden.
- **«Testen»** startet den installierten Befehl und schickt eine echte Anfrage («Antworte nur mit OK»): bei OpenCode und Claude Code das Programm selbst, beim Befehl für OpenAI-kompatible Programme die App, mit den Werten, die der Befehl setzt. **Sie weckt den Server und kostet Geld.** Ist der Server nicht bereit, wird er zuerst gestartet. Der Test läuft in einem leeren Ordner, höchstens 10 Minuten, und lässt sich abbrechen; ein gestarteter Server läuft dann weiter. Angezeigt wird das Ende der Antwort oder des Fehlers. «Testen» geht erst, wenn die Verbindung zum aktiven Modell passt und ein Schlüssel gespeichert oder `VLLM_API_KEY` gesetzt ist.
- **«Trennen»** entfernt nach derselben Vorschau nur, was das Dashboard angelegt hat: seine Skripte, bei OpenCode seinen Eintrag und die Änderung am Menüeintrag von OpenCode Desktop. Spätere eigene Änderungen an der Konfiguration bleiben. Eine Datei, in der sonst nichts steht, wird gelöscht.

Geschrieben werden nur diese Dateien:

| Programm | Datei | Aufruf |
|---|---|---|
| OpenCode | `~/.local/bin/opencode-modal`, dazu der Provider `modal-dashboard` in `~/.config/opencode/opencode.jsonc` (falls vorhanden) oder `opencode.json`; mit OpenCode Desktop auch `~/.local/bin/opencode-desktop-modal` und die `Exec`-Zeilen in `~/.local/share/applications/opencode-desktop.desktop` bzw. `ai.opencode.desktop.desktop` | `opencode-modal`; es startet mit `modal-dashboard/<Kennung>`, das Standardmodell bleibt. «Testen» benutzt die eigenen OpenCode-Einstellungen, speichert eine Sitzung und kann Anfragen wiederholen |
| Claude Code (inoffiziell) | `~/.local/bin/claude-modal` | `claude-modal`; eigenes Konfigurationsverzeichnis `~/.config/bloodmodels/claude`, `~/.claude` bleibt unberührt |
| OpenAI-kompatibel | `~/.local/bin/modal-openai` | `modal-openai PROGRAMM [ARGUMENTE]` setzt `OPENAI_BASE_URL`, `OPENAI_API_KEY` und `OPENAI_MODEL` |

Vor jeder Änderung an der OpenCode-Konfiguration und am Menüeintrag entsteht daneben eine Sicherung `<Name>.modal-backup-<Zeit>` (nur für dich lesbar). Gleichnamige Dateien und Einträge, die nicht vom Dashboard stammen, werden nie geändert. Der Schlüssel steht in keiner dieser Dateien: Die Skripte holen ihn beim Start aus `VLLM_API_KEY`, sonst aus dem Schlüsselbund oder der Schlüsseldatei. Liegt `~/.local/bin` nicht im `PATH`, warnt die Karte.

**Denkstufe in OpenCode:** Zur Auswahl stehen `low`, `medium`, `high` und `xhigh`. `medium` sendet `high`, weil das Modell keine mittlere Stufe kennt.

**OpenCode Desktop:** Ein Start aus dem Anwendungsmenü kennt `VLLM_API_KEY` nicht. Gibt es in `~/.local/share/applications` (oder unter `$XDG_DATA_HOME`) `opencode-desktop.desktop` oder `ai.opencode.desktop.desktop`, legt «Verbinden» das Skript `~/.local/bin/opencode-desktop-modal` an und setzt es in den `Exec`-Zeilen vor den bisherigen Befehl; die bisherige Zeile steht als Kommentar darüber, und die Datei wird vorher gesichert. «Trennen» stellt sie Byte für Byte wieder her. Eine von Hand geänderte `Exec`-Zeile wird nicht überschrieben. Fehlt nur die Kommentarzeile (KDE entfernt Kommentare beim Speichern), nimmt «Trennen» das Skript trotzdem aus der Zeile. Findet «Trennen» keinen Menüeintrag zum Zurücksetzen, bleibt das Skript liegen. Ohne Menüeintrag fällt dieser Schritt weg; systemweite Einträge werden nicht angerührt.

Nach «Verbinden» und «Trennen» OpenCode Desktop vollständig beenden und neu starten. Das Skript startet die App immer. Ohne Schlüssel erscheint eine Meldung. Läuft der Hintergrunddienst `opencode-cli serve --service` noch ohne den aktuellen Schlüssel, beendet das Skript ihn nur, wenn kein anderer Prozess von dir «opencode» im Namen oder in der Befehlszeile trägt (der Einhänge-Prozess des AppImage zählt nicht); andernfalls bittet es dich, OpenCode vollständig zu beenden (auch in Terminals). Das kann auch an einem unbeteiligten Programm liegen, etwa einem Editor mit einer Datei, deren Name «opencode» enthält.

Claude Code installierst du mit `paru -S claude-code`. Anthropic unterstützt keine anderen Modelle als Claude.

## Netzwerk

Die App fragt Hugging Face und die Modellserver selbst, mit TLS aus Blood (AWS-LC, ins Programm gebaut).

- Nur TLS 1.3. Zertifikat und Rechnername werden gegen die Zertifikate des Systems geprüft; abschalten lässt sich das nicht.
- Ohne TLS geht nichts hinaus, ausser an 127.0.0.1.
- Kein Proxy: `HTTPS_PROXY` und die Einstellungen des Systems werden nicht gelesen.
- Weiterleitungen folgt die App nur innerhalb der Schnittstelle von huggingface.co. Das Token für Hugging Face geht nur an huggingface.co, der API-Schlüssel nur an den Modellserver.
- Eine Nachricht wird nicht von selbst ein zweites Mal gesendet, ausser der Server meldet, dass er noch lädt (HTTP 503).
- Die Auflösung eines Namens und der Aufbau einer Verbindung lassen sich nicht unterbrechen. Wird das Fenster gerade dann geschlossen, kann das Beenden bis zum Ende dieses Schritts dauern (die Verbindung höchstens 20 Sekunden).

## Gut zu wissen

Was Geld kostet:

- **Jede Anfrage an den Server weckt ihn und kostet Geld.** Das gilt für jede Chat-Nachricht und für «Starten».
- Das Laden eines Modells kann mehrere Minuten dauern. Solange steht oben, seit wann es läuft und was eine Stunde kostet.
- «Starten» fragt wiederholt `/health` ab (jeweils etwa 5 Sekunden nach der letzten Antwort), bis der Server bereit ist, höchstens 15 Minuten lang.
- **Das Schliessen des Fensters stoppt den Server nicht.** Läuft gerade ein «Stoppen», auch das eines einzelnen Containers, wird es für die bereits bekannten Container noch ausgeführt. Ein Container, der erst danach erscheint, wird nicht mehr gestoppt. Die ganze App wird dabei ebenfalls gestoppt, wenn das noch aussteht, wenn beim «Stoppen» ein Start oder eine Nachricht wartete, wenn eine abgebrochene oder unbeantwortete Nachricht den Server noch wecken könnte (auch noch in den 5 Minuten danach) oder wenn schon ein Container zurückgekommen war.
- Läuft beim Schliessen ein Download, wird er wie mit Ctrl-C abgebrochen, damit er auch bei Modal endet. Das Beenden dauert dann bis zu fünf Sekunden. Schon fertig geladene Dateien können im Volume bleiben.
- Ctrl-C (ebenso `kill` oder das Schliessen des Terminals) beendet die App sauber, wie das Schliessen des Fensters. Bei `kill -9` entfällt dieses Aufräumen.
- «Stoppen» beendet die laufenden Container. Die App bleibt dabei auf Modal bereitgestellt und startet bei der nächsten Anfrage wieder.
- **Kommt ein Container zurück, wird die ganze App gestoppt.** Erscheint während eines «Stoppens» oder in den 5 Minuten danach innert etwa 60 Sekunden nach einem angenommenen Stopp-Befehl ein neuer Container (etwa weil bei Modal noch Anfragen warten), führt die App `modal app stop` aus, mit der Kennung der bereitgestellten App, sonst mit ihrem Namen. Ein einzelnes spätes Wecken wird nur mit `modal container stop` beendet; kommt danach nochmals einer, auch erst später, folgt `modal app stop`. Dasselbe geschieht, wenn die Stopp-Befehle für die Container 60 Sekunden lang nur fehlschlagen. Laufen danach noch Container, werden sie wieder einzeln gestoppt. «Stoppen» bricht auch ein laufendes Bereitstellen dieser App ab, und ein neues Bereitstellen hebt die 5 Minuten auf. Danach steht «Nicht bereitgestellt», und «Bereitstellen» bringt die App zurück. Schlägt der Befehl fehl, steht der Fehler samt Befehl zum Selbermachen da, und er wird wiederholt. Container, deren Zuordnung unklar war, lösen das nie aus.
- Läuft ein Container weiter, obwohl Modal den Stopp-Befehl angenommen hat, wiederholt die App den Befehl etwa alle 10 Sekunden, bis kein Container mehr aufgeführt ist. Nach 2 Minuten lässt sich das mit «Nicht mehr warten» beenden; der Server läuft dann möglicherweise weiter und kostet Geld. Schliesst du das Fenster vorher, wird er nur noch einmal gesendet.
- Nach «Stoppen» wird 5 Minuten lang auch jeder neu erscheinende Container gestoppt, selbst wenn ihn ein anderer Client geweckt hat (siehe oben: kommt er wieder, die ganze App). Das gilt nur, solange die App läuft, und endet, sobald du hier «Starten» oder «Nicht mehr warten» drückst oder eine Nachricht sendest.

Anzeige:

- Der Status stammt aus `modal container list`, ergänzt durch die Antworten des Servers und dessen Log. «Unbekannt» heisst, dass die Liste noch nie abgefragt werden konnte.
- «Wurde geweckt» heisst, dass eine Anfrage hinausging, aber noch kein Container aufgeführt ist. Es kann also noch einer starten und Geld kosten. Der Hinweis endet, sobald der Container erscheint, mit «Stoppen» oder nach 15 Minuten.
- «Zuordnung unklar» heisst, dass Container unter dem Namen einer App laufen, Modal aber gerade nicht sagt, ob es der Server oder ein Download ist. Der Status ist dann «Unbekannt». «Stoppen» wird vorgemerkt und ausgeführt, sobald feststeht, dass es der Server ist; ein Download wird nie gestoppt. Schliesst du das Fenster vorher, wird nicht gestoppt. Von Hand geht es mit `modal container stop <id>`.
- «Nicht bereitgestellt» heisst, dass `modal app list` keine bereitgestellte App des aktiven Modells zeigt. «Bereitstellen» führt dann im Datenordner `modal deploy serve.py` aus. Ein Bereitstellen im Terminal merkt die App innert etwa 30 Sekunden selbst. Bis dahin schickt sie nichts an den Server.
- «Bereitstellen abbrechen» oder das Schliessen des Fensters beendet ein laufendes Bereitstellen. Ein laufender Server bleibt davon unberührt.
- Schlägt «Starten» oder eine Nachricht fehl, steht der Grund oben auf jeder Seite in einem roten Feld, auf der Seite «Chat» klein in roter Schrift (bei einer Nachricht im Verlauf selbst).
- Die Kosten der Sitzung sind eine Schätzung: Laufzeit der Container mal Stundensatz. Jeder Container zählt mit dem Satz der GPU, mit der die App bereitgestellt war, als er erschien; eine Änderung in der Liste ändert daran nichts. Zur Laufzeit zählt auch die Zeit, die ein Container schon vor dem Öffnen des Fensters lief; früher beendete Container fehlen. Auf der Seite «Status» steht, woher der Satz stammt.
- Das Restguthaben ist berechnet (Gratisguthaben minus Verbrauch), weil Modal dafür keinen Befehl anbietet.
- Die Abrechnungsdaten von Modal können verzögert sein.
- Die GPU-Auslastung wird absichtlich nicht angezeigt.

Chat:

- Die Ansicht bleibt beim neuesten Text, auch während die Antwort wächst. Mit dem Mausrad nach oben bleibt sie stehen, wo du liest; ganz nach unten gescrollt oder mit «Zu den neuesten» folgt sie wieder, ebenso wenn an der gelesenen Stelle nichts mehr weiter unten steht (etwa in einem breiteren Fenster). Eine Bildlaufleiste und das Blättern mit der Tastatur gibt es nicht.
- Die Antworten des Modells werden als Markdown formatiert, auch während sie erscheinen: Überschriften, fett und kursiv, Listen (auch nummerierte und verschachtelte), Zitate, Code und Codeblöcke, Tabellen. Ein noch offener Codeblock gilt schon als Codeblock, halb angekommene Markierungen werden zurückgehalten oder, bei Code und Fettschrift, vorläufig geschlossen; einzelne Sternchen bleiben stehen. Deine Nachrichten, der Gedankengang und Fehler bleiben Text, wie er ankommt.
- Grenzen der Darstellung: Links sind nicht anklickbar (das Ziel steht grau dahinter, geladen wird nichts, auch keine Bilder), Text lässt sich nicht markieren oder kopieren, Code hat keine Syntaxfarben und keinen Hintergrund innerhalb einer Zeile, Durchgestrichenes ist grau, Zitate sind eingerückt und grau ohne Strich. Kursiv braucht die Schrift «Noto Sans»; fehlt sie, steht es aufrecht. Farbige Emojis und chinesische, japanische oder koreanische Zeichen erscheinen als leere Kästchen (`ui` hat unter Linux nur eine Ersatzschrift).
- Fehler stehen klein und rot im Verlauf.
- Die Antwort erscheint laufend. Denkt das Modell zuerst nach, steht darunter «Denkt nach …» mit der Wartezeit.
- Der Gedankengang ist ein Zusatz und zuerst eingeklappt: «Gedankengang anzeigen» öffnet ihn für diese eine Antwort, über der Antwort, «Gedankengang ausblenden» schliesst ihn wieder, auch schon während das Modell nachdenkt. Offen bleibt er, bis du ihn schliesst oder «Neuer Chat» wählst. Passt das Gespräch nicht ganz ins Fenster, bleibt die Ansicht beim Öffnen und Schliessen stehen, wo sie ist, und der Text klappt nach unten auf; nur bei der Antwort, die gerade entsteht und der die Ansicht folgt, folgt sie weiter. Kam nur ein Gedankengang und keine Antwort, steht in der Blase «Keine Antwort erhalten.» Der Gedankengang wird bei späteren Nachrichten nicht mitgeschickt.
- Bis zum ersten Zeichen zeigt das Fenster, wie lange es schon wartet. Lädt der Server das Modell noch (HTTP 503), wird die Nachricht etwa alle 5 Sekunden erneut versucht, höchstens 15 Minuten lang. Jeder Versuch ist eine Anfrage an den Server.
- «Abbrechen» beendet die Anfrage; was schon da ist, bleibt stehen. Eine Nachricht, die noch auf die App-Liste wartet, kommt ins Eingabefeld zurück. «Abbrechen» stoppt den Server nicht.
- Bricht die Antwort mit einem Fehler ab, bleibt das Angekommene stehen, und darunter steht der Grund. Eine Anfrage dauert höchstens 15 Minuten.
- Jede Nachricht schickt das ganze Gespräch mit. Ein langes Gespräch kann die Kontextgrenze (bei `qwen4-35b` 131072 Tokens) überschreiten; der Server lehnt die Anfrage dann ab. Mit «Neuer Chat» beginnst du von vorn.
