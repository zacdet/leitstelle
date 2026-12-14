---
name: umsetzen
description: "Trupp: ein Ticket von der Reservierung bis zum offenen, grünen PR umsetzen. Nur aufrufen, wenn ein Auftrag oder der Mensch `umsetzen` ausdrücklich nennt."
argument-hint: "<TICKET>, oder: nachziehen | nacharbeit <TICKET> | nachweis <TICKET> | vorschau <TICKET> | vorschau aus <TICKET>"
---

# Umsetzen

Als **Trupp** ein Ticket bis zum offenen, grünen PR bringen. Argumente: `$ARGUMENTS`

Lies zuerst `~/.claude/leitstelle/skills/leitstelle/gemeinsam.md` vollständig (Begriffe, Quellen,
Angenommen, Meldung, Nachrichten an den Menschen, Vorbehalte des Menschen, Worktree, Prüfen).
Lautet der Auftrag `nachziehen`, `nacharbeit <TICKET>`, `nachweis <TICKET>` oder `vorschau …`,
direkt zum Abschnitt **Nachziehen**, **Nacharbeit vor dem Merge**, **Nachweis** bzw. **Vorschau**.

## 1. Reservieren

Ticket, Kommentare und Parent (die Spec) lesen. Steht das Ticket schon auf `In Progress` oder
`In Review`, oder gibt es einen offenen PR dazu: **Meldung** `MAYDAY` und Ende. Sonst Ticket auf
`In Progress` setzen, mit Assignee. Das ist die Reservierung und der erste Schreibzugriff der Session.

Die Spec einmal ganz lesen. Danach nur gezielt (`fields`, einzelne Kommentare): Jeder Abruf und
jedes Schreiben an ihrer Beschreibung bringt den ganzen Text zurück in den Kontext.

## 2. Branch

Den aktuellen Branch gegen die Branch-Regel des Repos prüfen. Die App vergibt Worktree-Branches mit
eigenem Präfix und Suffix: vor dem ersten Push mit `git branch -m` auf den Regel-Namen umbenennen.
Den Worktree nach **Worktree** aus `gemeinsam.md` auf den aktuellen Default-Branch bringen und die
Abhängigkeiten installieren.

Fertig, wenn `git branch --show-current` den Regel-Namen zeigt und nicht den Default-Branch,
`git merge-base --is-ancestor origin/<Default-Branch> HEAD` Exit 0 gibt und die Abhängigkeiten
installiert sind.

## 3. Bauen

Das Skill-Werkzeug mit `mattpocock-skills:tdd` aufrufen und an den Testpunkten der Spec arbeiten.
Die Umsetzungs-Regeln des Repos gelten (z. B. Design-Skill vor UI-Arbeit, Schema-Änderung als
Migration im selben PR). Entscheidungen unterwegs: **Angenommen** aus `gemeinsam.md`; eine
Menschenfrage beendet den Zug mit **Meldung** `SPRECHWUNSCH` (mit Frage-Karte: `gemeinsam.md`).

Braucht ein Test oder der PR die Kennung eines neuen Tickets (Befund, Folgearbeit): erst das Ticket
anlegen, dann die Kennung schreiben. Parallele Trupps ziehen Nummern aus demselben Zähler. Solche
Tickets hängen am Sammel-Ticket, das die Spec nennt, nie an der Spec selbst.

Fertig, wenn jedes Abnahmekriterium des Tickets durch einen Test oder eine Prüfung gedeckt ist.

## 4. Prüfen

Die Prüfbefehle des Repos für den **Ausschnitt** des Tickets nach **Prüfen** aus `gemeinsam.md`
ausführen und die tatsächliche Ausgabe aufheben; sie kommt wörtlich in den PR. Danach, wo sie gilt,
die **Begehung** (unten).

## 5. Review

Das Skill-Werkzeug mit `mattpocock-skills:code-review` (voller Name) aufrufen. Fester Punkt: der
Default-Branch. Spec-Quelle: Ticket → Parent. Die Review-Agenten laufen im Hintergrund: Den Zug mit
**Meldung** `LAGEMELDUNG` („Review läuft“) beenden; ihre Ergebnisse wecken die Session. Befunde
beheben. Ab hier löst ein Subagent den Zug aus: Die Meldung am Ende von **6. PR** geht nach
**Senden** (`gemeinsam.md`) an die Leitstelle.

