#!/bin/bash
# SIM=<udid> tool/store/capture.sh [--install] [--shots <a,b,...>] <lang>... | all
#
# Unattended store captures on the iPhone 17 simulator with the debug build
# (flutter build ios --simulator --debug; --install installs it, keeping the
# app's data). Per language: the simulator's language (a reboot when it
# changes), the app launched with GW_STORE_CAPTURE (lib/app/store_capture/),
# the demo seed when the app asks (prep_user.sh, for the app's guest), then a
# screenshot per shot into store/screenshots/captures/<lang>/<shot>.png.
# --shots takes the names of SHOTS below; all of them by default.
#
# One guest serves every language: the first run starts it, later ones
# reseed it. The lock screen is captured last: Device > Lock in the Simulator
# app (cmd-L), which needs this terminal allowed to control the computer
# (System Settings > Privacy & Security > Accessibility). The first lock
# after an install asks to allow the app's Live Activities, once.
set -uo pipefail

SIM=${SIM:?set SIM to the simulator UDID (LOCAL.md)}
APP_ID=com.getworkout.app
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
# Shot's order and file names in lib/app/store_capture/store_capture.dart.
SHOTS="plan today progress volume strength exercise_bench exercises_chest programs lock"
ALL_LANGS="en tr es de fr pt it ja ko zh-Hant pl nl ar he id vi th sv da nb cs ro uk hu zh-Hans ru ca hr sk el fi hi ms"
# lockSettle in store_capture.dart: the app times the rest to it.
LOCK_SETTLE=6
# Seconds to wait for the app's next request: a debug start, or a seed.
WAIT=300

usage() { sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }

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
final=""
for shot in $SHOTS; do
  [[ $wanted == all || ,$wanted, == *,$shot,* ]] && final=$shot
done
[[ -n $final ]] || { echo "No known shot in $wanted" >&2; exit 2; }

simulator() {
  osascript -e 'tell application "Simulator" to activate' -e 'delay 0.5' \
    -e "tell application \"System Events\" to keystroke \"$1\" using $2"
}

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

capture() {
  local lang=$1 out=$ROOT/store/screenshots/captures/$1 data name last=""
  mkdir -p "$out"
  set_language "$lang" || return 1
  data=$(xcrun simctl get_app_container "$SIM" "$APP_ID" data) || return 1
  dir=$data/Documents/store_capture
  rm -rf "$dir" && mkdir -p "$dir"
  SIMCTL_CHILD_GW_STORE_CAPTURE=$wanted xcrun simctl launch \
    --terminate-running-process "$SIM" "$APP_ID" >/dev/null || return 1
  while :; do
    name=$(next_request) || { echo "$lang: no request from the app" >&2; return 1; }
    case $name in
      error*) echo "$lang: the app stopped: ${name#error }" >&2; return 1 ;;
      seed) "$ROOT/tool/store/prep_user.sh" "$(cat "$dir/uid")" || return 1 ;;
      lock)
        simulator l 'command down' || return 1
        sleep "$LOCK_SETTLE"
        xcrun simctl io "$SIM" screenshot "$out/lock.png" >/dev/null 2>&1 || return 1
        simulator h '{command down, shift down}' ;;
      *) xcrun simctl io "$SIM" screenshot "$out/$name.png" >/dev/null 2>&1 || return 1 ;;
    esac
    printf '%s\n' "$name" >"$dir/shot.part" && mv "$dir/shot.part" "$dir/shot"
    last=$name
    [[ $name == "$final" ]] && break
  done
  echo "$lang: done"
}

if ((install)); then
  xcrun simctl bootstatus "$SIM" -b >/dev/null
  xcrun simctl install "$SIM" "$ROOT/build/ios/iphonesimulator/Runner.app" || exit 1
fi
failed=()
for lang in "${langs[@]}"; do
  capture "$lang" || failed+=("$lang")
done
((${#failed[@]} == 0)) || { echo "Failed: ${failed[*]}" >&2; exit 1; }
