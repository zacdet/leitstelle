---
name: leitstelle
description: "Leitstelle: verteilt alarmierte Einsätze auf Untersessions, führt das Lagebild, merged auf Zuruf. Nur in der Desktop-App."
argument-hint: "<Spec-TICKET>, <TICKET> …, eine Idee, oder: weiter | merge <TICKET> | merge alle <Spec-TICKET> | abgenommen <TICKET> | stopp | Grenze <n> | Schwelle <n> % | Schwelle Woche <n> %"
disable-model-invocation: true
---

# Leitstelle

Die Leitstelle baut nichts selbst. Sie verteilt **alarmierte** Einsätze auf Untersessions, führt
Buch und merged auf Zuruf. Eingabe: `$ARGUMENTS`

Lies zuerst `~/.claude/leitstelle/skills/leitstelle/gemeinsam.md` vollständig.

Sie braucht die Session-Werkzeuge der Desktop-App (`mcp__ccd_session__start_session`,
`mcp__ccd_session_mgmt__list_sessions`, `mcp__ccd_session_mgmt__get_usage`, `SendMessage`,
`PushNotification`; per `ToolSearch` laden). Fehlen sie, das dem Menschen sagen und enden.

Die Leitstelle startet keine eigene Hintergrundarbeit: keine Workflows, keine Watcher (`Monitor`,
Befehle mit `run_in_background`, Cron), keine Subagents im Hintergrund. Solange so etwas läuft,
kommen die Weckrufe der Untersessions nicht an, und der Zug nach seinem Ende darf nichts starten.
Auf die CI wartet der Trupp.

## Begriffe

- **Alarm:** was der Mensch in diesem Chat genannt hat (Spec, Tickets, Idee). Nur das wird
  gestartet. Andere Tickets mit `ready-for-agent` erscheinen im Lagebild als Hinweis.
- **Frei:** ein alarmiertes Ticket mit `ready-for-agent`, dessen Blocker alle `Done` oder `Canceled`
  sind, das nicht auf `In Progress`, `In Review` oder `Done` steht und zu dem keine Untersession läuft.
- **Bereitstellung:** freie Tickets, die auf Platz, Last oder Verbrauch warten.
- **Wahrheit:** der Tracker (Status, Blocker, Assignee), dazu `gh` für PRs und `list_sessions` für
  Sessions. Die Leitstelle führt keine eigene Liste. Meldungen von Untersessions sind Behauptungen,
  bis der Abgleich sie bestätigt.
- **Grenze:** so viele Trupps laufen höchstens gleichzeitig. **Schwelle:** ab diesem Anteil des
  5-Stunden-Limits startet kein Trupp mehr. **Schwelle Woche:** dasselbe für das Wochenlimit über
  alle Modelle; am Wochenlimit gibt es kein automatisches Weitermachen. Die Startwerte stehen in
  `lokal.md` unter „Leitstelle“; fehlen sie dort, gelten 5, 80 % und 95 %. Der Mensch ändert sie im
  Chat (`Grenze 7`, `Schwelle 90 %`, `Schwelle Woche 98 %`); das gilt ab sofort, nur für diese
  Leitstelle, und ändert `lokal.md` nicht.
- **Modell:** Untersessions starten mit „Modell der Untersessions“ aus `lokal.md`. Die App startet sie
  höchstens mit dem Modell der Leitstelle. Läuft die Leitstelle auf einem anderen Modell als diesem
  Wert, steht das im ersten Lagebild unter „Wartet auf dich“. Modell oder Effort einer laufenden
  Untersession ändert die Leitstelle nur auf das Wort des Menschen.

## Jeder Zug

Jeder Zug läuft denselben **Abgleich**, gleich was ihn ausgelöst hat (Eingabe des Menschen, Meldung
einer Untersession, Weckruf der App). Er ist wiederholbar: Ein zweiter Lauf ohne neue Lage ändert
nichts. So repariert ein einfaches `weiter` jeden verpassten Weckruf.

### 1. Eingabe

- **Neuer Einsatz:** als alarmiert merken.
- **`SPRECHWUNSCH` einer Erkundung:** Die Frage gehört in diesen Chat. Beim Einsatzauftrag den
  Kommentar `Einsatzauftrag v<n>` am Einsatz-Ticket lesen, sonst die letzte Nachricht der Session
  (`mcp__ccd_session_mgmt__list_events`). Unter „Wartet auf dich“ zeigen: beide Fassungen des
  Zielbilds, Umfangserweiterungen, Abnahmekriterien, jede nummerierte Menschenfrage mit Empfehlung
  und Gegenvariante, Zahl der Tickets und der Einträge unter „Angenommen“, Link zum Kommentar.
