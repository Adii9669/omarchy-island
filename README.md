# Omarchy Island

A media widget for Omarchy with a dropdown that opens from the nearest bar edge. The curved corners join the panel to a solid or glassy bar. A transparent bar gets a separate themed card with a border. Motion follows the shell animation setting.

## Install

Review the repository first. [Omarchy shell plugins](https://omarchy.org/manual/shell-plugins/) run inside your desktop shell with your user permissions.

```sh
omarchy plugin add https://github.com/Adii9669/omarchy-island.git --enable
```

Start playback in an MPRIS player to reveal the widget. Click to open or close, right-click to play or pause, middle-click for the next track, and scroll to skip tracks. Select a source inside the dropdown to control it. The widget hides when there are no eligible players.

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

## Using the design in another widget

Installation adds one media widget. Other widgets own their own panels. For example, run `omarchy plugin clone omarchy.network` to switch Wi-Fi to an editable local copy. In that copy's Panel.qml add this import alongside the others.

```qml
import "../adii9669.island" as Island
```

Change the opening `KeyboardPanel {` to `Island.IslandPanel {` and retain its contents. For compatible pointer-driven PopupCard instances use `Island.MediaDropdown {`. Custom windows such as Clipboard Hub need their own integration. Keep the island folder installed while any copies import it. These components adapt Omarchy's [MIT-licensed shell UI](https://github.com/basecamp/omarchy/tree/master/shell/Ui).

To uninstall, first undo any dependent widget imports and remove the optional layer rules. Then run `omarchy plugin remove adii9669.island`.

## Privacy and testing

The widget reads local MPRIS metadata and sends playback commands. Titles are visible on the bar and during screen sharing. It does not fetch lyrics, load artwork URLs, read clipboard history, persist tracks, launch commands or edit configuration. The optional keyboard panel requests keyboard focus when opened. Only use it with trusted widgets.

Run `bash tests/check.sh` from the repository on Omarchy. It validates the manifest, parses the QML, checks markup-shaped metadata, and cycles the media list 1,000 times with 40 simulated players. At most 32 services are considered. Each displayed field is limited to 256 UTF-16 units. The test asserts zero rows after each close and reports the whole test process's resident memory every 100 cycles.

The test uses temporary copies, a simulated layer window, zero animation duration and periodic garbage collection. It does not measure graphics memory, compositor behavior or the optional keyboard panel. Before publishing, check all four bar edges, focus dismissal, rapid reopening, player removal, and contrast over both windows and wallpaper on a real desktop.
