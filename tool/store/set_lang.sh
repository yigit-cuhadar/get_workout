#!/bin/bash
# SIM=<udid> set_lang.sh <lang> <locale>: device language, reboot, clean status bar, fresh app install.
set -e
D=${SIM:?set SIM to the simulator UDID (LOCAL.md)}
APP=$(cd "$(dirname "$0")/../.." && pwd)/build/ios/iphonesimulator/Runner.app
xcrun simctl uninstall $D com.getworkout.app 2>/dev/null || true
xcrun simctl keychain $D reset
xcrun simctl spawn $D defaults write -g AppleLanguages -array "$1"
xcrun simctl spawn $D defaults write -g AppleLocale -string "$2"
xcrun simctl shutdown $D
xcrun simctl boot $D
xcrun simctl bootstatus $D >/dev/null
xcrun simctl status_bar $D override --time 9:41 --batteryState charged --batteryLevel 100 --cellularMode active --cellularBars 4 --wifiBars 3
xcrun simctl install $D "$APP"
xcrun simctl spawn $D defaults read -g AppleLanguages | tr -d '\n '; echo