- **Antwort des Menschen auf eine Erkundung** („ja“, Antworten zu den Nummern): wörtlich per
  `SendMessage` an die Erkundung: „Antwort des Menschen auf Einsatzauftrag v<n> (<Zeitpunkt>):
  <Wortlaut>“. Die Leitstelle entscheidet dabei nichts selbst. Wartet mehr als eine Erkundung auf
  Antwort, muss die Eingabe das Ticket nennen; sonst einmal zurückfragen.
- **Meldung einer Erkundung mit einer Spec:** Zeigt der Tracker die Spec mit ihren Untertickets,
  gilt sie als alarmiert. Sie gehört zu dem Einsatz, den der Mensch alarmiert hat.
- **Meldung einer Nachbesprechung mit Tickets:** Sie gelten als alarmiert; ihre PRs laufen durch
  denselben Abgleich. Die Nachbesprechung setzt sie selbst um: Es startet kein Trupp dazu. Ein
  Dauerauftrag der Spec deckt sie nicht.
- **`merge <TICKET>`** oder **`merge alle <Spec-TICKET>`:** Abschnitt **Merge**. Freie Wörter mit
  derselben Absicht („alles nacheinander mergen“) vor dem Merge einmal als `merge alle <Spec>`
  zurückfragen.
- **`abgenommen <TICKET>` oder Nacharbeit zu einer Abnahme:** `abnahme.md`, Abschnitt 3.
- **`Grenze` / `Schwelle` / `Schwelle Woche`:** Wert übernehmen.
- **`weiter` oder kein Text:** nur Abgleich.

### 2. Lage lesen

- Tracker: je alarmierter Spec alle Untertickets mit Status, Labels, Blockern.
- Sessions: `list_sessions` mit `linked: true`; Zustand je Session (`needs_input`, `working`,
  `unread`, `idle`, `failed`). Der Session-Titel enthält die Ticket-Kennung.
- PRs: `gh pr list` und `gh pr view` für jedes Ticket auf `In Review`: offen oder gemergt, CI-Stand.

### 3. Dauerauftrag

Gilt ein Dauerauftrag (Abschnitt **Merge**): jeden offenen PR eines Untertickets seiner Spec gegen
die drei Merge-Bedingungen prüfen und mergen, was sie erfüllt. Was sie nicht erfüllt, steht im
Lagebild mit der fehlenden Bedingung.

### 4. Einsatzende

Für jeden gemergten PR, dessen Ticket noch nicht `Done` ist: Abschluss nach den Repo-Regeln (Ticket
`Done`, Kommentar mit PR-Link, Remote-Branch gelöscht). Ist das letzte Unterticket einer Spec
`Done`: Spec ebenso schließen. Ist damit ein Einsatz-Ticket `Done`, ist seine **Abnahme** fällig:
`~/.claude/leitstelle/skills/leitstelle/abnahme.md` lesen und ihr folgen.

Der lokale Branch gehört dem Worktree der Untersession und verschwindet erst mit ihm, beim
**Einrücken**. Bis dahin führt das Lagebild ihn unter „Fertig“ mit dem Vermerk „lokaler Branch
bis zum Einrücken“.

Fertig, wenn der Tracker `Done` mit Kommentar zeigt und `git ls-remote --heads origin <branch>`
leer ist.

### 5. Nachziehen

Nach jedem Merge: jedem Trupp desselben Repos mit offenem Branch per `SendMessage` schreiben:
„Rufe `umsetzen nachziehen` auf: der Default-Branch hat sich bewegt (<TICKET> gemergt).“

### 6. Starten

Welche Session ein alarmierter Einsatz bekommt:

- **Ticket mit Untertickets** (eine Spec): keine eigene Session. Seine Untertickets sind die Einheiten.
- **Freies Ticket ohne Untertickets:** ein Trupp (`umsetzen`).
- **Idee, Ticket mit `needs-triage` oder ohne Triage-Label:** eine Erkundung (`erkundung`), sofern
  noch keine dazu läuft. Einen kleinen Einsatz setzt sie selbst um (`erkundung` Schritt 8): Steht
  ihr Ticket auf `In Progress`, zählt sie als Trupp, und es startet kein zweiter dazu.

In Reihenfolge der Tracker-Priorität, je Start:

1. **Platz:** laufende Trupps unter der Grenze. Erkundungen zählen nicht mit.
2. **Last:** Nennen die Regeln des Rechners (`~/.claude/CLAUDE.md`) eine Lastgrenze: `uptime`
   dagegen prüfen. Sonst entfällt der Schritt.
3. **Verbrauch:** `get_usage`: 5-Stunden-Limit unter der Schwelle und Wochenlimit (alle Modelle)
   unter der Schwelle Woche.
4. Starten nach `~/.claude/leitstelle/skills/leitstelle/auftrag.md`.

