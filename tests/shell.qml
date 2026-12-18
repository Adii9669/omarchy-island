import QtQuick
import Quickshell
import qs.Ui
import "Metadata.js" as Metadata

ShellRoot {
    id: test
    Window { id: stage; visible: true; width: 640; height: 480 }
    property var widget
    property int cycles: 0
    function run() {
        for (let i = 0; i < 10; ++i) {
            widget.popupOpen = true
            if (widget.rowCount !== 32) throw Error("Unexpected source count " + widget.rowCount)
            widget.close()
            if (widget.rowCount !== 0) throw Error("Rows retained after closing")
        }
        cycles += 10
        if (cycles % 100 === 0) {
            gc()
            console.log("CYCLES", cycles, Quickshell.processId)
        }
        if (cycles < 1000) Qt.callLater(run)
        else {
            console.log("ISLAND PASS")
            Qt.callLater(Qt.quit)
        }
    }
    Component.onCompleted: {
        for (const file of ["BarWidget", "MediaDropdown"]) {
            const component = Qt.createComponent(file + ".qml")
            if (component.status !== Component.Ready)
                throw Error(component.errorString())
        }
        const text = Metadata.clean('<img src="https://example.invalid">\u202e' + "a".repeat(512))
        if (/[<>\u202e]/.test(text) || text.length > 256 || Metadata.clean(null) || Metadata.clean("A & B") !== "A & B")
            throw Error("Metadata regression")
        widget = Qt.createComponent("BarWidget.qml").createObject(stage.contentItem)
        widget.mockPlayers = Array.from({length: 40}, (_, i) => ({
            trackTitle: "<img>" + i, trackArtist: "<b>A</b>", isPlaying: true, canPlay: true
        }))
        if (widget.title.includes("<") || widget.artist.includes("<"))
            throw Error("Unsafe button or tooltip")
        Qt.callLater(run)
    }
}
