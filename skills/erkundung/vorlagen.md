# Vorlagen für `erkundung`

Beide Vorlagen nennen Fachbegriffe aus dem Glossar des Repos und beachten dessen ADRs. Statt
Dateipfaden und Code stehen Schnittstellen und Verhalten darin; Pfade veralten. Ausnahmen: ein
Ausschnitt aus einem Prototyp, der eine Entscheidung genauer fasst als Prosa (Zustandsmaschine,
Schema, Typform), und die Zeile „Berührt:“ des Tickets.

## Schnittregeln für Tickets

- **Tracer Bullet:** Jedes Ticket schneidet schmal, aber vollständig durch alle Schichten (Schema,
  API, UI, Tests) und ist für sich vorführbar oder prüfbar.
- Jedes Ticket passt in ein frisches Kontextfenster.
- Vorarbeiten, die die Änderung leicht machen, kommen als eigene Tickets zuerst.
- **Blocker** nennt nur, was das Ticket wirklich aufhält. Ein Ticket ohne Blocker kann sofort starten.
- **Breiter Umbau** (eine mechanische Änderung, die überall zugleich bricht): erweitern, in Stapeln
  umstellen, zurückbauen. Erst die neue Form neben der alten, dann je Paket oder Ordner ein Ticket,
  am Ende ein Ticket, das die alte Form entfernt und von allen Stapeln blockiert wird.
- **Tickets aus der Umsetzung** (Befunde, Folgearbeiten) hängen nie an der Spec, sonst ist sie nicht
  schließbar. Rechnet die Spec mit solchen Tickets (etwa eine Prüf-Spec), legt die Erkundung ein
  Sammel-Ticket an (`needs-triage`, Assignee, als verwandt mit der Spec verknüpft) und nennt es in
  der Spec. Die Trupps hängen ihre Tickets darunter.
- **Exklusive Ressource:** Brauchen die Prüfbefehle des Repos für ein Ticket einen geteilten
  lokalen Dienst (etwa einen lokalen Datenbank-Stack mit festem Namen und festen Ports), trägt die
  Beschreibung des Tickets die Zeile „Exklusiv: <Ressource>“. Die Leitstelle startet dann höchstens
  einen Trupp je Ressource zugleich. Trennen die Prüfbefehle die Trupps schon selbst (eigene
  Datenbank je Testlauf, eigene Ports je Worktree; Repo-Doku lesen), entfällt die Zeile.
- **Berührt:** Jedes Ticket nennt in der Zeile „Berührt:“ die Dateien oder Bereiche, die es
  voraussichtlich ändert, Funktionen und Komponenten mit Namen. Die Leitstelle legt danach die
  Merge-Reihenfolge fest (`leitstelle`, Schritt 1, **Berührt-Abgleich**; Merge-Reihenfolge im
  Lagebild, Schritt 8).
- **Gemeinsame Ergebnisse** paralleler Tickets (Befundlisten, Abdeckung) stehen nicht in der
  Spec-Beschreibung: Jedes Ticket trägt sein Ergebnis als Kommentar an sich selbst ein, die Spec
  verlinkt die Tickets. Die Beschreibung bleibt kurz, weil jeder Trupp sie liest und jedes Schreiben
  an ihr den ganzen Text zurückgibt. Lange Anhänge (Inventare) werden ein Dokument am Projekt.

## Spec

```markdown
## Zielbild

Aus dem Einsatzauftrag: der Wortlaut des Alarms und die eigene Fassung, mit Link zum Kommentar
`Einsatzauftrag v<n>` und zur Antwort darauf.

## Problem

Das Problem aus Sicht des Nutzers.

## Lösung

Die Lösung aus Sicht des Nutzers.

## User Stories

Eine lange, nummerierte Liste, die jeden Aspekt abdeckt:
1. Als <Akteur> möchte ich <Fähigkeit>, damit <Nutzen>.

## Umsetzungsentscheidungen

Module und ihre Schnittstellen, Architektur, Schema-Änderungen, API-Verträge, Klärungen.

## Testentscheidungen

Testpunkte (Seams), was einen guten Test hier ausmacht (äußeres Verhalten), Vorbilder im Code.
Prüft die Spec bestehendes Verhalten gegen eine Definition: die Rangfolge der Definitionsquellen
(z. B. Doku vor Spec vor Code-Kommentar; ein Kommentar als Quelle wird im Test gekennzeichnet).
Erwartete Werte kommen nie aus der heutigen Ausgabe.
Nur wenn die Repo-Regeln Mutationsproben für kritische Invarianten verlangen: je Invariante die
Mutation (was auf einer isolierten Kopie absichtlich gebrochen wird) und der Test, der dann
scheitern muss.

## Angenommen

Die Liste: je Zeile Entscheidung und Grund.

## Abnahmekriterien

Bis zum PR prüfbar: je Kriterium der Prüfbefehl, Test oder CI-Job.
Erst nach dem Deploy prüfbar: Adresse und Klickpfad, für die Abnahme.

## Nicht im Umfang

## Definition of Done

In Klartext.
```

## Ticket

```markdown
Berührt: <Dateien oder Bereiche, die das Ticket voraussichtlich ändert, z. B. `apps/web/lib/export.ts`, Komponente Kalender>
Exklusiv: <Ressource>   (nur wenn die Schnittregel „Exklusive Ressource“ greift; sonst weglassen)

## Zielbild

Nur beim kleinen Einsatz ohne Spec: wie in der Spec, dazu die Kriterien, die erst nach dem Deploy
prüfbar sind.

## Was gebaut wird

Das Verhalten von Ende zu Ende, aus Sicht des Nutzers.

## Abnahmekriterien

- [ ] Je Kriterium eine Prüfung mit sichtbarer Ausgabe: ein Befehl, ein Test, ein Screenshot. Nur
      Kriterien, die bis zum PR prüfbar sind; was erst nach dem Deploy geht, steht unter Zielbild
      bzw. in der Spec.

## Nicht im Umfang
```

Parent und Blocker stehen als native Relationen am Ticket, nicht im Text.
