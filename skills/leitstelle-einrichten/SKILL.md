---
name: leitstelle-einrichten
description: "Richtet den persönlichen Teil der Leitstelle ein: fragt Tracker je Repo, Assignee, Startwerte, Übergabe, Umgebung und Jev ab, schreibt `lokal.md` und prüft die Voraussetzungen."
argument-hint: "optional: prüfen (nur prüfen, nichts ändern)"
disable-model-invocation: true
---

# Leitstelle einrichten

Den persönlichen Teil der Einrichtung mit dem Menschen durchgehen. Das Mechanische (Plugin, Hook,
Import-Zeilen, Skill-Links) macht `~/.claude/leitstelle/einrichten.sh`. Dieser Skill fragt, schreibt
`~/.claude/leitstelle/lokal.md` und prüft. Er ist wiederholbar: Ein zweiter Lauf ändert nur, was der
Mensch ändern will. Argumente: `$ARGUMENTS`

## 1. Stand lesen

`~/.claude/leitstelle/lokal.md` (falls vorhanden) und `~/.claude/leitstelle/lokal.beispiel.md` lesen.
Dann prüfen und je Prüfung Befehl und Ergebnis nennen:

- **Ordner:** `~/.claude/leitstelle` ist ein Git-Klon.
- **Skills:** Zu jedem Ordner unter `~/.claude/leitstelle/skills/` gibt es einen Link in
  `~/.claude/skills/`.
- **Regeln:** `~/.claude/CLAUDE.md` enthält die Import-Zeilen für `arbeitsweise.md` (oder
  `arbeitsweise_en.md`) und `lokal.md`.
- **Plugins:** In `~/.claude/settings.json` ist `mattpocock-skills` an und `superpowers` aus.
- **Werkzeuge:** `git` und `jq`; `gh` mit `gh auth status`, wenn ein Repo GitHub nutzt.
- **Rechte:** je GitHub-Repo der Tabelle `gh api repos/<owner/repo> --jq .permissions`. Sind
  `push`, `maintain` und `admin` alle `false`, startet die Leitstelle dort nichts (`leitstelle`,
  Schritt 2, Rechte); das in Schritt 2 bei Frage 2 nennen.
- **`schwer`:** `command -v schwer`. Fehlt es, laufen schwere Befehle direkt; das ist kein Mangel.
- **Umgebung:** `hostname`, ob die Session per SSH läuft (`$SSH_CONNECTION` gesetzt), und per
  `ToolSearch` die Werkzeuge `claude-in-chrome` und `computer-use`; gibt es `claude-in-chrome`, mit
  `list_connected_browsers` nachsehen, ob ein Browser verbunden ist.
- **Begehung** (nur wenn `lokal.md` eine Zeile „Begehung:“ hat): `command -v playwright-cli`, dann
  die Probe: Eine eigene Sitzung (`-s=leitstelle-probe`) öffnet und schließt sich
  (`open --browser=chromium`, dann `close`), mit
  `PLAYWRIGHT_MCP_OUTPUT_DIR` auf einen Ordner aus `mktemp -d`. Sie belegt Werkzeug und Browser.
- **Schwellen:** Hat `lokal.md` „Schwelle“, aber keine Zeile „Schwelle Woche“: melden („bisher galt
  Schwelle für beide Limits“) und in Schritt 2 die Zeile vorschlagen.
- **Jev** (nur wenn `lokal.md` einen Abschnitt „Jev“ hat): `~/.config/leitstelle/jev.env`
  vorhanden, Rechte 600, enthält eine Zeile `TYPESAFE_API_KEY=` (nur so prüfen, nie den Wert
  zeigen); `~/.config/leitstelle/sperrliste` vorhanden und nicht leer.
- **Bauart:** Per `ToolSearch` nach `mcp__ccd_session__start_session` suchen. Gibt es das Werkzeug,
  läuft `/leitstelle` hier. Sonst gilt der Weg ohne Leitstelle aus
  `~/.claude/leitstelle/spickzettel.md`.

Fehlt etwas Mechanisches: dem Menschen `bash ~/.claude/leitstelle/einrichten.sh` anbieten und es auf
sein Ja ausführen. Danach die Prüfungen wiederholen.

Fertig, wenn jede Prüfung ein Ergebnis hat. Lautet das Argument `prüfen`: Ergebnis zeigen und enden.

## 2. Fragen

Eine Runde in der Form aus **Nachrichten an den Menschen**
(`~/.claude/leitstelle/skills/leitstelle/gemeinsam.md`). Jede Frage nennt den heutigen Wert aus
`lokal.md` als Empfehlung, so dass „ja“ ihn behält; ohne `lokal.md` die Empfehlung unten. Was sich nachsehen lässt, sieht ein Subagent
nach, statt den Menschen zu fragen: Teams und Projekte im Tracker, Repo-Namen, `gh repo view`.

1. **Tracker:** einer für alle Repos oder je Repo einer? Drei Arten:
   - Tickets über einen MCP (z. B. Linear): Team, Ticket-Kennung, Projekt je Repo.
   - GitHub Issues über `gh issue`.
   - Lokal: Markdown unter `.scratch/` im Repo.