## 6. PR

Commit-Betreff nach Repo-Regel, Push, PR gegen den Default-Branch. Scheitert der Push an fehlenden
Rechten: sofort **Meldung** `MAYDAY`, ohne Fork. Den Text mit
`mattpocock-skills:pr` formen. Hat das Repo eine PR-Vorlage (`.github/pull_request_template*.md`
oder `.github/PULL_REQUEST_TEMPLATE/`), ist sie das Gerüst: ihre Pflichtabschnitte ausfüllen, die
Ausgaben der Prüfungen in ihren Prüf-Abschnitt, falls sie einen hat; danach die vier Abschnitte
unten. Der Text enthält die Ausgabe jeder Prüfung, nach einer **Begehung** ihre Zeile (dort, „Im
PR“), das Ergebnis des Reviews und diese Abschnitte
mit genau diesen Überschriften; ein Abschnitt ohne Einträge enthält das Wort `keine` (die Abnahme
liest sie maschinell):

- `## Angenommen`: die Liste aus Spec, Ticket und unterwegs.
- `## Abweichungen`: wo der PR vom Ticket oder vom Einsatzauftrag abweicht.
- `## Zur Abnahme`: was der Trupp nach **Angenommen** (`gemeinsam.md`) selbst entschieden hat und
  Umfang oder Verhalten betrifft, dazu Nebenbefunde nach **Quellen** (`gemeinsam.md`).
- `## Nicht geprüft`: was weder lokal noch in der CI geprüft wurde.

Nach diesen vier Abschnitten folgen, je auf eigener Zeile und genau in dieser Form,
`Nur in der CI: <Prüfung>` für eine Prüfung, die nur die CI fuhr (etwa die volle Suite, **Prüfen**
in `gemeinsam.md`, oder ein Rerun, **Zwei Anläufe**), und `Externer Check rot: <Name> <Link>` für
einen roten externen Check, der nicht required ist (**CI grün** unten). Sie gehören nicht zu „Nicht
geprüft“; die Abnahme zählt nur diese beiden Formen nicht als Eintrag.

Ticket auf
`In Review`. Dann einmal `gh pr checks <n> --required`: Ein roter Check, der nur den PR-Text liest
(er läuft bei `edited` neu, etwa für einen Pflichtabschnitt der Vorlage), wird mit
`gh pr edit <n> --body-file <Datei>` behoben. Dann die CI am PR im selben Zug abwarten:
`gh pr checks <n> --watch` im Vordergrund mit dem größten Timeout, bei Ablauf erneut. Meldet er
direkt nach dem Push „no checks reported“: kurz warten, erneut. `mcp__ccd_pr__bind_pr` erkennt das
Repo aus einem Worktree nicht; nicht aufrufen.

**CI grün** heißt: jede Prüfung aus einem Actions-Workflow und jeder required Check grün (je
Prüfung der jüngste Lauf). Ein roter Check, der nicht aus einem Actions-Workflow kommt (externe App:
leeres `workflow` in `gh pr checks <n> --json name,workflow,bucket,link`) und nicht required ist
(fehlt in `gh pr checks <n> --required`), zählt nicht: Er kommt als Zeile `Externer Check rot:`
nach den vier Abschnitten.

Fertig, wenn die CI grün ist. Dann **Meldung** `FEUER AUS` mit PR-Link und drei Zeilen: was gebaut
wurde, Ergebnis der Prüfungen und des Reviews, Zahl der Einträge unter „Angenommen“. Senden nach
**Senden** (`gemeinsam.md`).

## Zwei Anläufe

Rote Prüfungen, Review-Befunde und rote CI behebt die Session selbst. Jede erneute Runde
Prüfen → Review nach einem Fehlschlag ist ein Anlauf. Nach dem zweiten erfolglosen Anlauf:
**Meldung** `MAYDAY`: zuerst, was vom Menschen gebraucht wird, darunter, was versucht wurde, und die
letzte Ausgabe. Der Branch bleibt gepusht, das Ticket auf `In Progress`.

