---
name: erkundung
description: "Erkundung: einen Einsatz planen, also Triage, Grillen, Spec und Tickets in einer Session. Nur aufrufen, wenn ein Auftrag oder der Mensch `erkundung` ausdrücklich nennt."
argument-hint: "<TICKET> oder Idee in 1–2 Sätzen, optional: ohne-befehl"
---

# Erkundung

Einen **Einsatz** vom rohen Ticket oder von der Idee bis zu umsetzbaren Tickets bringen, in einem
Kontextfenster. Argumente: `$ARGUMENTS`

Lies zuerst `~/.claude/leitstelle/skills/leitstelle/gemeinsam.md` vollständig (Begriffe, Quellen,
Angenommen, Meldung, Vorbehalte des Menschen, Worktree, Prüfen).

## 1. Eingang

- **Ticket genannt:** Ticket, Kommentare und Labels lesen. Trägt es `needs-triage` oder kein
  Triage-Label, weiter mit Schritt 2. Sonst Schritt 3.
- **Idee genannt:** im Tracker nach Dubletten suchen. Gibt es ein passendes Ticket, dieses nehmen.
  Sonst ohne Ticket weiter mit Schritt 3.

Fertig, wenn feststeht, worum es geht und ob Triage nötig ist.

## 2. Triage (nur rohes Ticket)

1. **Schon gebaut?** Im Code nach dem verlangten Verhalten suchen, nach dem Fachbegriff, nicht nach
   dem Wortlaut. Nennen, wo gesucht wurde.
2. **Stimmt die Behauptung?** Einen Fehler nach den gemeldeten Schritten nachstellen. Ergebnis:
   bestätigt (mit Codepfad), nicht bestätigt, oder zu wenig Angaben.
3. **Einordnen:** Kategorie (`bug` / `enhancement`) und Zustand.
   - Umsetzbar: hier weiter mit Schritt 3. Das Ticket behält `needs-triage`, bis Schritt 6 bzw. 7
     es zur Spec bzw. zum Umsetzungs-Ticket macht.
   - `needs-info`, `wontfix`, `ready-for-human`: Menschenfrage. Nach der Antwort Label und
     Kommentar setzen (Triage-Regeln des Repos), dann **Meldung** `FEUER AUS` und Ende.

Fertig, wenn beide Prüfungen ein Ergebnis haben und der Zustand feststeht.

## 3. Grillen

Das Skill-Werkzeug zweimal aufrufen: `mattpocock-skills:grilling` und
`mattpocock-skills:domain-modeling`. Dabei gilt **Angenommen** aus `gemeinsam.md`: Nur
Menschenfragen gehen in die Runden, alles Umkehrbar-Technische in die Liste. Warten Fragen auf den
Menschen, endet der Zug mit **Meldung** `SPRECHWUNSCH`.

Fertig, wenn die Frontier leer ist: jede Menschenfrage beantwortet, jede andere Entscheidung in der
Liste.

## 4. Größe

- **Klein:** eine Session, ein PR.
- **Groß:** mehrere PRs oder mehrere Tage.

## 5. Entschluss

Ein einziger Entschluss an den Menschen, kurz genug zum Überfliegen:

- **Testpunkte:** die Seams, an denen das Verhalten geprüft wird. Vorhandene vor neuen, so hoch wie
  möglich, am liebsten einer. Jedes Abnahmekriterium nennt einen Prüfbefehl des Repos für den
  **Ausschnitt** des Tickets (`gemeinsam.md`, Prüfen); was nur repo-weit prüfbar ist, prüft die CI.
- **Aufteilung** (nur groß): nummerierte Tickets mit Titel, „Blockiert von“ und was das Ticket von
  Ende zu Ende liefert. Schnittregeln: `~/.claude/leitstelle/skills/erkundung/vorlagen.md`.
- **Angenommen:** die Liste.

Dann:

- **Groß:** auf einen einzigen Befehl warten (**Meldung** `SPRECHWUNSCH`). Enthalten die Argumente
  `ohne-befehl`, den Entschluss zeigen und ohne Warten weiter.
- **Klein:** den Entschluss zeigen und ohne Warten weiter.

## 6. Veröffentlichen (groß)

1. Die Spec schreiben, Vorlage in `vorlagen.md`, mit Abschnitt „Angenommen“ und allem, was die
   Repo-Regeln für eine Spec zusätzlich verlangen. Gibt es zum Einsatz schon ein Ticket, wird
   **dieses** zur Spec: den ursprünglichen Wortlaut in einen Kommentar retten, die Beschreibung
   ersetzen, `needs-triage` entfernen und `ready-for-agent` hinzufügen (Labels einzeln). Sonst ein
   neues Ticket anlegen.
2. Tickets als Untertickets der Spec anlegen, Blocker zuerst, Blocker als native Relation.
3. Haben Glossar oder ADRs sich beim Grillen geändert: eigener Docs-Branch nach der Branch-Regel
   des Repos, PR gegen den Default-Branch, in der Spec verlinkt.

Fertig, wenn jedes Ticket Parent, Assignee, `ready-for-agent`, seine Blocker und Abnahmekriterien
als Prüfungen mit sichtbarer Ausgabe hat. Dann **Meldung** `FEUER AUS` mit Spec-Kennung, der Liste
der Tickets und, falls vorhanden, dem Docs-PR.

## 7. Umsetzen (klein)

Das Ticket des Einsatzes wird das Umsetzungs-Ticket: Abschnitt „Angenommen“ und Abnahmekriterien
ergänzen (Ticket-Vorlage in `vorlagen.md`), `needs-triage` entfernen und `ready-for-agent`
hinzufügen. Fehlt ein Ticket, eines anlegen. Dann in dieser Session das Skill-Werkzeug mit
`umsetzen` und der Ticket-Kennung aufrufen. Dessen Meldung beendet die Session.
