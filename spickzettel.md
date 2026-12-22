# Spickzettel: Arbeiten mit der Leitstelle

Für dich. Was du wann tippst. Die Regeln für den Agenten stehen in `arbeitsweise.md`.

## Session starten

- Immer an der **Repo-Wurzel** starten, nie im Ordner darüber.
- Kurz prüfen: `/superpowers` tippen, es darf nichts kommen.

## Mit Leitstelle (Desktop-App)

Eine Session je Repo ist die Leitstelle. Sie startet alle anderen Sessions selbst. Vor dem Alarm im
Picker prüfen: das Modell aus `lokal.md` (z. B. Opus 5.5), Effort high.

| # | Du tippst | Wo | Was passiert |
| --- | --- | --- | --- |
| 1 | `/leitstelle <Spec-TICKET, Tickets oder Idee>` | Leitstelle | Sie startet eine Erkundung oder je freiem Ticket einen Trupp. Mit einem Thema davor (`/leitstelle Zahlenformat einheitlich: ABC-1, ABC-2`) werden rohe Tickets ein Einsatz mit einem Einsatzauftrag und einer Abnahme. |
| 2 | Den Einsatzauftrag beantworten: `ja <TICKET>` oder `<TICKET>:` mit Antworten zu den Nummern (`ABC-69: 1 ja, 2 b` nimmt bei Frage 1 die Empfehlung und wählt bei Frage 2 die Option b; a ist immer die Empfehlung, `2 a+b` verbindet Optionen, die als kombinierbar gekennzeichnet sind; Nummern, die du nicht nennst, bleiben offen und kommen noch einmal) | Leitstelle | Zielbild, Abnahmekriterien und deine Fragen auf einer Seite. Die Leitstelle gibt die Antwort an die Erkundung; Spec und Tickets entstehen. Kleine Einsätze ohne offene Frage laufen ohne Halt, außer nach einer Einzelfrage: dann einmal `ja <TICKET>`. |
| 3 | Übergabe: Seite lesen, ausprobieren, dann `übergeben <TICKET>` oder `nacharbeit <TICKET>: <Text>` | Leitstelle | Nur in Repos mit Übergabe (Zeile in `lokal.md`, oder ein Merge deines Kontos scheiterte dort an den Rechten). In Repos ohne Push-Rechte startet die Leitstelle nichts. Kommt, sobald jedes Ticket des Einsatzes einen grünen PR hat. Ausprobieren im Preview-Deployment des PRs, sonst in der Vorschau, die der Trupp auf eigenem Port startet; läuft Claude per SSH, steht der fertige `ssh -N -L …`-Befehl auf der Seite. Die Leitstelle schreibt den geprüften Kopf an PRs und Tickets. Ändert sich ein PR danach, ist die Übergabe veraltet und kommt kurz wieder, nur mit dem Neuen. |
| 4 | PR lesen, dann `merge <TICKET>` | Leitstelle | Oder einmal `merge alle <Spec-TICKET>` für alle PRs der Spec. `stopp` beendet das. Freie Worte wie „alles mergen“ mergen nichts; die Leitstelle fragt mit `merge alle <Spec>` bzw. `merge <TICKET>` zurück. Vor dem Merge geht `nacharbeit <TICKET>: <Text>` an den Trupp, in denselben PR. Spielt der Merge eines PRs Datenbank-Änderungen ein, sagt das die Merge-Zeile, und er braucht immer `merge <TICKET>`. Enthält er eine Migration, die du nach dem Merge anwendest, fragt die Leitstelle beides zusammen: `merge <TICKET> mit migration` merged und wendet sie nach der Repo-Doku an; nach `merge <TICKET>` bleibt sie offen, bis du sie selbst anwendest und `migration <TICKET> angewandt` tippst. Der Nachweis wartet so lange. Mit Übergabe merged die Leitstelle erst nach `übergeben`, sonst nur auf `merge <TICKET> ohne Übergabe`; darf dein Konto nicht mergen, merged sie nie („merged durch andere“); nach deren Merge oder einem Review tippst du `weiter`. Steht in `lokal.md` „Merge mit Jev“ für das Repo, merged die Leitstelle kleine PRs ohne Signale selbst, wenn Jev zustimmt; `stopp` setzt das aus, `Jev weiter` schaltet es wieder an. |
| 5 | Abnahme: `abgenommen <TICKET>`, `abgenommen <TICKET>, offen: <Punkte>` oder Nacharbeit nennen | Leitstelle | Kommt, wenn der Einsatz fertig ist: höchstens fünf Ausnahmen und wie du es ausprobierst. Nach einer Übergabe nur, was sich seither geändert hat oder erst nach dem Deploy prüfbar ist; ist das nichts, trägt die Leitstelle die Abnahme selbst ein. Du antwortest im Chat der Leitstelle; Linear nur zum Nachlesen. Offene Punkte landen im Sammel-Ticket, Nacharbeit wird ein neues Ticket. Danach (bei einer Spec nach der Nachbesprechung) archiviert die Leitstelle die Sessions des Einsatzes von selbst. |
| 6 | Vorschläge wählen: `ja` für die empfohlenen oder „1–3 umsetzen“ | Nachbesprechung | Sie startet von selbst, wenn die Spec fertig ist. In der Leitstelle mit Ticket: `ja <Spec-TICKET>` oder `<Spec-TICKET>: 1–3 umsetzen`. |

