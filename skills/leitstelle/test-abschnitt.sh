#!/usr/bin/env bash
# test-abschnitt.sh: prüft abschnitt.awk. Reines bash und awk, keine Abhängigkeiten.
# Aufruf: bash test-abschnitt.sh   Exit 0, wenn alle Fälle stimmen, sonst 1.
set -uo pipefail

hier=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
fehler=0

abschnitt() { # $1 Überschrift, Text auf stdin
  awk -v kopf="$1" -f "$hier/abschnitt.awk"
}

pruefe() { # $1 Name, $2 erwartet, $3 tatsächlich
  if [[ $2 == "$3" ]]; then
    echo "ok   $1"
  else
    echo "FEHL $1"
    printf '  erwartet: %q\n  erhalten: %q\n' "$2" "$3"
    fehler=1
  fi
}

ohne_leer() { grep -v '^[[:space:]]*$' || true; }

# Setzt text aus stdin. Kein text=$(cat <<'EOF' …): Bash 3.2 (macOS) zählt in $(…) die Backticks im Heredoc mit.
lies() { text=$(cat); }

# 1. „keine“ und danach die Fußzeile im letzten Abschnitt: nur „keine“, also keine Einträge.
lies <<'EOF'
## Zur Abnahme
- ein Punkt

## Nicht geprüft
keine

🤖 Generated with [Claude Code](https://claude.com/claude-code)
EOF
pruefe "keine + Fußzeile" "keine" "$(abschnitt "Nicht geprüft" <<<"$text" | ohne_leer)"

# 2. Fußzeile ohne Emoji und ohne Link, danach Co-Authored-By.
lies <<'EOF'
## Nicht geprüft
keine
Generated with Claude Code
Co-Authored-By: Jemand <jemand@example.com>
EOF
pruefe "Fußzeile ohne Emoji" "keine" "$(abschnitt "Nicht geprüft" <<<"$text" | ohne_leer)"

# 3. Co-Authored-By allein beendet den Abschnitt.
lies <<'EOF'
## Abweichungen
keine
Co-Authored-By: Jemand <jemand@example.com>
EOF
pruefe "Co-Authored-By" "keine" "$(abschnitt "Abweichungen" <<<"$text" | ohne_leer)"

# 4. Eine Trennlinie „---“ im Abschnitt beendet ihn nicht: spätere Einträge bleiben.
lies <<'EOF'
## Zur Abnahme
- erster Punkt
---
- späterer Punkt

## Nicht geprüft
keine
EOF
pruefe "--- im Abschnitt" $'- erster Punkt\n---\n- späterer Punkt' "$(abschnitt "Zur Abnahme" <<<"$text" | ohne_leer)"

# 5. Code-Block mit „##“ und Fußzeile darin bleibt im Abschnitt.
lies <<'EOF'
## Abweichungen
- vorher
```
## keine Überschrift
Generated with Claude Code
```
- nachher

## Zur Abnahme
keine
EOF
pruefe "Code-Block mit ##" $'- vorher\n```\n## keine Überschrift\nGenerated with Claude Code\n```\n- nachher' \
  "$(abschnitt "Abweichungen" <<<"$text" | ohne_leer)"

# 6. Fehlender Abschnitt.
pruefe "Abschnitt fehlt" "__FEHLT__" "$(abschnitt "Nicht geprüft" <<<"## Angenommen"$'\n'"keine")"

# 7. Unterüberschrift (Ebene 3) gehört zum Abschnitt der Ebene 2.
lies <<'EOF'
## Zur Abnahme
### Teil
- Punkt
## Nicht geprüft
keine
EOF
pruefe "Ebene 3 bleibt drin" $'### Teil\n- Punkt' "$(abschnitt "Zur Abnahme" <<<"$text" | ohne_leer)"

# 8. Co-Authored-By in anderer Schreibweise beendet den Abschnitt auch.
lies <<'EOF'
## Abweichungen
keine
Co-authored-by: Jemand <jemand@example.com>
EOF
pruefe "Co-authored-by klein" "keine" "$(abschnitt "Abweichungen" <<<"$text" | ohne_leer)"

# 9. ~~~-Block mit ``` und ## darin: ``` schließt ihn nicht.
lies <<'EOF'
## Abweichungen
~~~
```
## keine Überschrift
~~~
- nachher
## Zur Abnahme
keine
EOF
pruefe "~~~-Block mit \`\`\`" $'~~~\n```\n## keine Überschrift\n~~~\n- nachher' "$(abschnitt "Abweichungen" <<<"$text" | ohne_leer)"

# 10. ````-Block: ein kürzerer Zaun und ein Zaun mit Text danach schließen ihn nicht.
lies <<'EOF'
## Abweichungen
````
```js
## keine Überschrift
```
````
- nachher
## Zur Abnahme
keine
EOF
pruefe "\`\`\`\`-Block mit \`\`\`" $'````\n```js\n## keine Überschrift\n```\n````\n- nachher' \
  "$(abschnitt "Abweichungen" <<<"$text" | ohne_leer)"

# 11. Ein Zaun mit Text danach schließt einen offenen ```-Block nicht.
lies <<'EOF'
## Abweichungen
```
```js
## keine Überschrift
```
- nachher
## Zur Abnahme
keine
EOF
pruefe "\`\`\`js im offenen Block" $'```\n```js\n## keine Überschrift\n```\n- nachher' \
  "$(abschnitt "Abweichungen" <<<"$text" | ohne_leer)"

# 12. Eine Überschrift der Ebene 1 beendet einen Abschnitt der Ebene 2; als Abschnitt zählt sie nie.
lies <<'EOF'
## Nicht geprüft
keine
# Anhang
- kein Eintrag
EOF
pruefe "Ebene 1 beendet" "keine" "$(abschnitt "Nicht geprüft" <<<"$text" | ohne_leer)"
pruefe "Ebene 1 kein Abschnitt" "__FEHLT__" "$(abschnitt "Anhang" <<<"$text")"

exit $fehler