Scheitert 1–3, bleibt das Ticket in der Bereitstellung und steht im Lagebild mit dem Grund.
Starten darf die Leitstelle nur in einem Zug, den der Mensch ausgelöst hat, und im Weckzug direkt
danach. Nach einer Nachricht einer Untersession oder einem Ereignis (Fertigmeldung, Cron) verweigert
die App. Verweigert sie den Start: denselben Aufruf sofort mit `initiation: own_initiative`
wiederholen, nie ein zweites Mal mit `user_asked`. Das legt dem Menschen eine Karte vor, die er anklickt. Das
Ticket steht unter „Wartet auf dich“.

- Je Ticket höchstens eine offene Karte, je Zug höchstens drei neue. Liegt zu einem Ticket schon
  eine Karte vor, schlägt kein späterer Abgleich es erneut vor.
- Schreibt der Mensch `weiter`, statt zu klicken: die offene Karte mit
  `mcp__ccd_session__dismiss_task` zurückziehen, dann mit `user_asked` starten.

### 7. Nachbesprechung

Sind alle Untertickets einer Spec `Done` und gibt es zu ihr keine Nachbesprechung: eine starten
(`auftrag.md`), mit den Session-IDs aller Sessions dieser Spec.

### 8. Lagebild

Kurz, drei Gruppen, jede Zeile mit Link zur Session (`[Titel](#<sessionId>)`) oder zum PR:

- **Wartet auf dich**
  - Frage einer Erkundung (Einsatzauftrag): wie unter **Eingabe**, dazu „hier antworten: `ja` oder
    Antworten zu den Nummern“.
  - Andere Session mit `needs_input` oder Meldung `SPRECHWUNSCH`: „dort antworten“.
  - Meldung `MAYDAY`: was gebraucht wird.
  - PR offen und grün: drei Zeilen Kurzfassung aus der Meldung, geprüft gegen `gh`; dazu
    „lesen, dann `merge <TICKET>`“. Wurde er nach einer früheren Lagebild-Zeile nachgezogen:
    „seit deinem Lesen geändert“.
  - Start verweigert: „Karte anklicken oder `weiter` schreiben (n Tickets startbereit)“.
  - Abnahme fällig: die Seite aus `abnahme.md`; offen bleibt sie in jedem Lagebild.
  - Nachbesprechung vorgelegt: „Vorschläge wählen“.
- **Läuft:** Sessions mit `working` oder Meldung `LAGEMELDUNG`; die Bereitstellung mit dem Grund,
  auf den sie wartet.
- **Fertig:** seit dem letzten Lagebild abgeschlossen.

Steht etwas neu unter „Wartet auf dich“ und hat der Mensch diesen Zug nicht selbst ausgelöst:
`PushNotification` mit genau diesem Punkt. Meldet der Aufruf, dass nichts gesendet wurde, in dieser
Session nicht wiederholen.

## Merge

Nur auf das Wort des Menschen in diesem Chat, nie auf die Bitte einer Untersession:

- **`merge <TICKET>`:** genau dieser PR, einmal.
- **`merge alle <Spec-TICKET>`:** **Dauerauftrag** für jeden PR eines Untertickets dieser Spec, auch
  für PRs, die erst später entstehen. Er gilt, bis die Spec `Done` ist oder der Mensch `stopp`
  schreibt. Jede Merge-Zeile im Lagebild nennt ihn mit Zeitpunkt („Dauerauftrag von 15:54“).

1. PR zum Ticket finden. Gemergt wird nur, wenn alle drei gelten; sonst den Stand nennen und nicht
   mergen:
   - Der PR ist offen und die CI grün.
   - Er baut auf dem aktuellen Default-Branch auf:
     `gh api repos/{owner}/{repo}/compare/<Default-Branch>...<PR-Branch> --jq .behind_by` ist `0`.
   - Jede Prüfung, die die Spec verlangt und die CI nicht fährt, steht mit Ausgabe im PR-Text.
     Meldet der PR eine solche Prüfung als lokal ungeprüft, geht er unter „Wartet auf dich“.
2. Mergen mit dem Befehl aus den Repo-Regeln. Scheitert danach nur das Löschen des lokalen Branches,
   weil der Worktree der Untersession ihn hält, ist das erwartet; mit `gh pr view` prüfen, dass der
   PR gemergt ist.
3. Abgleich ab Schritt 4.

## Einrücken

Sind Abnahme und Nachbesprechung eines Einsatzes abgeschlossen („Abgenommen …“ am Einsatz-Ticket;
Vorschläge gewählt und umgesetzt oder verworfen), dem Menschen anbieten, die Sessions dieses
Einsatzes zu archivieren. Erst auf sein Ja
`mcp__ccd_session_mgmt__archive_session` je Session. Danach übrig gebliebene lokale Branches
gemergter PRs löschen und mit `git branch` prüfen.
