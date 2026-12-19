#!/bin/bash
# SIM=<udid> tool/store/capture.sh [--install] [--shots <a,b,...>] <lang>... | all
#
# Unattended store captures on the iOS simulator of LOCAL.md with the debug build
# (flutter build ios --simulator --debug; --install installs it, keeping the
# app's data). Per language: the simulator's language (a reboot when it
# changes), the app launched in capture mode (lib/app/store_capture/: the
# shots asked for in the app's Documents/store_capture/run, which it takes),
# the demo seed when the app asks (prep_user.sh, for the app's guest), then a
# screenshot per shot into store/screenshots/captures/<lang>/<shot>.png.
# --shots takes the names of SHOTS below; all of them by default.
#
# One guest serves every language: the first run starts it, later ones
# reseed it. The lock screens are a group of their own, after every other
# shot of every language: at each the script locks the simulator
# (tool/store/simlock.m, SpringBoard's private lock service), captures once
# the rest timer is under a minute and shuts the simulator down, as only a
# restart unlocks it; the next capture boots it. Where simlock fails it
# waits instead: lock by hand (the side button), then create
# build/store/locked. After a first install the first two locks ask about
# the app's Live Activities (Allow, then Always Allow): take en's lock twice
# with REST_LEFT=12, answering each in the time that leaves, before the
# languages (workflow/store-screenshots.md, step 2).
set -uo pipefail

SIM=${SIM:?set SIM to the simulator UDID (LOCAL.md)}
APP_ID=com.getworkout.app
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
# Shot's order and file names in lib/app/store_capture/store_capture.dart.
SHOTS="plan today progress calendar volume strength exercise_bench lock"
ALL_LANGS="en tr es de fr pt it ja ko zh-Hant pl nl ar he id vi th sv da nb cs ro uk hu zh-Hans ru ca hr sk el fi hi ms"
# The lock screen is captured with this many seconds of rest left. Less of
# it leaves time to answer the question about Live Activities.
REST_LEFT=${REST_LEFT:-55}
LOCKED=$ROOT/build/store/locked
LOCK=$ROOT/build/store/simlock
# Seconds to wait for the app's next request: a debug start, or a seed.
WAIT=300
# Seconds for the app to take its run file: only a debug build of the
# capture mode does.
START=20

usage() { sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }

locale_of() {
  case $1 in
    en) echo en_US ;; tr) echo tr_TR ;; es) echo es_ES ;; de) echo de_DE ;;
    fr) echo fr_FR ;; pt) echo pt_BR ;; it) echo it_IT ;; ja) echo ja_JP ;;
    ko) echo ko_KR ;; zh-Hant) echo zh_TW ;; zh-Hans) echo zh_CN ;;
    pl) echo pl_PL ;; nl) echo nl_NL ;; ar) echo 'ar_SA@numbers=latn' ;;
    he) echo he_IL ;; id) echo id_ID ;; vi) echo vi_VN ;; th) echo th_TH ;;
    sv) echo sv_SE ;; da) echo da_DK ;; nb) echo nb_NO ;; cs) echo cs_CZ ;;
    ro) echo ro_RO ;; uk) echo uk_UA ;; hu) echo hu_HU ;; ru) echo ru_RU ;;
    ca) echo ca_ES ;; hr) echo hr_HR ;; sk) echo sk_SK ;; el) echo el_GR ;;
    fi) echo fi_FI ;; hi) echo hi_IN ;; ms) echo ms_MY ;;
    *) return 1 ;;
  esac
}

install=0 wanted=all langs=()
while (($#)); do
  case $1 in
    --install) install=1 ;;
    --shots) wanted=${2:?}; shift ;;
    all) read -ra langs <<<"$ALL_LANGS" ;;
    -*) usage ;;
    *) langs+=("$1") ;;
  esac
  shift
