#!/bin/sh
# Fast tests, run on the Mac before every commit: the StrikeItRules package only.
# The app's unit tests need a simulator and take far longer, so they run in the full suite.
set -e
cd "$(dirname "$0")/.."
# Git sets these while running a hook; the build tools must not inherit them.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX
swift test --package-path strikeit/StrikeItRules
