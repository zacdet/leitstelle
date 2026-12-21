#!/usr/bin/env bash
# vor-push.sh: zwei Prüfungen rund um den Push des Trupps (umsetzen, Schritt 6).
# Läuft unter macOS /bin/bash 3.2 mit BSD-Werkzeugen.
#
# Aufruf:
#   vor-push.sh nachziehen <Default-Branch>
#     Vor dem Push: git fetch origin <Default-Branch>; enthält HEAD origin/<Default-Branch> nicht,
#     wird er hineingemergt (kein Rebase). Ausgabe, genau eine Zeile:
#       aktuell                      nichts zu tun, Exit 0
#       nachgezogen <n> Commits      gemergt, Exit 0; die betroffenen Prüfungen laufen danach erneut
#       Konflikt: <datei>, …         der Merge steht mit Konflikten im Worktree, Exit 3
#       Merge verweigert: <Grund>    nichts gemergt, Exit 4: ungesicherte Änderungen an verfolgten
#                                    Dateien, abgelöster HEAD, HEAD ist der Default-Branch, oder
#                                    git verweigert den Merge (Meldung von git)
#       fetch gescheitert            Exit 4
#   vor-push.sh ohne-checks <PR>
#     Meldet gh pr checks „no checks reported“, liest es mergeable, weil ein Konflikt mit dem
#     Default-Branch den Start der CI verhindert. Ausgabe, genau eine Zeile:
#       checks da                    die CI hat Prüfungen gemeldet (Zeilen mit Tabulator), Exit 0
#       Konflikt                     mergeable CONFLICTING: erst nachziehen, Exit 3
#       warten                       MERGEABLE oder UNKNOWN: die CI ist noch nicht gestartet, Exit 5
#       nicht prüfbar <grund>        Exit 4
# Exit 2 bei falschem Aufruf.
#
# Umgebung (für Tests): VOR_PUSH_GH (Standard gh).
set -uo pipefail

aufruf() {
  echo "Aufruf: $0 nachziehen <Default-Branch> | $0 ohne-checks <PR>" >&2
  exit 2
}

[[ $# -eq 2 && -n $2 ]] || aufruf

case $1 in
  nachziehen)
    basis=$2
    if ! zweig=$(git symbolic-ref -q --short HEAD); then
      echo "Merge verweigert: abgelöster HEAD"
      exit 4
    fi
    if [[ $zweig == "$basis" ]]; then
      echo "Merge verweigert: HEAD ist $basis"
      exit 4
    fi
    if [[ -n $(git status --porcelain --untracked-files=no) ]]; then
      echo "Merge verweigert: ungesicherte Änderungen"
      exit 4
    fi
    git fetch --quiet origin "$basis" >/dev/null 2>&1 || { echo "fetch gescheitert"; exit 4; }
    if git merge-base --is-ancestor "origin/$basis" HEAD; then
      echo "aktuell"
      exit 0
    fi
    n=$(git rev-list --count "HEAD..origin/$basis")
    if meldung=$(git merge --no-edit --quiet "origin/$basis" 2>&1); then
      echo "nachgezogen $n Commits"
      exit 0
    fi
    konflikt=$(git -c core.quotePath=false diff --name-only --diff-filter=U | paste -s -d ',' - | sed 's/,/, /g')
    if [[ -z $konflikt ]]; then
      echo "Merge verweigert: $(printf '%s\n' "$meldung" | head -n 1)"
      exit 4
    fi
    echo "Konflikt: $konflikt"
    exit 3 ;;
  ohne-checks)
    pr=$2
    [[ $pr =~ ^[0-9]+$ ]] || aufruf
    gh=${VOR_PUSH_GH:-gh}
    aus=$("$gh" pr checks "$pr" 2>&1 </dev/null)
    if ! printf '%s' "$aus" | grep -q -i 'no checks reported'; then
      if printf '%s' "$aus" | grep -q "$(printf '\t')"; then
        echo "checks da"
        exit 0
      fi
      echo "nicht prüfbar $(printf '%s\n' "$aus" | head -n 1)"
      exit 4
    fi
    if ! m=$("$gh" pr view "$pr" --json mergeable --jq .mergeable 2>/dev/null </dev/null); then
      echo "nicht prüfbar gh pr view $pr gescheitert"
      exit 4
    fi
    case $m in
      CONFLICTING) echo "Konflikt"; exit 3 ;;
      MERGEABLE | UNKNOWN) echo "warten"; exit 5 ;;
      *) echo "nicht prüfbar mergeable $m"; exit 4 ;;
    esac ;;
  *) aufruf ;;
esac
