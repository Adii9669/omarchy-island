#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'if [[ -n ${compositor:-} ]]; then kill "$compositor" 2>/dev/null || true; wait "$compositor" || true; fi; rm -rf "$tmp"' EXIT
export HOME="$tmp/home" XDG_RUNTIME_DIR="$tmp" XDG_CONFIG_HOME="$tmp/home/.config"
export OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}" DBUS_SESSION_BUS_ADDRESS=unix:path="$tmp/no-bus"
unset HYPRLAND_INSTANCE_SIGNATURE SWAYSOCK WAYLAND_DISPLAY
mkdir -p "$XDG_CONFIG_HOME/omarchy/plugins" "$tmp/bin"
ln -s "$PWD" "$XDG_CONFIG_HOME/omarchy/plugins/adii9669.island"
ln -s "$OMARCHY_PATH/shell/"{Ui,Commons,services} "$tmp/"
cp tests/bar.qml "$tmp/shell.qml"
mkdir "$tmp/clone"
echo '{"omarchy":{"clonedFrom":"omarchy.media"}}' > "$tmp/clone/manifest.json"
# The stock bar normally calls this to change live compositor rules.
ln -s /usr/bin/true "$tmp/bin/omarchy-bar"
export PATH="$tmp/bin:$PATH"
echo 'output * mode 1280x720' > "$tmp/sway.conf"
WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 sway -c "$tmp/sway.conf" > "$tmp/sway.log" 2>&1 &
compositor=$!
for attempt in {1..100}; do
    for socket in "$tmp"/wayland-*; do
        if [[ -S $socket ]]; then export WAYLAND_DISPLAY="${socket##*/}"; break 2; fi
    done
    sleep 0.05
done
[[ -n ${WAYLAND_DISPLAY:-} ]] || { cat "$tmp/sway.log"; exit 1; }
QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software timeout 10 qs -p "$tmp" 2>&1 | tee "$tmp/log"
grep -q 'ISLAND BAR PASS' "$tmp/log"
