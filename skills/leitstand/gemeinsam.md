# Gemeinsame Regeln für `leitstand`, `planen`, `umsetzen`, `rueckblick`

## Quellen

Tracker, Ticket-Kennung, Branch-Regel, Prüfbefehle, Review und Abschluss stehen in den Regeln des
Repos (`CLAUDE.md`, `docs/agents/`) und in `~/.claude/matt/arbeitsweise.md` mit `~/.claude/matt/lokal.md`.
Sie gelten unverändert. Diese Skills ersetzen dort genau eines: wer den nächsten Schritt startet.
Wo jene Regeln eine Zeile „Nächster Schritt:“ mit einem Befehl für den Menschen verlangen, tritt die
**Meldung** (unten) an ihre Stelle.

## Angenommen

Jede Entscheidung ist entweder eine **Menschenfrage** oder **umkehrbar-technisch**.

- **Menschenfrage:** Umfang und Produktverhalten; Kundenzusagen und Lastenheft; Schema und Daten;
  Kosten; alles, was ein späterer PR nicht ohne Folgen zurückdrehen kann. Sie geht an den Menschen,
  mit Empfehlung, so formuliert, dass „ja“ die Empfehlung annimmt.
- **Umkehrbar-technisch:** alles andere. Die Empfehlung gilt als angenommen und kommt als eine Zeile
  (Entscheidung, Grund) in die Liste **Angenommen**.
- Im Zweifel ist es eine Menschenfrage.

Das geht der Regel des Skills `grilling` vor, nach der jede Entscheidung an den Menschen geht.
Fakten (Code, Tracker, Lastenheft, Glossar, ADRs) klärt immer ein Subagent, nie der Mensch.

Die Liste wandert mit: Vorlage → Abschnitt „Angenommen“ in Spec bzw. Ticket → PR-Text.

## Meldung

Die letzte Nachricht jedes Zuges beginnt mit einer Kurzfassung in höchstens 400 Zeichen, weil der
Leitstand nur diesen Anfang sieht. Erste Zeile, auf Deutsch:

`<STATUS> <TICKET>: <ein Satz>`

- `LÄUFT`: Der Zug endet, während eigene Hintergrundarbeit noch läuft (Subagents, etwa die
  Review-Agenten; CI). Sagen, worauf gewartet wird. Diese Meldung geht nie per `send_message` an den
  Leitstand; die Arbeit geht im nächsten Zug von selbst weiter.
- `FERTIG`: Ergebnis steht (Tickets veröffentlicht, PR offen und grün, Rückblick vorgelegt). Link dazu.
- `WARTET`: Der Mensch muss hier antworten. Sagen, worauf.
- `HÄNGT`: Zwei Anläufe verbraucht oder eine Grenze erreicht. Was versucht wurde, was gebraucht wird.

Die App weckt den Leitstand nur nach dem ersten Zug einer Session und nach einem Zug, den eine
Nachricht des Leitstands ausgelöst hat. In jedem anderen Zug (Antwort des Menschen, das OK,
beendete Hintergrundarbeit) die Kurzfassung mit `FERTIG`, `WARTET` oder `HÄNGT` zusätzlich an ihn
senden:
`mcp__ccd_session_mgmt__send_message` mit `session_id: "parent"` (vorher per `ToolSearch` laden).

Ohne Leitstand (von Hand gestartet, Terminal): die Meldung an den Menschen richten und mit
**Nächster Schritt:** samt genauem Aufruf enden, z. B. `umsetzen <TICKET>` je freiem Ticket.

## Grenzen

Eine Untersession endet beim offenen PR. Mergen tut nur der Leitstand, und nur auf das ausdrückliche
Wort des Menschen in dessen Chat. Schritte, die die Repo-Regeln an ein OK des Menschen binden
(Datenbank-Push, Deploy, schreibende MCP-Aufrufe), bleiben beim Menschen; die Meldung nennt sie.
Status fremder Tickets bleibt unberührt.

## Worktree

Eine Untersession startet in einem frischen Worktree ohne installierte Abhängigkeiten, auf einem
App-Branch, der vom Default-Branch abweichen kann. Vor dem ersten Befehl, der Abhängigkeiten braucht:

1. `git fetch`, dann `git merge --ff-only origin/<Default-Branch>`; das bringt den sauberen Worktree
   auf den aktuellen Stand (der Auto-Modus sperrt `git reset --hard`).
2. `schwer npm ci` (bzw. der Install-Befehl des Repos).

## Prüfen

Jeder schwere Befehl (Typecheck, Tests, Lint, Build, Install) läuft über `schwer`, mit großzügigem
Timeout, und nur für den eigenen **Ausschnitt**: betroffenes Paket, betroffene Dateien, betroffene
Testdateien. Wie der Ausschnitt im Repo geprüft wird (Lint je Datei, Type-check je Paket, e2e je
Spec), steht in den Prüfbefehlen des Repos. Das geht jeder Anweisung „volle Suite am Ende“ und jedem
Ticket-Kriterium „repo-weit“ vor; repo-weit prüft die CI am PR. Der PR-Text nennt, was lokal
ungeprüft blieb. Einzelheiten: `~/.claude/CLAUDE.md`.
