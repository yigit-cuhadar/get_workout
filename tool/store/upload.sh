#!/bin/bash
# APP_ID=<App Store Connect app id> tool/store/upload.sh [--dry-run] [--page <name>] <lang>... | all
#
# Uploads the composed iPhone screenshots (store/screenshots/<lang>/0[1-8]_*.png,
# 1320x2868) to every App Store locale that shows that language's set, with
# the forge's tools/asc_screenshots.py; each locale's set is replaced, in shot
# order. APP_ID is in LOCAL.md. The target is the app's editable version, or
# with --page the custom product page of that name in
# store/custom_product_pages.json, in that page's `screenshots` order. The
# regional listings reuse their language's set, and the 11 store-only locales
# (no app language) the English one. --dry-run reads App Store Connect and
# prints what would change, changing nothing.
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

usage() { sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }

flags=() page="" langs=()
while (($#)); do
  case $1 in
    --dry-run) flags+=(--dry-run) ;;
    --page) page=${2:?}; flags+=(--page "$2"); shift ;;
    all) read -ra langs <<<"$ALL_LANGS" ;;
    -*) usage ;;
    *) langs+=("$1") ;;
  esac
  shift
done
((${#langs[@]})) || usage
# The screens in upload order: the page's, else the set's.
if [[ -n $page ]]; then
  order=$(python3 -c '
import json, sys
pages = json.load(open(sys.argv[1]))["pages"]
page = next((p for p in pages if p["name"] == sys.argv[2]), None)
if page is None:
    sys.exit("No page %r in %s (pages: %s)" % (sys.argv[2], sys.argv[1], ", ".join(p["name"] for p in pages)))
print(" ".join(page["screenshots"]))
' "$ROOT/store/custom_product_pages.json" "$page") || exit 2
else
  order=$(for name in $SET; do printf '%s ' "${name#*_}"; done)
fi

failed=()
for lang in "${langs[@]}"; do
  dir=$ROOT/store/screenshots/$lang shots=()
  for name in $SET; do
    [[ -f $dir/$name.png ]] && continue
    echo "$lang: not this set's eight composed screenshots ($SET)" >&2
    failed+=("$lang")
    continue 2
  done
  for screen in $order; do
    for name in $SET; do [[ ${name#*_} == "$screen" ]] && shots+=("$dir/$name.png"); done
  done
  ((${#shots[@]} == 8)) || { echo "Not the set's eight screens: $order" >&2; exit 2; }
  for locale in $(locales_of "$lang"); do
    echo "$lang → $locale"
    python3 "$FORGE/tools/asc_screenshots.py" ${flags[@]+"${flags[@]}"} "$APP_ID" "$DISPLAY" "$locale" "${shots[@]}" ||
      failed+=("$locale")
  done
done
((${#failed[@]} == 0)) || { echo "Failed: ${failed[*]}" >&2; exit 1; }
