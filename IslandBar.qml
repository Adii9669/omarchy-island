import QtQuick
import Quickshell.Io
import qs.Commons
import "file:///usr/share/omarchy/shell/plugins/bar" as Stock

Stock.Bar {
    id: island

    // Follow the host's detached registry without changing its components.
    property var catalog: null
    onBarWidgetRegistryChanged: {
        if (barWidgetRegistry !== styled) {
            catalog = barWidgetRegistry
            barWidgetRegistry = styled
        }
    }

    readonly property var mediaIds: ["omarchy.media", "adii9669.island", "adii.island"]
    property var mediaClones: []

    // Stock.Bar calls this on every config change. Only edit the display copy.
    function normalizeLayout(layout) {
        const result = Util.normalizeLayout(layout)
        const hasStock = Util.barSections.some(section => result[section].some(entry => entry.id === "omarchy.media"))
        let placed = false
        for (const section of Util.barSections) {
            result[section] = result[section].filter(entry => {
                if (!mediaIds.includes(entry.id) && !mediaClones.includes(entry.id)) return true
                if (placed || (hasStock && entry.id !== "omarchy.media")) return false
                placed = true
                return true
            })
        }
        if (!placed) result.centerEnd.push({id: "omarchy.media"})
        return result
    }

    Component { id: player; BarWidget {} }

    QtObject {
        id: styled
        property var widgets: ({})
        function metadataFor(id) { return widgets[id]?.metadata ?? null }
    }

    Connections {
        target: island.catalog
        function onWidgetsChanged() { island.refreshWidgets() }
    }
    onCatalogChanged: refreshWidgets()
    onLayoutConfigChanged: if (catalog) refreshWidgets()

    // During a live bar switch Omarchy can pass metadata with null components.
    // Reopen only the registered widgets placed in the user's layout.
    property var recovered: Object.create(null)
    function recoverWidget(id, meta) {
        const dir = meta.sourceDir
        if (recovered[id]?.dir === dir) return recovered[id].component

        const record = {dir, component: null}
        recovered[id] = record
        try {
            let name = "manifest.json"
            if (meta.firstParty && dir.endsWith("/bar/widgets")) {
                // Shared directory, e.g. omarchy.active-window → ActiveWindow.manifest.json.
                const parts = id.slice("omarchy.".length).split("-")
                name = parts.map(s => s[0].toUpperCase() + s.slice(1)).join("") + ".manifest.json"
            }
            const manifest = JSON.parse(readFile(dir + "/" + name))
            const path = manifest.entryPoints?.barWidget
            if (manifest.id !== id || typeof path !== "string" || !/^[\w./-]+\.qml$/.test(path) ||
                path.startsWith("/") || path.includes("..")) throw Error("Invalid widget entry point")
            const component = Qt.createComponent(Util.fileUrl(dir + "/" + path), Component.PreferSynchronous, island)
            if (component.status !== Component.Ready) throw Error(component.errorString())
            record.component = component
        } catch (error) {
            console.warn("Island: could not restore", id, error)
        }
        return record.component
    }

    // Registry snapshots arrive one widget at a time. Keep existing instances
    // alive until their original component is removed or reloaded.
    property var cache: Object.create(null)
    function refreshWidgets() {
        const widgets = Object.assign({}, catalog?.widgets)
        for (const section of Util.barSections) {
            for (const {id} of layoutConfig[section] ?? []) {
                const entry = widgets[id]
                const meta = entry?.metadata
                if (!meta?.sourceDir || entry.component?.url || mediaIds.includes(id)) continue
                const component = recoverWidget(id, meta)
                if (component) widgets[id] = {component, metadata: meta}
            }
        }
        const clones = []
        for (const id in cache) {
            if (!widgets[id]?.component || cache[id].original !== widgets[id].component) {
                cache[id].factory?.destroy()
                delete cache[id]
            }
        }
        for (const id in widgets) {
            const entry = widgets[id]
            if (!entry.component || mediaIds.includes(id)) continue
            if (!cache[id]) {
                const record = {original: entry.component, factory: null, media: false}
                try {
                    const meta = entry.metadata
                    if (!meta.firstParty && meta.sourceDir) {
                        const manifest = JSON.parse(readFile(meta.sourceDir + "/manifest.json"))
                        record.media = manifest.omarchy?.clonedFrom === "omarchy.media"
                    }
                    if (!record.media) record.factory = styleWidget(String(entry.component.url))
                } catch (error) {
                    console.warn("Island: using original widget", id, error)
                }
                cache[id] = record
            }
            if (cache[id].media) clones.push(id)
            if (cache[id].factory)
                widgets[id] = {component: cache[id].factory.widget, metadata: entry.metadata}
        }
        for (const id of mediaIds.concat(clones))
            widgets[id] = {component: player, metadata: widgets[id]?.metadata ?? {}}
        styled.widgets = widgets
        if (JSON.stringify(clones) !== JSON.stringify(mediaClones)) {
            mediaClones = clones
            applyBarConfig()
        }
    }

    FileView { id: file; blockAllReads: true }
    function readFile(path) {
        file.path = path
        file.waitForJob()
        const text = file.text()
        if (!file.loaded) throw Error("Could not read " + path)
        return text
    }

    // Compile only registered local widgets, keeping their original URL for
    // relative imports and assets. Clock and weather load a separate Panel.qml.
    function styleWidget(url) {
        if (!url.startsWith("file:///") || !url.endsWith(".qml")) return null
        const source = readFile(decodeURIComponent(url.slice(7)))
        const loader = /^([ \t]*)source:\s*Qt\.resolvedUrl\(["']Panel\.qml["']\)/m
        if (!loader.test(source)) return wrap(source, url, island)

        const panelUrl = url.replace(/[^/]+$/, "Panel.qml")
        const panel = readFile(decodeURIComponent(panelUrl.slice(7)))
        const factory = wrap(source, url, island, loader)
        if (!factory) return null
        try {
            const child = wrap(panel, panelUrl, factory)
            if (!child) {
                factory.destroy()
                return null
            }
            factory.panel = child.widget
            return factory
        } catch (error) {
            factory.destroy()
            throw error
        }
    }

    function wrap(source, url, owner, loader) {
        const start = source.search(/^[\w.]+\s*\{/m)
        if (start < 0) return null
        const original = source.slice(start)
        let body = original
            .replace(/^(\s*)KeyboardPanel(\s*\{)/gm, "$1Island.IslandPanel$2")
            .replace(/^(\s*)PopupCard(\s*\{)/gm, "$1Island.MediaDropdown$2")
        if (loader) body = body.replace(loader, "$1sourceComponent: islandFactory.panel")
        if (body === original) return null
        const directory = JSON.stringify(String(Qt.resolvedUrl(".")))
        const imports = source.slice(0, start) + "\nimport " + directory + " as Island\n"
        return Qt.createQmlObject(imports + `QtObject {
            id: islandFactory
            property Component panel
            property Component widget: ${body}
        }`, owner, url)
    }
}