Das **Lagebild** der Leitstelle sagt dir, wo du gebraucht wirst: 👉 **Wartet auf dich** oben, je
Punkt ❓ und darunter ➡️, was du tippst, mit Ticket (`ja <TICKET>` nimmt die Empfehlung an); am Ende
🔄 **Läuft** und ✅ **Fertig**. Dieselbe Form haben alle Nachrichten an dich; Nummern tragen nur Fragen,
die du über ihre Nummer beantwortest (Einsatzauftrag, Nachbesprechung).

- Grundsatzfragen kommen als Einzelfrage, allein und vor dem Einsatzauftrag, höchstens zwei je Einsatz: Fragen,
  deren Antwort den Umfang ändert oder an denen andere Fragen hängen. Du antwortest mit
  `ja <TICKET>` oder `<TICKET>: b`. Mit `einzeln <TICKET>` kommt jede Frage dieses Einsatzes
  einzeln, auch die eines Einsatzauftrags, der schon vorliegt. `reden <TICKET>` öffnet die
  Erkundung neben der Leitstelle: Dort besprichst du die Frage, bevor du wählst. Entschieden ist
  erst, wenn du ausdrücklich wählst, dort oder in der Leitstelle; nach einer Wahl dort in der
  Leitstelle `weiter` schreiben.
- Knöpfe (Desktop-App): Unter jedem Zug der Leitstelle stehen bis zu zwei Knöpfe mit genau dem
  Wort, das du sonst tippst; ein Klick gilt wie getippt, auch `merge`. `Fragen <TICKET>` zeigt die
  Fragen eines Einsatzauftrags oder eine Einzelfrage als Karten zum Anklicken. Die Antworten gehen erst weiter, wenn jede
  Nummer eine hat; sonst ergänzt du die vorbereitete Zeile `<TICKET>: …`. Ohne App tippst du
  dieselben Wörter.
- Überschneidet sich ein Einsatz mit einem offenen („Berührt:“ im Ticket), nennt die Leitstelle die
  Merge-Reihenfolge. Bei derselben Funktion oder Komponente schlägt sie vor, später zu starten:
  `später <TICKET>` vor `ja <TICKET>`.
- `weiter`: Abgleich wiederholen, wenn etwas hängen geblieben scheint, oder nachdem du doch in einer
  Untersession geantwortet hast.
- `stopp` in einem Repo, dessen Regeln Pushes an dein Stopp-Wort binden: Die Trupps pushen und
  taggen nicht mehr. `weiter frei` gibt Push und Tag wieder frei.
- Zeigt die Leitstelle eine Karte für einen Start: anklicken. Die App lässt Starts nur auf dein Wort zu.
- Binden die Regeln eines Repos `Done` an Deploy und Live-Prüfung, oder deployt ein Merge mit
  prüfbarem Deploy-Stand, prüft der Trupp nach dem Merge nur lesend nach (Nachweis); `Done` kommt
  danach. Ohne solche Regeln belegt er nur den Deploy, ansehen bleibt Sache der Abnahme. Kann er
  etwas nicht selbst prüfen (etwa weil im Browser die Anmeldung fehlt), steht „Nachweis offen:
  nicht selbst prüfbar“: den Grund beheben, dann `nachweis <TICKET>`, und er prüft selbst.
  Ist der Nachweis gescheitert, fordert `nachweis <TICKET>` ihn nach der Behebung neu an. Steht
  „Nachweis offen“ (Deploy nicht prüfbar): selbst live nachsehen, dann `nachweis <TICKET> gesehen`.
  „Nachweis offen: keine Route“ heißt: Unter der Adresse antwortet kein Server; die Leitstelle
  zeigt dann die fehlende Einrichtung (nächster Punkt) statt weiterer Nachweise.
