#!/bin/sh
# The full suite: rules package, app unit tests and UI tests (on an iPhone simulator).
set -e
cd "$(dirname "$0")/.."
scripts/fast-tests.sh
# The strikeit scheme does not run the package's tests, hence the line above.
# Boot the simulator and wait until it has finished starting. Left to xcodebuild, a slow machine
# can still be starting it when the UI test tries to launch the app, and the launch fails.
simulator=$(xcrun simctl list devices "iOS 27.2" available |
  sed -n 's/^ *iPhone 17 (\([0-9A-F-]*\)).*/\1/p' | head -n 1)
[ -n "$simulator" ] || { echo "all-tests: no iPhone 17 simulator on iOS 27.2" >&2; exit 1; }
xcrun simctl bootstatus "$simulator" -b
xcodebuild test \
  -project strikeit/strikeit.xcodeproj \
  -scheme strikeit \
  -destination "platform=iOS Simulator,id=$simulator" \
  -derivedDataPath build/DerivedData