Scheitert ein CI-Job, bevor er den Diff prüft (Runner, Netz, Start eines Servers), ist ein
`gh run rerun <id> --failed` kein Anlauf. Scheitert er erneut, zählt er als Anlauf. Jeden solchen
Rerun im PR als Zeile `Nur in der CI: Rerun <Lauf-ID>, <Fehlerzeile>` nennen (Schritt 6).

Kein Anlauf sind auch: eine Korrektur am PR-Text für einen Check, der nur den Text liest
(`gh pr edit <n> --body-file <Datei>`), und ein roter externer Check, der nicht required ist
(**CI grün** in Schritt 6).

## Begehung

Der Trupp geht vor dem Review in der laufenden App durch, was seine Änderung in der Oberfläche
zeigen soll, sieht das Ergebnis selbst an und legt je Kriterium ein Bild ans Ticket. Sie gilt, wenn
das Repo in `lokal.md`, Abschnitt **Umgebung**, in der Zeile „Begehung:“ steht und es mindestens
ein Kriterium der Begehung gibt; sonst entfällt sie ohne Eintrag.

**Kriterien der Begehung** sind die Abnahmekriterien des Tickets, die sich in der Oberfläche
zeigen, und die Kriterien „erst nach dem Deploy prüfbar“ aus Einsatzauftrag bzw. Spec, deren
Klickpfad die Änderung dieses Tickets berührt. Der Kommentar (Punkt 7) nummeriert sie in dieser
Folge; diese Nummern gelten auch im PR.

Gilt sie und fehlt das Werkzeug (`command -v playwright-cli`): im PR unter `## Nicht geprüft` die
Zeile „Begehung: `playwright-cli` fehlt“, weiter mit Schritt 5. Der Trupp installiert dafür nichts.

1. **Kopf:** Die Änderung committen (Betreff nach Repo-Regel): alles, was in den PR gehört.
   `git rev-parse HEAD` ist der Kopf dieser Begehung, überall mit allen 40 Zeichen. Die Ausgabe von `git status --porcelain`
   merken; Punkt 6 vergleicht damit.
2. **Server:** Läuft am Ticket eine Vorschau, sie zuerst beenden wie bei `vorschau aus` (unten),
   ohne dessen Meldung. Dann wie **Vorschau**
   Punkte 3 bis 5 (Port, Dev-Befehl, Beleg), ohne deren Kommentare und mit dem, was **Prüfen**
   (`gemeinsam.md`) für den Server einer Begehung sagt. Wartet der Befehl dort auf seinen Platz:
   mit dem Beleg warten, bis der Port lauscht oder die Hintergrundaufgabe endet, höchstens 20
   Minuten. Startet er nicht, auch nach dieser Frist: Jedes Kriterium ist „nicht begangen: App
   nicht startbar, <Grund>“, weiter mit Punkt 6.
3. **Daten:** Speichern über die Oberfläche (anlegen, ändern, löschen) und Anmelden gibt es nur
   mit **eigenen Daten:** Daten, die allein diesem Worktree gehören (ein Demo-Modus im Speicher,
   eine Datenbank oder Datei, die nur dieser Server nutzt) und die die Regeln des Repos für lokale
   Läufe nennen. Beleg vor dem ersten Speichern: der Schalter bzw. die Adresse der Datenquelle,
   mit der der Server aus Punkt 2 tatsächlich läuft, aus seiner Konfiguration oder Ausgabe;
   Geheimnisse dabei nie ausgeben. Angemeldet wird nur mit einem Testzugang aus Seed, Fixtures
   oder Beispiel-Konfiguration des Repos. Ohne diesen Beleg, auch bei einem lokalen Dienst, den
   mehrere Worktrees teilen, und bei einer geteilten oder produktiven Datenbank bzw. API: nur
   Kriterien, die sich ohne Speichern und ohne Anmelden zeigen; jedes andere ist „nicht begangen:
   <Grund>“. Nur dieses Speichern über die Oberfläche in eigene Daten nimmt die Begehung von
   Vorbehalt 3 aus (`gemeinsam.md`, **Vorbehalte des Menschen**); Migrationen, Seed- und
   Reset-Befehle, Datenbank-Push und Schreibzugriffe per MCP bleiben dort.
