#!/usr/bin/env bash
# test-vor-push.sh: prüft vor-push.sh ohne Netz: ein lokales Bare-Repo ist origin, gh ist eine
# Attrappe (VOR_PUSH_GH). Aufruf: bash test-vor-push.sh   Exit 0, wenn alle Fälle stimmen, sonst 1.
set -uo pipefail

hier=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
skript=$hier/vor-push.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fehler=0

export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=test@example.invalid
export GIT_CONFIG_NOSYSTEM=1 HOME=$tmp

pruefe() { # $1 Name, $2 erwartete Zeile, $3 erwarteter Exit, $4 tatsächliche Zeile, $5 tatsächlicher Exit
  if [[ $4 == "$2" && $5 == "$3" ]]; then
    echo "ok   $1 → $4 (Exit $5)"
  else
    echo "FEHL $1 → „$4“ Exit $5 (erwartet: „$2“ Exit $3)"
    fehler=1
  fi
}

commit() { # $1 Ordner, $2 Datei, $3 Inhalt
  printf '%s\n' "$3" >"$1/$2"
  git -C "$1" add "$2" && git -C "$1" commit --quiet -m "$2: $3"
}

neu() { # frisches origin und zwei Klone: $tmp/a (Trupp) und $tmp/b (andere)
  rm -rf "$tmp/origin.git" "$tmp/a" "$tmp/b"
  git init --quiet --bare -b main "$tmp/origin.git"
  git clone --quiet "$tmp/origin.git" "$tmp/b" 2>/dev/null
  git -C "$tmp/b" checkout --quiet -b main
  commit "$tmp/b" basis.txt eins
  git -C "$tmp/b" push --quiet origin main
  git clone --quiet "$tmp/origin.git" "$tmp/a"
  git -C "$tmp/a" checkout --quiet -b feat/x
}

lauf() { (cd "$tmp/a" && bash "$skript" "$@"); }

echo "# nachziehen"
neu
commit "$tmp/a" eigen.txt a
aus=$(lauf nachziehen main); pruefe "origin unverändert" "aktuell" 0 "$aus" $?

commit "$tmp/b" fremd.txt b
commit "$tmp/b" fremd2.txt c
git -C "$tmp/b" push --quiet origin main
aus=$(lauf nachziehen main); pruefe "zwei neue Commits auf main" "nachgezogen 2 Commits" 0 "$aus" $?
if git -C "$tmp/a" merge-base --is-ancestor origin/main HEAD; then
  echo "ok   HEAD enthält origin/main"
else
  echo "FEHL HEAD enthält origin/main nicht"
  fehler=1
fi

commit "$tmp/b" basis.txt fremd
git -C "$tmp/b" push --quiet origin main
commit "$tmp/a" basis.txt eigen
aus=$(lauf nachziehen main); pruefe "Konflikt in basis.txt" "Konflikt: basis.txt" 3 "$aus" $?
git -C "$tmp/a" merge --abort

aus=$(lauf nachziehen gibtsnicht); pruefe "unbekannter Branch" "fetch gescheitert" 4 "$aus" $?

commit "$tmp/b" fremd3.txt d
git -C "$tmp/b" push --quiet origin main
printf 'ungesichert\n' >"$tmp/a/fremd3.txt"
aus=$(lauf nachziehen main); code=$?
case $aus in
  "Merge verweigert: "*) pruefe "ungesicherte Datei im Weg" "$aus" 4 "$aus" $code ;;
  *) pruefe "ungesicherte Datei im Weg" "Merge verweigert: …" 4 "$aus" $code ;;
esac

rm -f "$tmp/a/fremd3.txt"
printf 'geändert\n' >>"$tmp/a/eigen.txt"
aus=$(lauf nachziehen main); pruefe "ungesicherte Änderung an verfolgter Datei" "Merge verweigert: ungesicherte Änderungen" 4 "$aus" $?
git -C "$tmp/a" checkout --quiet -- eigen.txt
git -C "$tmp/a" checkout --quiet --detach
aus=$(lauf nachziehen main); pruefe "abgelöster HEAD" "Merge verweigert: abgelöster HEAD" 4 "$aus" $?
git -C "$tmp/a" checkout --quiet main 2>/dev/null || git -C "$tmp/a" checkout --quiet -b main origin/main
aus=$(lauf nachziehen main); pruefe "HEAD ist der Default-Branch" "Merge verweigert: HEAD ist main" 4 "$aus" $?

echo "# ohne-checks"
cat >"$tmp/gh" <<'EOF'
#!/usr/bin/env bash
case "$*" in
  "pr checks"*) printf '%s\n' "$MOCK_CHECKS"; [[ $MOCK_CHECKS == *"no checks"* ]] && exit 1; exit 0 ;;
  "pr view"*) [[ -n ${MOCK_MERGEABLE:-} ]] || exit 1; printf '%s\n' "$MOCK_MERGEABLE" ;;
esac
EOF
chmod +x "$tmp/gh"
export VOR_PUSH_GH=$tmp/gh
gh_fall() { # $1 Name, $2 Checks-Ausgabe, $3 mergeable, $4 erwartete Zeile, $5 erwarteter Exit
  local aus code
  aus=$(MOCK_CHECKS=$2 MOCK_MERGEABLE=$3 bash "$skript" ohne-checks 12)
  code=$?
  pruefe "$1" "$4" "$5" "$aus" "$code"
}
gh_fall "Checks gemeldet" $'CI\tpass\t1m\thttps://example.invalid' MERGEABLE "checks da" 0
gh_fall "keine Checks, Konflikt" "no checks reported on the 'feat/x' branch" CONFLICTING "Konflikt" 3
gh_fall "keine Checks, mergeable" "no checks reported on the 'feat/x' branch" MERGEABLE "warten" 5
gh_fall "keine Checks, unbekannt" "no checks reported on the 'feat/x' branch" UNKNOWN "warten" 5
gh_fall "gh-Fehler statt Checks" "no pull requests found for branch \"feat/x\"" "" "nicht prüfbar no pull requests found for branch \"feat/x\"" 4
gh_fall "keine Checks, gh pr view scheitert" "no checks reported on the 'feat/x' branch" "" "nicht prüfbar gh pr view 12 gescheitert" 4

echo "# Aufruf"
bash "$skript" >/dev/null 2>&1; pruefe "ohne Argumente" "" 2 "" $?
bash "$skript" ohne-checks zwölf >/dev/null 2>&1; pruefe "PR keine Zahl" "" 2 "" $?
bash "$skript" sonst main >/dev/null 2>&1; pruefe "unbekannte Form" "" 2 "" $?

exit "$fehler"
