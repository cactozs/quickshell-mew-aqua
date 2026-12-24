#!/usr/bin/env bash
# Run the QML unit tests (tests/tst_*.qml) with qmltestrunner.
#
#   ./tests/run.sh            # all tests
#   ./tests/run.sh tst_theme  # one file
set -euo pipefail

cd "$(dirname "$0")/.."

find_runner() {
    if command -v qmltestrunner >/dev/null 2>&1; then command -v qmltestrunner; return; fi
    if [ -x /usr/lib/qt6/bin/qmltestrunner ]; then echo /usr/lib/qt6/bin/qmltestrunner; return; fi
    ls -d /nix/store/*-qtdeclarative-*/bin/qmltestrunner 2>/dev/null | sort -V | tail -n 1 || true
}

runner=$(find_runner)
if [ -z "$runner" ]; then
    echo "qmltestrunner not found. Install qt6-declarative or run:" >&2
    echo "  nix shell nixpkgs#qt6.qtdeclarative -c ./tests/run.sh" >&2
    exit 1
fi

# Only QtQuick/QtTest are needed: the tested files avoid the Quickshell plugin.
prefix=$(cd "$(dirname "$runner")/.." && pwd)
export QML_IMPORT_PATH="$prefix/lib/qt-6/qml${QML_IMPORT_PATH:+:$QML_IMPORT_PATH}"

# Without a compositor to talk to, qmltestrunner aborts on startup (exit 134,
# as CI found). The tests are pure maths, so the offscreen platform is enough.
export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-offscreen}"

if [ "$#" -gt 0 ]; then
    "$runner" -input "tests/$1.qml"
else
    "$runner" -input tests
fi