4. **Durchgehen:** mit `playwright-cli` (Befehle: `playwright-cli --help`), ohne Fenster, in einer
   frischen eigenen Sitzung (`-s=<Name>`, der Name aus der Ticket-Kennung, nur Buchstaben, Ziffern
   und Bindestrich), ohne vorhandene Browser oder Profile anzubinden. Ein Ordner aus `mktemp -d`
   nimmt alle Dateien auf: `PLAYWRIGHT_MCP_OUTPUT_DIR=<Ordner>` schon beim Öffnen (später gesetzt
   wirkt es nicht), jedes Bild mit vollem Pfad (`<Ordner>/k<Nummer>.png`); im Worktree entsteht
   nichts. Geöffnet wird mit `open --browser=chromium`: der Browser aus dem README, ein bloßes
   `open` verlangt ein installiertes Google Chrome. Der Browser öffnet nur
   `http://127.0.0.1:<Port>`. Je Kriterium den Weg gehen, den es meint, über die Bedienelemente,
   die ein Mensch nähme, und am Ergebnis ein Bild speichern. Startet der Browser nicht: Jedes
   Kriterium ist „nicht begangen: Browser startet nicht, <Fehlerzeile>“, ohne Install, weiter
   mit Punkt 6.
5. **Ansehen:** Jedes Bild öffnen und je Kriterium urteilen:
   - „im Bild“: Es zeigt, was das Kriterium verlangt.
   - Es zeigt das nicht, und der Grund ist die Umgebung (Server, Testdaten, Anmeldung): den Server
     neu starten bzw. die Sitzung neu öffnen und das Kriterium neu gehen, höchstens zwei
     Neustarts je Begehung; mehr richtet sie an der Umgebung nicht. Danach „nicht begangen: <Grund>“. Das ist kein
     Anlauf.
   - Sonst „nicht im Bild: <was fehlt>“.
6. **Aufräumen,** vor jeder Korrektur: die eigene Sitzung schließen (`-s=<Name> close`, nie alle
   Sitzungen), den Server beenden bzw. die wartende Hintergrundaufgabe stoppen, vom Server
   geänderte verfolgte Dateien zurücksetzen (`git restore <Datei>`), seit Punkt 1 neu entstandene
   unverfolgte löschen. Fertig, wenn die Prüfung aus
   **Vorschau** Punkt 3 den Port frei zeigt, `playwright-cli list` die Sitzung nicht mehr führt
   und `git status --porcelain` dasselbe zeigt wie in Punkt 1.
7. **Kommentar am Ticket:** „Begehung (<Zeitpunkt>): Kopf <sha>, <k> von <m> im Bild“, darunter
   „Daten: <eigene, mit Schalter bzw. Art der Datenquelle | nicht belegt, ohne Speichern und
   Anmelden>“, dann je Kriterium eine Zeile `<Nummer>. <Kriterium in einem Satz>: <im Bild | nicht im Bild: … |
   nicht begangen: …>` mit seinem Bild. Die Bilder gehen nur an den Tracker, nie ins Repo und nie
   an einen öffentlichen Ort:
   - Tracker über einen MCP: dessen Upload-Werkzeug.
   - GitHub Issues: `gh issue comment --attach`, nur wenn
     `gh repo view --json visibility --jq .visibility` nicht `PUBLIC` zeigt.
   - Nennen die Tracker-Angaben einen anderen Weg, gilt der.
   - Sonst (öffentliches Repo, lokaler Tracker, kein Upload): der Kommentar ohne Bilder, je Zeile
     mit „gesehen: <was das Bild zeigte>“, am Ende „Bilder nicht abgelegt: <Grund>“.

   Danach den Ordner löschen.

Ohne „nicht im Bild“: weiter mit Schritt 5. Sonst je „nicht im Bild“ einordnen:

- **Liegt am eigenen Diff:** ein Fehlschlag nach **Zwei Anläufe**. Mit `mattpocock-skills:tdd`
  zuerst ein Test, der den Fehler zeigt und rot ist, wo das Repo für die Stelle Tests kennt, dann
  die Korrektur an der App. Kriterium und Klickweg bleiben, wie sie sind, und kein bestehender
  Test wird dafür abgeschwächt. Danach `umsetzen` Schritt 4 von vorn.