done
((${#langs[@]})) || usage
for lang in "${langs[@]}"; do
  locale_of "$lang" >/dev/null || { echo "Unknown language $lang" >&2; exit 2; }
done
# The shots asked for, lock aside: those come as a group of their own.
shots="" lock=0
for shot in $SHOTS; do
  [[ $wanted == all || ,$wanted, == *,$shot,* ]] || continue
  if [[ $shot == lock ]]; then lock=1; else shots+=${shots:+,}$shot; fi
done
[[ -n $shots || $lock == 1 ]] || { echo "No known shot in $wanted" >&2; exit 2; }

set_language() {
  local current
  xcrun simctl bootstatus "$SIM" -b >/dev/null
  current=$(xcrun simctl spawn "$SIM" defaults read -g AppleLanguages |
    tr -d ' \n"()' | cut -d, -f1)
  if [[ $current != "$1" ]]; then
    xcrun simctl spawn "$SIM" defaults write -g AppleLanguages -array "$1"
    xcrun simctl spawn "$SIM" defaults write -g AppleLocale -string "$(locale_of "$1")"
    xcrun simctl shutdown "$SIM"
    xcrun simctl bootstatus "$SIM" -b >/dev/null
  fi
  xcrun simctl status_bar "$SIM" override --time 9:41 --batteryState charged \
    --batteryLevel 100 --cellularMode active --cellularBars 4 --wifiBars 3
}

# The app's next request in $dir/ready, once it differs from $last.
next_request() {
  local i name
  for ((i = 0; i < WAIT * 4; i++)); do
    name=$(cat "$dir/ready" 2>/dev/null)
    [[ -n $name && $name != "$last" ]] && { echo "$name"; return; }
    sleep 0.25
  done
  return 1
}

# The simulator locked by simlock, built once for an Apple silicon Mac.
lock() {
  if [[ ! -x $LOCK ]]; then
    mkdir -p "$(dirname "$LOCK")"
    xcrun -sdk iphonesimulator clang -arch arm64 -mios-simulator-version-min=18.0 \
      -fobjc-arc "$ROOT/tool/store/simlock.m" -o "$LOCK" -framework Foundation \
      -Wl,-sectcreate,__TEXT,__entitlements,"$ROOT/tool/store/simlock.plist" \
      >/dev/null 2>&1 && codesign -f -s - "$LOCK" >/dev/null 2>&1
  fi
  [[ -x $LOCK ]] && xcrun simctl spawn "$SIM" "$LOCK" >/dev/null 2>&1
}

# shoot <file>: the simulator's screen into <file>. An older capture goes
# first: simctl cannot replace a file git wrote (NSCocoaErrorDomain 513).
shoot() {
  local said
  rm -f "$1"
  said=$(xcrun simctl io "$SIM" screenshot "$1" 2>&1) || { echo "$said" >&2; return 1; }
}

# The lock screen, once it is locked and the rest is under a minute.
lock_shot() {
  local out=$1 left
  if ! lock; then
    mkdir -p "$(dirname "$LOCKED")" && rm -f "$LOCKED"
    echo "$lang: lock the simulator now (its side button), then: touch $LOCKED"
    until [[ -e $LOCKED ]]; do sleep 1; done
    rm -f "$LOCKED"
  fi
  left=$(($(cat "$dir/rest_end") - $(date +%s)))
  ((left > 5)) || { echo "$lang: the rest ran out before the lock" >&2; return 1; }
  # By the clock: one long sleep of a background script can end seconds late.
  until (($(cat "$dir/rest_end") - $(date +%s) <= REST_LEFT)); do sleep 0.2; done
  shoot "$out/lock.png" || return 1
  xcrun simctl shutdown "$SIM"
  # The rest's Live Activity outlives the shutdown: at the next boot iOS
  # would start the app and the activity's renderer for it, and kill both
  # for starting too slowly beside the boot (two crash dialogs on the Mac).
  sqlite3 "${data%%/Containers/*}/Library/sessionkitd/liveactivitiesd.sql" \
    'DELETE FROM Activities' || echo "$lang: the Live Activity stays in the simulator" >&2
}

# capture <lang> <shots>: one launch in capture mode taking <shots>.
capture() {
  local i lang=$1 asked=$2 out=$ROOT/store/screenshots/captures/$1 data name last="" final=${2##*,}
  mkdir -p "$out"
  set_language "$lang" || return 1
  data=$(xcrun simctl get_app_container "$SIM" "$APP_ID" data) || return 1
  [[ -d $data ]] || { echo "$lang: no container of $APP_ID on the simulator" >&2; return 1; }
  dir=$data/Documents/store_capture
  rm -rf "${dir:?}" && mkdir -p "$dir"
  printf '%s\n' "$asked" >"$dir/run.part" && mv "$dir/run.part" "$dir/run"
  xcrun simctl launch --terminate-running-process "$SIM" "$APP_ID" >/dev/null || return 1
  for ((i = 0; i < START * 4; i++)); do
    [[ -e $dir/run ]] || break
    sleep 0.25
  done
  if [[ -e $dir/run ]]; then
    rm -f "$dir/run"
    echo "$lang: the app did not enter capture mode in ${START}s; install a debug build of this branch (--install)" >&2
    return 1
  fi
  while :; do
    name=$(next_request) || { echo "$lang: no request from the app" >&2; return 1; }
    case $name in
      error*) echo "$lang: the app stopped: ${name#error }" >&2; return 1 ;;
      seed)
        # A dropped connection stops the seed; it starts over from its deletes.
        for ((i = 0; i < 3; i++)); do
          "$ROOT/tool/store/prep_user.sh" "$(cat "$dir/uid")" "$lang" && break
        done
        ((i < 3)) || return 1
        ;;
      lock) lock_shot "$out" || return 1 ;;
      *)
        shoot "$out/$name.png" || return 1
        python3 "$ROOT/tool/store/compose.py" --ribbon "$out/$name.png" ||
          { rm -f "$out/$name.png"; return 1; }
        ;;
    esac
    printf '%s\n' "$name" >"$dir/shot.part" && mv "$dir/shot.part" "$dir/shot"
    last=$name
    [[ $name == "$final" ]] && break
  done
  echo "$lang: $asked done"
}

if ((install)); then
  xcrun simctl bootstatus "$SIM" -b >/dev/null
  xcrun simctl install "$SIM" "$ROOT/build/ios/iphonesimulator/Runner.app" || exit 1
fi
failed=()
if [[ -n $shots ]]; then
  for lang in "${langs[@]}"; do capture "$lang" "$shots" || failed+=("$lang"); done
fi
if ((lock)); then
  for lang in "${langs[@]}"; do capture "$lang" lock || failed+=("$lang lock"); done
fi
((${#failed[@]} == 0)) || { echo "Failed: ${failed[*]}" >&2; exit 1; }
