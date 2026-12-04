# Vorlagen für `erkundung`

Beide Vorlagen nennen Fachbegriffe aus dem Glossar des Repos und beachten dessen ADRs. Statt
Dateipfaden und Code stehen Schnittstellen und Verhalten darin; Pfade veralten. Ausnahme: ein
Ausschnitt aus einem Prototyp, der eine Entscheidung genauer fasst als Prosa (Zustandsmaschine,
Schema, Typform).

## Schnittregeln für Tickets

- **Tracer Bullet:** Jedes Ticket schneidet schmal, aber vollständig durch alle Schichten (Schema,
  API, UI, Tests) und ist für sich vorführbar oder prüfbar.
- Jedes Ticket passt in ein frisches Kontextfenster.
- Vorarbeiten, die die Änderung leicht machen, kommen als eigene Tickets zuerst.
- **Blocker** nennt nur, was das Ticket wirklich aufhält. Ein Ticket ohne Blocker kann sofort starten.
- **Breiter Umbau** (eine mechanische Änderung, die überall zugleich bricht): erweitern, in Stapeln
  umstellen, zurückbauen. Erst die neue Form neben der alten, dann je Paket oder Ordner ein Ticket,
  am Ende ein Ticket, das die alte Form entfernt und von allen Stapeln blockiert wird.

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