- **Besteht auch ohne den eigenen Diff:** kein Anlauf. Die Zeile bleibt, und der Befund steht im
  PR unter „Zur Abnahme“ (Nebenbefund nach **Quellen**, `gemeinsam.md`). Weiter mit Schritt 5.
- **Zwei Lesarten des Kriteriums,** von denen das Bild nur eine erfüllt: Menschenfrage nach
  **Angenommen** (`gemeinsam.md`). Die Antwort ist dann das Kriterium: Erfüllt das Bild sie, ein
  neuer Kommentar in der Form aus Punkt 7, diese Zeile mit „im Bild“, und weiter mit Schritt 5; sonst wie „Liegt am eigenen Diff“.

Jeder Kommentar bleibt stehen, es gilt der jüngste. Jede erneute Runde von Schritt 4 (**Zwei
Anläufe**, **Nacharbeit vor dem Merge**) begeht neu; **Nachziehen** nicht, die Seiten von
Übergabe und Abnahme nennen den Kommentar dann „an älterem Kopf“.

**Im PR** (Schritt 6): bei den Ausgaben der Prüfungen, vor den vier Abschnitten, die Kopfzeile
des jüngsten Kommentars mit seinem Link; nach einer neuen Begehung wird sie nachgeführt
(`gh pr edit <n> --body-file <Datei>`). Sind Abnahmekriterien des Tickets „nicht begangen“: unter
`## Nicht geprüft` eine Zeile „Begehung: <j> Abnahmekriterien des Tickets nicht begangen
(<Nummern>), <Grund>“. Ein
Kriterium aus Einsatzauftrag bzw. Spec, das „nicht begangen“ ist, steht nur im Kommentar: Es kommt
ohnehin in die Abnahme.

## Nachziehen

Auslöser: die Leitstelle meldet, dass der Default-Branch sich bewegt hat und dieser PR damit
kollidiert oder dasselbe Paket berührt.

1. `git fetch`, dann den Default-Branch in den Feature-Branch mergen (kein Rebase, kein Force-Push).
2. Konflikte nach Absicht lösen: für jede Seite nachlesen, was ihr Commit bzw. Ticket wollte. Ist
   unklar, welche Absicht gilt: **Meldung** `SPRECHWUNSCH`.
3. Betroffene Prüfungen nach **Prüfen** wiederholen, pushen.
4. Gibt es schon einen PR: dort kommentieren „Nachgezogen <Zeitpunkt>“ mit einer
   Zusammenfassung, was sich am eigenen Diff geändert hat. Ohne PR entfällt der Kommentar.

Fertig, wenn der PR wieder grün ist. **Meldung** `FEUER AUS` mit dem Hinweis „nachgezogen“.

## Nacharbeit vor dem Merge

Auslöser: die Leitstelle schickt `nacharbeit <TICKET>`, nach einem Wort des Menschen vor dem Merge
oder einem Review mit Änderungswunsch am PR. Die Änderung landet im offenen PR des Tickets, es
entsteht kein neues Ticket.

1. Den jüngsten Kommentar „Nacharbeit vor dem Merge …“ am Ticket lesen. Nennt er ein Review: dessen
   Text und Zeilenkommentare lesen (`gh pr view <n> --json reviews`,
   `gh api repos/{owner}/{repo}/pulls/<n>/comments`).
2. Steht die Session nicht im Worktree des PRs (frisch gestartet): `git fetch origin <PR-Branch>`.
   Zeigt `git worktree list` den PR-Branch in einem anderen Worktree: `git switch -c
   <PR-Branch>-nacharbeit origin/<PR-Branch>`, in Schritt 4 `git push origin HEAD:<PR-Branch>`;
   sonst `git switch <PR-Branch>`. Dann Abhängigkeiten nach **Worktree** (`gemeinsam.md`) Schritt 2.
3. Schritte 3 bis 5 für die Änderung. Ändert sie Zielbild, Abnahmekriterien oder Nicht-Umfang:
   **Meldung** `SPRECHWUNSCH`.