- Fehlt noch eine Einrichtung (Anwendung beim Hoster, DNS, Netzzugang), zeigt das Lagebild oben
  „Dein Teil / mein Teil, in dieser Reihenfolge“. Erledige deinen Teil bis zum ersten „Mein Teil“,
  dann `einrichten <TICKET>`: Das erlaubt der Leitstelle für genau diese Einrichtung, in deinem
  angemeldeten Browser-Tab auch zu speichern. Anmelden bleibt dein Teil.
- `Grenze 7`, `Schwelle 95 %`, `Schwelle Woche 98 %`: mehr oder weniger Trupps gleichzeitig, früher
  oder später aufhören (Schwelle: 5-Stunden-Limit, Schwelle Woche: Wochenlimit).
- Meldet die Leitstelle „Remote Control ist aus“: den Schalter in der Spalte neben dem Chat
  einschalten, sonst kommen ihre Benachrichtigungen nicht aufs Telefon.
- Läuft Claude auf einem Server (SSH) und soll im Browser nachsehen: Chrome mit „Claude in Chrome“
  auf deinem PC verbinden. `lokal.md`, Abschnitt „Umgebung“, sagt den Sessions, was es gibt.

Rückweg zum Stand vor einem Umbau: `git -C ~/.claude/leitstelle checkout <Tag>` (z. B.
`stand-2026-12-04`), zurück mit `git -C ~/.claude/leitstelle checkout main`. Solange du auf dem Tag
stehst, holt der Sessionstart keine Updates.

### Meldungen der Sessions

| Meldung | Bedeutet |
| --- | --- |
| `LAGEMELDUNG` | Zwischenstand. Die Session arbeitet weiter. |
| 🙋 `SPRECHWUNSCH` | Du musst antworten: bei einer Erkundung in der Leitstelle, sonst dort. |
| 🚨 `MAYDAY` | Die Session hängt und sagt, was sie braucht. |
| `FEUER AUS` | Ergebnis steht: Tickets, PR oder Vorschläge. |

## Ohne Leitstelle (Terminal oder einzelne Session)

| # | Du tippst | Was du dabei tust |
| --- | --- | --- |
| 1 | `erkundung <TICKET oder Idee in 1–2 Sätzen>` | Den Einsatzauftrag beantworten: `ja` oder Antworten zu den Nummern (`1 ja, 2 b` nimmt bei Frage 1 die Empfehlung und wählt bei Frage 2 die Option b). Grundsatzfragen kommen vorher einzeln; mit `einzeln` kommt jede Frage einzeln. |
| 2 | `/clear`, dann `umsetzen <TICKET>` | Nichts, bis der PR da ist. |
| 3 | PR lesen und mergen | Dann in Claude: „gemergt“. Claude räumt auf und belegt vorher den Deploy (Nachweis), wo einer gilt. |
| 4 | Schritt 2–3 je Ticket | Bis alle Tickets durch sind. |
| 5 | `/clear`, dann „Abnahme <TICKET>“ (Spec, oder das Ticket eines kleinen Einsatzes) | Die Seite lesen, `abgenommen <TICKET>`, `abgenommen <TICKET>, offen: <Punkte>` oder Nacharbeit nennen. |
| 6 | `nachbesprechung <Spec-TICKET>` (nur bei einer Spec) | Sagen, welche Vorschläge umgesetzt werden. |

Claude nennt nach jedem Schritt den nächsten Befehl. Ein kleiner Einsatz ist nach Schritt 1 schon beim PR.

## Wenn etwas hakt

- Claude hat etwas falsch verstanden: `/wait-what`.
- Etwas ist kaputt, Ursache unklar: `/diagnosing-bugs`.
- Unklar, welcher Befehl passt: `/ask-matt <Situation>`.
- Session sehr lang: an einer Schrittgrenze `/compact`.

## Neues Repo

`/leitstelle-einrichten` tippen, oder in `lokal.md` eine Zeile in die Tabelle „Projekt je Repo“
eintragen. Sonst nichts. `/leitstelle-einrichten prüfen` prüft nur die Voraussetzungen und ändert
nichts.
