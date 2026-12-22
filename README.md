# Omarchy Island

Island gives Omarchy’s bar widgets curved dropdowns that meet the bar edge. It follows your layout, theme, bar position and animation settings. A transparent bar gets floating cards with borders.

## Install

Use the packaged Omarchy shell with support for full bars at `/usr/share/omarchy/shell/plugins/bar`. Review the repository first. [Omarchy shell plugins](https://omarchy.org/manual/shell-plugins/) run with your user permissions.

```sh
omarchy plugin add https://github.com/Adii9669/omarchy-island.git --enable
```

Island should appear immediately on a fresh install. **If the bar stays blank or looks unchanged, run `omarchy restart shell`.** No reboot is needed.

Omarchy selects Island as the bar without asking for a widget position. Island displays a single player in the existing Omarchy media slot. It also recognizes media clones and older Island entries. If there’s no player, Island displays one in `centerEnd` beside the clock during playback. To set a permanent position, place `omarchy.media` using Omarchy’s bar controls.

Start playback in an MPRIS player. Click the widget to open or close it, right-click to play or pause, middle-click for the next track, and scroll to skip tracks. Select a source inside the dropdown to control it.

### Update Island 2.x

Omarchy reloads plugins after an update, but Quickshell can keep the previous bar code in memory. When upgrading from 2.0.0, run both steps to load the fix for the blank bar.

```sh
omarchy plugin update adii9669.island && omarchy restart shell
```

If you already updated, run only `omarchy restart shell`. To return to the built-in bar while keeping your widget layout, run `omarchy bar reset`.

### Upgrade from the music-only version

Disable version 1 before updating so Omarchy removes its old widget entry. If you previously added Island imports to cloned widgets by hand, undo those edits before removing the plugin.

```sh
omarchy plugin disable adii9669.island
omarchy plugin update adii9669.island
omarchy plugin enable adii9669.island
```

## Restore the default bar

Run `omarchy plugin disable adii9669.island` to switch back temporarily, or uninstall directly with the following command.

```sh
omarchy plugin remove adii9669.island
```

Omarchy returns to its built-in bar with your saved widgets, positions and settings. The extra player disappears if you had no media widget. If you used another custom bar, select it again with `omarchy bar use <id>`. Remove any optional Hyprland rules you added manually.

## Widget coverage

Island uses Omarchy’s installed bar and adapts enabled widgets in memory. It leaves the original files and saved layout alone. The clock, weather, network, Bluetooth, audio, power, tray and other standard dropdowns pick up the design automatically.

Compatible plugins that declare `KeyboardPanel` or `PopupCard` directly in their widget or load a sibling `Panel.qml` can use the same styling. Widgets without dropdowns, separate windows such as Clipboard Hub, and custom menus keep their own appearance. If a widget cannot be adapted, Island keeps its original component. These panels adapt Omarchy’s [MIT-licensed shell UI](https://github.com/basecamp/omarchy/tree/master/shell/Ui).

## Glassy bars

For compositor blur on Lua-based Hyprland, add this optional block after the Omarchy toggles in `~/.config/hypr/hyprland.lua` and run `hyprctl reload`. Without these rules, glass mode uses a translucent tint and busy backgrounds can reduce contrast.

```lua
hl.layer_rule({ match = { namespace = "^adii9669-island(-desktop)?$" }, no_anim = true })
if package.searchpath("bar-glassy", package.path) then
  hl.layer_rule({ match = { namespace = "^adii9669-island-desktop$" },
    blur = true, xray = true, ignore_alpha = 0.3 })
  hl.layer_rule({ match = { namespace = "^adii9669-island$" },
    blur = true, xray = false, ignore_alpha = 0.15, dim_around = false })
end
```

The backdrop is chosen on opening. Reopen the dropdown after changing workspaces. A faint seam may remain where the compositor blurs two separate surfaces.

## Privacy and testing

Island reads local widget code and MPRIS metadata. Track titles are visible during screen sharing. Island adds no network requests or playback history. Existing widgets keep their own behavior and permissions.

Run `bash tests/check.sh` to validate the manifest, parse QML, check markup-shaped metadata and cycle the player 1,000 times with 40 simulated sources. The player considers up to 32 sources and limits each field to 256 UTF-16 units.

Run `bash tests/bar.sh` with Sway installed to test the real Omarchy registry and bar on a temporary headless display. It checks player placement, duplicates, media clones, standard widget components, calendar toggling and restoration. It does not test Hyprland blur, input focus or live audio.
