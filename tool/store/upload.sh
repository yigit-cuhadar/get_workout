#!/bin/bash
# APP_ID=<App Store Connect app id> tool/store/upload.sh [--dry-run] <lang>... | all
#
# Uploads the composed iPhone screenshots (store/screenshots/<lang>/0[1-8]_*.png,
# 1320x2868) to every App Store locale that shows that language's set, on the
# app's editable version, with the forge's tools/asc_screenshots.py; each
# locale's set is replaced, in shot order. APP_ID is in LOCAL.md. The
# regional listings reuse their language's set, and the 11 store-only locales
# (no app language) the English one. --dry-run prints the commands.
set -uo pipefail

ROOT=$(cd "$(dirname "$0")/../.." && pwd)
FORGE=$(cd "$ROOT/../.." && pwd)
APP_ID=${APP_ID:?set APP_ID to the App Store Connect app id (LOCAL.md)}
# 6.9" iPhone; asc_screenshots.py names App Store Connect's display types.
DISPLAY=APP_IPHONE_67
# compose.py ORDER: an older set (04_logger, ...) is refused.
SET="01_benchm 02_strength 03_sets 04_calendar 05_plan 06_today 07_body 08_lock"
ALL_LANGS="en tr es de fr pt it ja ko zh-Hant pl nl ar he id vi th sv da nb cs ro uk hu zh-Hans ru ca hr sk el fi hi ms"

locales_of() {
  case $1 in
    en) echo en-US en-GB en-AU en-CA bn-BD gu-IN kn-IN ml-IN mr-IN or-IN pa-IN ta-IN te-IN ur-PK sl-SI ;;
    es) echo es-ES es-MX ;;
    fr) echo fr-FR fr-CA ;;
    pt) echo pt-BR pt-PT ;;
    de) echo de-DE ;;
    nl) echo nl-NL ;;
    nb) echo no ;;
    ar) echo ar-SA ;;
    *) echo "$1" ;;
  esac
}

dry=0 langs=()
for arg in "$@"; do
  case $arg in
    --dry-run) dry=1 ;;
    all) read -ra langs <<<"$ALL_LANGS" ;;
    -*) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2 ;;
    *) langs+=("$arg") ;;
  esac
done
((${#langs[@]})) || { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }

failed=()
for lang in "${langs[@]}"; do
  shots=()
  for name in $SET; do shots+=("$ROOT/store/screenshots/$lang/$name.png"); done
  if ! ls "${shots[@]}" >/dev/null 2>&1; then
    echo "$lang: not this set's eight composed screenshots ($SET)" >&2
    failed+=("$lang")
    continue
  fi
  for locale in $(locales_of "$lang"); do
    cmd=(python3 "$FORGE/tools/asc_screenshots.py" "$APP_ID" "$DISPLAY" "$locale" "${shots[@]}")
    if ((dry)); then
      echo "${cmd[*]}"
    else
      echo "$lang → $locale"
      "${cmd[@]}" || failed+=("$locale")
    fi
  done
done
((${#failed[@]} == 0)) || { echo "Failed: ${failed[*]}" >&2; exit 1; }
