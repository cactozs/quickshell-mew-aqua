#!/usr/bin/env bash
# Run qmllint over every tracked QML file with the Qt and Quickshell type
# information it needs. Warnings are listed and counted; only syntax errors
# make the run fail (same rule as CI).
#
#   ./lint.sh                # whole config
#   ./lint.sh modules/bar    # one folder or file
set -euo pipefail

cd "$(dirname "$0")"

find_tool() {
    if [ -n "${QMLLINT:-}" ]; then echo "$QMLLINT"; return; fi
    if command -v qmllint >/dev/null 2>&1; then command -v qmllint; return; fi
    if [ -x /usr/lib/qt6/bin/qmllint ]; then echo /usr/lib/qt6/bin/qmllint; return; fi
    ls -d /nix/store/*-qtdeclarative-*/bin/qmllint 2>/dev/null | sort -V | tail -n 1 || true
}

qmllint=$(find_tool)
if [ -z "$qmllint" ]; then
    echo "qmllint not found. Install qt6-declarative or run:" >&2
    echo "  nix shell nixpkgs#qt6.qtdeclarative -c ./lint.sh" >&2
    exit 1
fi

# Type information: QtQuick itself and the Quickshell modules. Without these
# every property of every Qt type reads as an unknown member.
args=()
prefix=$(cd "$(dirname "$qmllint")/.." && pwd)
for dir in "$prefix/lib/qt-6/qml" "$prefix/lib/qml" /usr/lib/qt6/qml; do
    [ -d "$dir" ] && args+=(-I "$dir")
done
for dir in "$(ls -td /nix/store/*-quickshell-*/lib/qt-6/qml 2>/dev/null | head -n 1)" \
        /usr/lib/qt6/qml; do
    [ -n "$dir" ] && [ -d "$dir/Quickshell" ] && args+=(-I "$dir")
done

if [ "$#" -gt 0 ]; then
    files=("$@")
else
    mapfile -t files < <(git ls-files '*.qml' 2>/dev/null || find . -name '*.qml' -not -path './.git/*')
fi

log=$(mktemp)
trap 'rm -f "$log"' EXIT

"$qmllint" "${args[@]}" "${files[@]}" 2>&1 | tee "$log" || {
    echo "qmllint reported errors (see above)" >&2
    exit 1
}

echo "ok: ${#files[@]} QML files parse"
echo "warnings: $(grep -c '^Warning:' "$log" || true)"
grep '^Warning:' "$log" | sed 's/.*\[\([a-z-]*\)\]$/\1/' | sort | uniq -c | sort -rn || true