4. Commit, Push, die vier Abschnitte des PR-Texts nachführen (`gh pr edit <n> --body-file <Datei>`),
   Kommentar am PR „Nacharbeit <Zeitpunkt>: <was sich geändert hat>“. Läuft eine Vorschau
   (**Vorschau**), sie beenden wie bei `vorschau aus`. CI abwarten wie in Schritt 6.

Fertig, wenn die CI grün ist. **Meldung** `FEUER AUS` mit dem Hinweis „Nacharbeit im PR“.

## Vorschau

Auslöser: die Leitstelle schickt `vorschau <TICKET>`, weil die Übergabe-Seite fällig ist und der PR
kein Preview-Deployment hat (`~/.claude/leitstelle/skills/leitstelle/abnahme.md`, **Übergabe**),
oder `vorschau aus <TICKET>`. Eine Vorschau **läuft**, solange am Ticket ein Kommentar „Vorschau
läuft …“ steht, nach dem kein „Vorschau beendet …“ kam, und auf ihrem Port ein Server lauscht
(Prüfung aus Schritt 3). Lauscht keiner, schreibt, wer das feststellt (Trupp oder Leitstelle):
„Vorschau beendet (<Zeitpunkt>): Port <Port>, kein Server“. Beide Aufträge sind wiederholbar. Der
Dev-Server ist kein schwerer Befehl (`gemeinsam.md`, **Prüfen**). Endet der Server von selbst
(Meldung der Hintergrundaufgabe): Kommentar „Vorschau beendet (<Zeitpunkt>): Port <Port>, Server
beendet“.

**`vorschau <TICKET>`:**

1. Läuft schon eine Vorschau am heutigen Kopf (`headRefOid`): weiter mit der Meldung unten. Läuft
   eine an einem anderen Kopf: erst `vorschau aus`.
2. Worktree auf den PR-Branch wie **Nacharbeit vor dem Merge** Schritt 2. Fertig, wenn `git
   rev-parse HEAD` den `headRefOid` des PRs zeigt.
3. Port: der erste freie ab 3010 aufwärts; frei ist er, wenn `ss -ltnH "sport = :<Port>"` nichts
   ausgibt (ohne `ss`, etwa auf macOS: `lsof -nP -iTCP:<Port> -sTCP:LISTEN`).
4. Den Dev-Befehl aus den Repo-Regeln bzw. `package.json` mit diesem Port starten, nur für die
   App im **Ausschnitt** des Tickets (etwa `pnpm --filter <App> dev -- --port <Port>`, `PORT=<Port>
   npm run dev`), als Bash-Aufruf mit `run_in_background: true`.
5. Belegen, dass der eigene Server lauscht: Der Prozess auf dem Port (`ss -ltnpH "sport = :<Port>"`,
   auf macOS `lsof -nP -iTCP:<Port> -sTCP:LISTEN`) arbeitet im eigenen Worktree (`readlink
   /proc/<pid>/cwd`, auf macOS `lsof -a -p <pid> -d cwd -Fn`, liegt unter `git rev-parse
   --show-toplevel`), und `curl -s -o /dev/null -w '%{http_code}' --max-time 10
   http://127.0.0.1:<Port>/` endet mit Exit 0 und gibt einen Code ungleich `000`. Lauscht der Server
   nur auf IPv6 (`::1`), ihn mit Host 127.0.0.1 neu starten (etwa `--host 127.0.0.1`). Weicht der
   Server auf einen anderen Port aus (seine Ausgabe), gilt dieser. Gehört der Port einem fremden
   Prozess oder scheitert der Start an einem belegten Port: eigenen Server beenden, weiter mit dem
   nächsten freien Port ab Schritt 3. Startet er aus anderem Grund nicht (etwa fehlende Geheimnisse
   oder Migration): Kommentar am Ticket „Vorschau nicht startbar (<Zeitpunkt>): Kopf <sha>, <Grund>“,
   **Meldung** `FEUER AUS` „Vorschau nicht startbar“ mit der Ausgabe, Ende.
6. Kommentar am Ticket: „Vorschau läuft (<Zeitpunkt>): Port <Port>, Kopf <sha>“.

