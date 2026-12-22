#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
omarchy plugin validate "$PWD"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/tests"
cp BarWidget.qml MediaDropdown.qml Metadata.js "$tmp/tests/"
cp tests/shell.qml "$tmp/tests/"
ln -s "${OMARCHY_PATH:-/usr/share/omarchy}/shell/"{Ui,Commons,services} "$tmp/tests/"
cp tests/WindowStub.qml "$tmp/tests/"
sed -i -e "s/^PanelWindow {/WindowStub {/" -e "/^    anchors {/,/^    }/d" -e "/^    margins {/,/^    }/d" -e "/^    HyprlandFocusGrab {/,/^    }/d" -e "/^    WlrLayershell/d" "$tmp/tests/MediaDropdown.qml"
sed -i -e "/id: root/a\    property var mockPlayers: []" -e "s/Mpris.players.values/mockPlayers/" "$tmp/tests/BarWidget.qml"
sed -i "/id: root/a\    readonly property int rowCount: sources.count" "$tmp/tests/BarWidget.qml"
sed -i "/Repeater {/a\                    id: sources" "$tmp/tests/BarWidget.qml"
sed -i "s/duration: Style.duration(.*)/duration: 0/" "$tmp/tests/MediaDropdown.qml"
PATH="$PATH:/usr/lib/qt6/bin"
for file in *.qml; do qmlformat "$file" >/dev/null; done
XDG_RUNTIME_DIR="$tmp" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software timeout 20 qs -p "$tmp/tests" 2>&1 | tee "$tmp/log" | while read -r line; do
  echo "$line"
  if [[ $line =~ CYCLES[[:space:]][0-9]+[[:space:]]([0-9]+)$ ]]; then grep VmRSS "/proc/${BASH_REMATCH[1]}/status" || true; fi
done
grep -q "ISLAND PASS" "$tmp/log"
