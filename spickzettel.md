# Spickzettel: Arbeiten mit der Leitstelle

Für dich. Was du wann tippst. Die Regeln für den Agenten stehen in `arbeitsweise.md`.

## Session starten

- Immer an der **Repo-Wurzel** starten, nie im Ordner darüber.
- Kurz prüfen: `/superpowers` tippen, es darf nichts kommen.

## Mit Leitstelle (Desktop-App)

Eine Session je Repo ist die Leitstelle. Sie startet alle anderen Sessions selbst.

| # | Du tippst | Wo | Was passiert |
| --- | --- | --- | --- |
| 1 | `/leitstelle <Spec-TICKET, Tickets oder Idee>` | Leitstelle | Sie startet eine Erkundung oder je freiem Ticket einen Trupp. |
| 2 | Grill-Fragen beantworten. „Empfehlung ok“ reicht. | Erkundung | Nur Fragen zu Umfang, Kunde, Daten, Kosten kommen bei dir an. |
| 3 | Den Entschluss bestätigen („ok“) | Erkundung | Spec und Tickets entstehen im Tracker. Kleine Einsätze brauchen kein OK. |
| 4 | PR lesen, dann `merge <TICKET>` | Leitstelle | Oder einmal `merge alle <Spec-TICKET>` für alle PRs der Spec. `stopp` beendet das. |
| 5 | Vorschläge wählen („1–3 umsetzen“) | Nachbesprechung | Sie startet von selbst, wenn die Spec fertig ist. |
| 6 | „Ja“ zum Einrücken | Leitstelle | Sessions werden archiviert, Branches gelöscht. |

Das **Lagebild** der Leitstelle sagt dir, wo du gebraucht wirst: „Wartet auf dich“, „Läuft“, „Fertig“.

- `weiter`: Abgleich wiederholen, wenn etwas hängen geblieben scheint.
- Zeigt die Leitstelle eine Karte für einen Start: anklicken. Die App lässt Starts nur auf dein Wort zu.
- `Grenze 7`, `Schwelle 90 %`: mehr oder weniger Trupps gleichzeitig, früher oder später aufhören.

### Meldungen der Sessions

| Meldung | Bedeutet |
| --- | --- |
| `LAGEMELDUNG` | Zwischenstand. Die Session arbeitet weiter. |
| `SPRECHWUNSCH` | Du musst dort antworten. |
| `MAYDAY` | Die Session hängt und sagt, was sie braucht. |
| `FEUER AUS` | Ergebnis steht: Tickets, PR oder Vorschläge. |

## Ohne Leitstelle (Terminal oder einzelne Session)

| # | Du tippst | Was du dabei tust |
| --- | --- | --- |
| 1 | `erkundung <TICKET oder Idee in 1–2 Sätzen>` | Fragen beantworten, den Entschluss bestätigen. |
| 2 | `/clear`, dann `umsetzen <TICKET>` | Nichts, bis der PR da ist. |
| 3 | PR lesen und mergen | Dann in Claude: „gemergt“. Claude räumt auf. |
| 4 | Schritt 2–3 je Ticket | Bis alle Tickets durch sind. |
| 5 | `nachbesprechung <Spec-TICKET>` | Sagen, welche Vorschläge umgesetzt werden. |

Claude nennt nach jedem Schritt den nächsten Befehl. Ein kleiner Einsatz ist nach Schritt 1 schon beim PR.

## Wenn etwas hakt

- Claude hat etwas falsch verstanden: `/wait-what`.
- Etwas ist kaputt, Ursache unklar: `/diagnosing-bugs`.
- Unklar, welcher Befehl passt: `/ask-matt <Situation>`.
- Session sehr lang: an einer Schrittgrenze `/compact`.

## Neues Repo

`/leitstelle-einrichten` tippen, oder in `lokal.md` eine Zeile in die Tabelle „Projekt je Repo“
eintragen. Sonst nichts.