Fertig, wenn der Kommentar steht. **Meldung** `FEUER AUS` „Vorschau läuft auf Port <Port>“.

**`vorschau aus <TICKET>`:** Läuft keine Vorschau: nur die Meldung unten. Sonst die
Hintergrundaufgabe des Servers beenden (`TaskStop`, sonst den Prozess aus Schritt 5), dann Kommentar
am Ticket „Vorschau beendet (<Zeitpunkt>): Port <Port>“. Fertig, wenn die Prüfung aus Schritt 3 den
Port wieder frei zeigt. **Meldung** `FEUER AUS` „Vorschau beendet“.

## Nachweis

Auslöser: die Leitstelle schickt nach dem Merge `nachweis <TICKET>`, weil für den PR Nachweis gilt
(`leitstelle`, Schritt 2); ohne Leitstelle nach „gemergt“, wenn `arbeitsweise.md` (**Merge und
Abschluss**) ihn verlangt. Der Nachweis liest nur.

1. Merge-Commit und Zeit: `gh pr view <n> --json mergeCommit,mergedAt`; dazu `<owner/repo>` aus
   `gh repo view --json nameWithOwner`.
2. Den Deploy-Stand belegen und abwarten nach `gemeinsam.md`, **Deploy-Stand** (Skript und Endpunkt,
   „Wer wartet“: Nachweis). Rot: weiter mit 4 als „gescheitert“, mit Link und Fehlerzeile.
3. Nur wenn die Abschluss-Regeln des Repos eine Live-Prüfung verlangen (sonst genügt der Beleg aus
   2, und die Kriterien „erst nach dem Deploy prüfbar“ sieht die Abnahme an; fehlt der Beleg nach
   dem Warten, weiter mit 4 als „offen: Deploy-Stand nicht prüfbar“, ohne Sichtprüfung): so prüfen, wie sie es
   verlangen, nur lesend: API-GETs, Logs, lesende MCP-Abfragen, der Browser nach **Umgebung und
   Jev** (`gemeinsam.md`). Kann der Trupp einen Schritt nicht selbst prüfen (im Browser fehlt die
   Anmeldung, kein Browser verbunden, eine Schreibaktion wäre nötig): nicht warten und nicht
   fragen, weiter mit 4 als „offen“. Der Dev-Deploy reicht, außer die Repo-Regeln verlangen
   ausdrücklich Produktion.
4. Ergebnis als Kommentar am Ticket, mit der tatsächlichen Ausgabe: „Nachweis erbracht
   (<Zeitpunkt>): Deploy <Beleg>“, mit Live-Prüfung dahinter „; <Prüfung>: <Ausgabe>“, „Nachweis
   gescheitert (<Zeitpunkt>): …“ oder, bei unbekanntem Deploy-Stand, „Nachweis offen (<Zeitpunkt>):
   Deploy-Stand nicht prüfbar“, nach einer Live-Prüfung, die die Änderung nicht zeigte, mit
   „, Änderung nicht gesehen; <Ausgabe>“ dahinter, bzw., wenn der Deploy nach dem Warten noch
   läuft, „Nachweis offen (<Zeitpunkt>): Deploy läuft seit <mergedAt>“ bzw.
   „Nachweis offen (<Zeitpunkt>): nicht selbst prüfbar, <braucht Anmeldung in <Adresse> | kein
   Browser verbunden | braucht Schreibaktion>; offen: <Schritt>“.

Fertig, wenn der Kommentar steht. Dann **Meldung** `FEUER AUS` „Nachweis erbracht“ (gescheitert:
`MAYDAY`; offen: `FEUER AUS` „Nachweis offen“). `Done` setzt die Leitstelle. Ohne Leitstelle setzt
der Trupp es nach „erbracht“ selbst, mit Abschluss-Kommentar und PR-Link; nach „offen“ oder
„gescheitert“ bleibt das Ticket offen, und ➡️ **Nächster Schritt:** nennt, was zu beheben ist, dann
`umsetzen nachweis <TICKET>`. Sagt der Mensch stattdessen, er habe es live gesehen: Kommentar
„Nachweis erbracht (<Zeitpunkt>): vom Menschen live gesehen (<Wortlaut>)“, dann `Done`.
