#!/bin/sh
# The full suite: rules package, app unit tests and UI tests (on an iPhone simulator).
# The app is built only if build/ doesn't already hold a build of the current sources.
# `scripts/all-tests.sh build` just builds, if needed.
set -e
cd "$(dirname "$0")/.."
[ "$1" = build ] || scripts/fast-tests.sh
# The strikeit scheme does not run the package's tests, hence the line above.
# Two builders work at once, so the second copy of the repo has a simulator of its own
# (design.md D8). The first copy and GitHub use the iPhone 17.
if [ "$(basename "$PWD")" = strike-it-b ]; then name="StrikeIt B"; else name="iPhone 17"; fi
find_simulator() {
  xcrun simctl list devices "iOS 27.2" available |
    sed -n "s/^ *$name (\([0-9A-F-]*\)).*/\1/p" | head -n 1
}
simulator=$(find_simulator)
if [ -z "$simulator" ] && [ "$name" = "StrikeIt B" ]; then
  echo "all-tests: creating the $name simulator"
  xcrun simctl create "$name" "iPhone 17" com.apple.CoreSimulator.SimRuntime.iOS-27-2 >/dev/null
  simulator=$(find_simulator)
fi
[ -n "$simulator" ] || { echo "all-tests: no $name simulator on iOS 27.2" >&2; exit 1; }

# A build is stamped with a hash of the Xcode version and every file under strikeit/, so any
# change, a new test included, builds again.
products=build/DerivedData/Build/Products
stamp=$products/sources.sha
sources=$({ xcodebuild -version
  git ls-files -z --cached --others --exclude-standard strikeit | xargs -0 shasum; } | shasum)
if [ "$(cat "$stamp" 2>/dev/null)" != "$sources" ]; then
  rm -f "$stamp" "$products"/*.xctestrun
  xcodebuild build-for-testing \
    -project strikeit/strikeit.xcodeproj \
    -scheme strikeit \
    -destination "platform=iOS Simulator,id=$simulator" \
    -derivedDataPath build/DerivedData
  echo "$sources" > "$stamp"
else
  echo "all-tests: using the existing build"
fi
[ "$1" != build ] || exit 0

# Boot the simulator and wait until it has finished starting. Left to xcodebuild, a slow machine
# can still be starting it when the UI test tries to launch the app, and the launch fails.
xcrun simctl bootstatus "$simulator" -b
xcodebuild test-without-building \
  -xctestrun "$products"/*.xctestrun \
  -destination "platform=iOS Simulator,id=$simulator"
