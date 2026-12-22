import QtQuick
import Quickshell
import qs.Commons
import "services"

ShellRoot {
    id: test
    property var config: ({bar: {layout: Util.normalizeLayout({
        center: [{id: "omarchy.clock", format: "HH:mm"}],
        right: ["omarchy.tray", "omarchy.audio", "omarchy.media"]
    })}, plugins: []})
    property string before
    property var bar
    readonly property string plugin: "adii9669.island"
    PluginBarWidgetRegistryApi { id: registry }
    Item { id: stage }

    PluginRegistry {
        id: plugins
        firstPartyDir: Quickshell.env("OMARCHY_PATH") + "/shell/plugins"
        shellConfigProvider: () => test.config
        shellConfigMutator: edit => edit(test.config)
        onScanFinished: if (!test.bar) test.start()
    }

    function load(id, kind) {
        const component = Qt.createComponent(plugins.entryPointUrl(plugins.installedPlugins[id], kind))
        if (component.status !== Component.Ready) throw Error(id + ": " + component.errorString())
        return component
    }

    function start() {
        before = JSON.stringify(config)
        plugins.setEnabled(plugin, true)
        if (config.bar.id !== plugin) throw Error("Island did not replace the bar")
        bar = load(plugin, "bar").createObject(stage)
        // A live switch can deliver a populated registry before the layout,
        // with only metadata left from widgets on the outgoing bar.
        const snapshot = {}
        for (const id of ["omarchy.clock", "omarchy.audio", "omarchy.tray", "omarchy.power"]) {
            const dir = plugins.installedPlugins[id].__sourceDir
            snapshot[id] = {component: null, metadata: {firstParty: true, sourceDir: dir}}
        }
        registry.widgets = snapshot
        bar.barWidgetRegistry = registry
        bar.barConfig = config.bar
        Qt.callLater(checkSwitch)
    }

    function checkSwitch() {
        if (!bar.moduleWidgets("omarchy.clock")[0]?.displayText || !bar.widgetSpans())
            throw Error("Blank bar after switching from the stock bar")
        if (!String(bar.moduleWidgets("omarchy.tray")[0].data).includes("MediaDropdown") ||
            !String(bar.moduleWidgets("omarchy.audio")[0].data).includes("IslandPanel"))
            throw Error("Missing Island style after recovery")
        if (bar.barWidgetRegistry.widgets["omarchy.power"].component || registry.widgets["omarchy.clock"].component)
            throw Error("Loaded an unplaced widget or modified the host registry")
        const widgets = {}
        const names = ["agents", "audio", "bluetooth", "camera", "clock", "dropbox", "elsewhen",
                       "monitor", "mv7plus", "network", "power", "tailscale", "tray", "weather"]
        for (const name of names.concat(["media", "spacer"])) {
            const id = "omarchy." + name
            widgets[id] = {component: load(id, "barWidget"), metadata: {firstParty: true}}
        }
        registry.widgets = widgets
        const styled = bar.barWidgetRegistry.widgets
        for (const id in widgets) {
            const changed = styled[id].component !== widgets[id].component
            if (changed === (id === "omarchy.spacer")) throw Error("Wrong style for " + id)
        }
        registry.widgets = Object.assign({}, widgets, {"local.media": {component: widgets["omarchy.media"].component,
            metadata: {firstParty: false, sourceDir: Quickshell.env("XDG_RUNTIME_DIR") + "/clone"}}})
        const clone = bar.normalizeLayout({right: ["local.media"]})
        if (clone.centerEnd.length || bar.barWidgetRegistry.widgets["local.media"].component !== styled["omarchy.media"].component)
            throw Error("Cloned player duplicated")
        registry.widgets = widgets
        const fresh = bar.normalizeLayout({center: ["omarchy.clock"]})
        if (fresh.centerEnd.length !== 1 || fresh.centerEnd[0].id !== "omarchy.media") throw Error("No default player")
        const duplicates = bar.normalizeLayout({left: ["omarchy.media"], right: ["adii9669.island", "omarchy.media", "omarchy.audio"]})
        if (duplicates.left.length !== 1 || duplicates.right.length !== 1 || duplicates.right[0].id !== "omarchy.audio")
            throw Error("Duplicate player")
        Qt.callLater(verify)
    }

    function verify() {
        const original = bar.moduleWidgets("omarchy.audio")[0]
        registry.widgets = Object.assign({}, registry.widgets)
        if (bar.moduleWidgets("omarchy.audio")[0] !== original) throw Error("Unchanged widget was rebuilt")
        if (bar.layoutConfig.right[2].id !== "omarchy.media" || bar.layoutConfig.centerEnd.length ||
            bar.moduleWidgets("omarchy.media").length !== 1) throw Error("Player moved or duplicated")
        if (!String(bar.moduleWidgets("omarchy.tray")[0].data).includes("MediaDropdown") ||
            !String(bar.moduleWidgets("omarchy.audio")[0].data).includes("IslandPanel")) throw Error("Missing Island dropdown")
        if (!bar.summonBarWidget("omarchy.clock") || !bar.isBarWidgetOpen("omarchy.clock")) throw Error("Calendar failed")
        bar.hideBarWidget("omarchy.clock")
        plugins.setEnabled(plugin, false)
        if (JSON.stringify(config) !== before) throw Error("Original layout or settings changed")
        bar.destroy()
        Qt.callLater(() => {
            const stock = load("omarchy.audio", "barWidget").createObject(stage)
            if (!String(stock.data).includes("KeyboardPanel")) throw Error("Stock panel was replaced")
            console.log("ISLAND BAR PASS")
            Qt.quit()
        })
    }
}