2. **Repos:** Welche Repo-Ordner, und je Repo welches Projekt bzw. welcher Tracker? Das Repo dieser
   Session vorschlagen.
3. **Assignee:** ein Name oder „keiner“.
4. **Leitstelle:** Grenze, Schwelle (5-Stunden-Limit) und Schwelle Woche, Empfehlung jeweils der
   Wert aus `lokal.beispiel.md` (Grenze auf einem geteilten oder schwachen Rechner weniger), Modell der
   Untersessions (Empfehlung: das Modell, mit dem die Leitstelle laufen soll, ausdrücklich, z. B.
   `claude-opus-5-5`; leer erbt jede Untersession, was beim Start im Picker der Leitstelle steht).
   Übergabe je Repo: Merged dort jemand anderes? Kann ein Merge Kunden erreichen (das Repo deployt
   vom Default-Branch auf Produktion, automatisch oder per Release-Tag)? Ist eins davon ja:
   Empfehlung Übergabe für das Repo (Zeile „Übergabe: owner/repo, …“).
5. **Umgebung:** Rechner und Browser so, wie die Prüfung sie fand (Empfehlung); der Mensch
   ergänzt, was sie nicht sehen kann (etwa „Browser nur, wenn ich ihn verbinde“). Bei SSH dazu der
   SSH-Host: der Alias, mit dem er sich von seinem Rechner aus verbindet (Zeile „SSH-Host:“; optional,
   ohne ihn trägt die Übergabe-Seite einen Platzhalter im Befehl für die Weiterleitung).
   Begehung je Repo (Zeile „Begehung: owner/repo, …“): Hat das Repo eine Oberfläche, die lokal mit
   eigenen Daten startet (Demo-Modus, lokale Datenbank, Seed)? Empfehlung: nur solche Repos, sonst
   keine Zeile. Fehlt dafür `playwright-cli` oder sein Browser (Probe aus Schritt 1; lief sie dort
   nicht, jetzt): die Befehle
   aus dem README (Abschnitt zur Begehung)
   zeigen und auf sein Ja ausführen, den Install nach **Prüfen** (`gemeinsam.md`).
6. **Jev:** an oder aus (Empfehlung: aus). Bei an: Sperrliste (Empfehlung: Namen aller Kunden; die
   Datei schreibt der Mensch oder diese Session nach seinem Diktat, nie ins Repo), Jev bei
   Menschenfragen je Repo (Empfehlung: aus bis zu einem Vergleich gegen einen Subagent; an für ein
   Repo erst, wenn dessen Kunden- und Mandantennamen in der Sperrliste stehen; Zeile „an für
   owner/repo, …“, ein bloßes „an“ gilt für alle Repos), Merge mit Jev
   (Empfehlung: aus; sonst je Repo `owner/repo` und Mindestwert, nur Repos, deren Regeln den Merge
   nicht an das Wort des Menschen binden und deren Merge keine Kunden erreicht).
7. **Sprache der Regeln:** Deutsch oder Englisch.

Fertig, wenn jede Frage eine Antwort hat.

## 3. Schreiben

`lokal.md` nach dem Muster in `lokal.beispiel.md` schreiben: nur die gewählte Tracker-Art, die
Repo-Tabelle, der Assignee, die Abschnitte „Leitstelle“, „Umgebung“ und, wenn gewählt, „Jev“. Vorher zeigen, was sich gegenüber der alten
Datei ändert, und auf ein Ja warten.

- Zugangsschlüssel kommen nie in `lokal.md`. Jevs Schlüssel trägt der Mensch selbst in
  `~/.config/leitstelle/jev.env` ein (`chmod 600`); dafür `mattpocock-skills:wizard` aufrufen.
  Den Wert nie im Chat erfragen oder zeigen.
- Englische Regeln: in `~/.claude/CLAUDE.md` die Zeile `@~/.claude/leitstelle/arbeitsweise.md` durch
  `@~/.claude/leitstelle/arbeitsweise_en.md` ersetzen, für Deutsch umgekehrt.

## 4. Prüfen

- `git -C ~/.claude/leitstelle status --short` zeigt `lokal.md` nicht.
- Bei Jev an: `printf 'Frage: Is this a test?\n---\ntest\n' | JEV_TROCKEN=1 bash
  ~/.claude/leitstelle/skills/leitstelle/jev.sh frage noul` zeigt die Anfrage, ohne zu senden;
  danach derselbe Aufruf ohne `JEV_TROCKEN=1` endet mit 0.
- Bei einer Zeile „Begehung:“: Die Probe aus Schritt 1 gelingt, jetzt ausgeführt.
- Je Repo der Tabelle, das auf diesem Rechner liegt: ein lesender Aufruf am Tracker gelingt (ein
  Ticket listen, `gh issue list --limit 1`, oder der Ordner `.scratch/` lässt sich anlegen).

Fertig, wenn `lokal.md` geschrieben ist und jede Prüfung ein Ergebnis hat. Zum Schluss dem Menschen
sagen:

- Die Angaben gelten ab der nächsten Session.
- In der Desktop-App schaltet er superpowers einmal von Hand aus: „+“ → Plugins → Manage plugins.
- Probe: neue Session an einer Repo-Wurzel, „Welcher Tracker und welches Projekt gelten hier?“
