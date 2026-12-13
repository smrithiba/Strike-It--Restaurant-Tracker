#!/bin/sh
# The full suite: rules package, app unit tests and UI tests (on an iPhone simulator).
set -e
cd "$(dirname "$0")/.."
scripts/fast-tests.sh
# The strikeit scheme does not run the package's tests, hence the line above.
xcodebuild test \
  -project strikeit/strikeit.xcodeproj \
  -scheme strikeit \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.2" \
  -derivedDataPath build/DerivedData
