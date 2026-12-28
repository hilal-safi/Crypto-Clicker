#!/bin/bash
# Opens each tab of the built app in a simulator with the sample game and takes a screenshot,
# failing if the app isn't running a few seconds later.
set -euo pipefail
cd "$(dirname "$0")/../.."
app=$(find build/Build/Products -maxdepth 2 -name "Crypto Clicker.app" -path "*iphonesimulator*" | head -1)
bundle=Hilal-Safi.Crypto-Clicker
device=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
phones = [d for runtime in sorted(devices) if "iOS-26" in runtime for d in devices[runtime] if d["name"].startswith("iPhone")]
pro = [d for d in phones if d["name"].endswith("Pro")]
print((pro or phones)[-1]["udid"])')
xcrun simctl boot "$device"
xcrun simctl bootstatus "$device" -b > /dev/null
xcrun simctl status_bar "$device" override --time 9:41 --batteryState charged --batteryLevel 100
xcrun simctl install "$device" "$app"
data=$(xcrun simctl get_app_container "$device" "$bundle" data)
mkdir -p screenshots "$data/Library/Application Support/CryptoClicker"

for tab in mine shop arcade trophies settings; do
  # The sample game, last played just now, so the welcome-back screen stays away.
  python3 .github/app-check/sample.py .github/app-check/game.json "$data/Library/Application Support/CryptoClicker/game.json"
  xcrun simctl launch "$device" "$bundle" -openTab "$tab" > /dev/null
  sleep 8
  xcrun simctl io "$device" screenshot "screenshots/$tab.png"
  running=$(xcrun simctl spawn "$device" launchctl list)
  if [[ "$running" != *"$bundle"* ]]; then
    echo "::error::The app stopped running on the $tab tab"
    exit 1
  fi
  xcrun simctl terminate "$device" "$bundle"
done
