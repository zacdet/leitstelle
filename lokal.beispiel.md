# Lokale Angaben (Vorlage)

`einrichten.sh` kopiert diese Datei nach `lokal.md`, wenn es die noch nicht gibt. `lokal.md` bleibt auf
dem Rechner und kommt nicht ins Repo. Beispiele unten anpassen, Unpassendes löschen.

## Issue tracker

**Beispiel Linear:** Linear, Team **ABC**, Ticket-Kennung `ABC-<n>` (Branch: `feat/abc-<n>-<kurz>`).
Zugriff über den Linear-MCP. Unterticket über `parentId`, Blocker über `blockedBy`, Labels über
`addLabels` / `removeLabels`.

**Beispiel GitHub Issues:** Issues im jeweiligen Repo über `gh issue`, Kennung `#<n>`
(Branch: `feat/<n>-<kurz>`).

- Assignee: <dein Name, oder „keiner“>

Projekt je Repo (Name des Repo-Ordners):

| Repo | Projekt |
| --- | --- |
| mein-repo | Mein Projekt |

Repo nicht in der Tabelle: vor dem ersten Ticket nach dem Projekt fragen.
