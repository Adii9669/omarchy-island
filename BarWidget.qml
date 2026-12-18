import "Metadata.js" as Metadata
import QtQuick
import Quickshell.Services.Mpris
import qs.Ui
import qs.Commons
import qs.Commons as Commons

BarWidget {
    id: root
    moduleName: "adii9669.island"
    // Bound work per monitor even when many MPRIS services register.
    readonly property var sessions: Mpris.players.values.slice(0, 32).filter(p => p && (p.isPlaying || p.trackTitle || p.trackArtist || p.canPlay))
    property var chosen: null
    readonly property var player: (chosen && sessions.includes(chosen)) ? chosen : sessions.find(p => p.isPlaying) || sessions[0] || null
    readonly property string title: Metadata.clean(player?.trackTitle || player?.identity || "")
    readonly property string artist: Metadata.clean(player?.trackArtist || "")
    readonly property color ink: Commons.Color.popups.text
    readonly property color surface: Commons.Color.popups.background
    property bool popupOpen: false
    function close() {
        popupOpen = false;
    }
    onPlayerChanged: if (!player)
        close()
    function toggle(p) {
        if (!p)
            return;
        if (p.canTogglePlaying)
            p.togglePlaying();
        else if (p.isPlaying && p.canPause)
            p.pause();
        else if (!p.isPlaying && p.canPlay)
            p.play();
    }
    function playable(p) {
        return !!p && !!(p.canTogglePlaying || (p.isPlaying ? p.canPause : p.canPlay));
    }
    visible: !!player
    implicitWidth: player ? button.implicitWidth : 0
    implicitHeight: barSize
    WidgetButton {
        id: button
        anchors.fill: parent
        bar: root.bar
        text: (root.player?.isPlaying ? "󰏤" : "󰐊") + (root.vertical ? "" : "  " + (root.title.length > 21 ? root.title.slice(0, 20) + "…" : root.title))
        tooltipText: [root.title, root.artist].filter(Boolean).join("  ·  ")
        onWheelMoved: function (delta) {
            if (delta > 0 && root.player?.canGoPrevious)
                root.player.previous();
            else if (delta < 0 && root.player?.canGoNext)
                root.player.next();
        }
        onPressed: function (b) {
            if (b === Qt.RightButton)
                root.toggle(root.player);
            else if (b === Qt.MiddleButton) {
                if (root.player?.canGoNext)
                    root.player.next();
            } else
                root.popupOpen = !root.popupOpen;
        }
    }
    component LabelText: Text {
        color: root.ink
        textFormat: Text.PlainText
        font.pixelSize: Style.font.body
        elide: Text.ElideRight
    }
    component KeyButton: Rectangle {
        property string caption
        property bool lit: false
        signal tapped
        required property string description
        Accessible.role: Accessible.Button
        Accessible.name: description
        Accessible.onPressAction: if (enabled) tapped()
        width: Style.space(38)
        height: Style.space(36)
        radius: height / 2
        color: lit ? root.ink : Qt.alpha(root.ink, hit.containsMouse ? 0.24 : 0.1)
        opacity: enabled ? 1 : 0.3
        scale: hit.pressed ? 0.91 : 1
        LabelText {
            anchors.centerIn: parent
            text: parent.caption
            color: parent.lit ? root.surface : root.ink
            font.pixelSize: parent.width > Style.space(80) ? Style.font.bodySmall : Style.font.iconLarge
        }
        MouseArea {
            id: hit
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.tapped()
        }
    }
    MediaDropdown {
        id: popup
        anchorItem: root
        owner: root
        bar: root.bar
        open: root.popupOpen
        onVisibleChanged: if (!visible) {
            root.chosen = null;
        }
        padding: Style.space(6)
        contentWidth: fittedContentWidth(Style.space(414))
        contentHeight: fittedContentHeight(sheet.implicitHeight)
        Flickable {
            anchors.fill: parent
            clip: true
            contentHeight: sheet.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: sheet
                width: parent.width
                spacing: Style.space(6)
                Rectangle {
                    width: parent.width
                    height: Style.space(190)
                    radius: Style.space(22)
                    color: Qt.alpha(root.ink, 0.05)
                    Row {
                        x: Style.space(16)
                        y: x
                        spacing: x
                        width: parent.width - 2 * x
                        Rectangle {
                            width: Style.space(104)
                            height: width
                            radius: Style.space(12)
                            color: Qt.alpha(root.ink, 0.13)
                            LabelText {
                                anchors.centerIn: parent
                                text: "󰝚"
                                font.pixelSize: Style.font.displayLarge
                            }
                        }
                        Column {
                            width: parent.width - Style.space(120)
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Style.space(4)
                            LabelText {
                                width: parent.width
                                text: Metadata.clean(root.player?.identity || "")
                                font.pixelSize: Style.font.caption
                            }
                            LabelText {
                                width: parent.width
                                text: root.title
                                font.bold: true
                                font.pixelSize: Style.font.subtitle
                            }
                            LabelText {
                                width: parent.width
                                text: root.artist
                                visible: !!text
                            }
                            LabelText {
                                width: parent.width
                                text: Metadata.clean(root.player?.trackAlbum || "")
                                font.pixelSize: Style.font.bodySmall
                                visible: !!text
                            }
                        }
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: Style.space(137)
                        spacing: Style.space(9)
                        LayoutMirroring.enabled: false
                        KeyButton {
                            description: "Shuffle"
                            caption: "󰒝"
                            enabled: !!root.player?.shuffleSupported
                            lit: !!root.player?.shuffle
                            onTapped: root.player.shuffle = !root.player.shuffle
                        }
                        KeyButton {
                            description: I18n.t("media.previous")
                            caption: "󰒮"
                            enabled: !!root.player?.canGoPrevious
                            onTapped: root.player.previous()
                        }
                        KeyButton {
                            description: I18n.t(root.player?.isPlaying ? "media.pause" : "media.play")
                            caption: root.player?.isPlaying ? "󰏤" : "󰐊"
                            width: Style.space(56)
                            lit: true
                            enabled: root.playable(root.player)
                            onTapped: root.toggle(root.player)
                        }
                        KeyButton {
                            description: I18n.t("media.next")
                            caption: "󰒭"
                            enabled: !!root.player?.canGoNext
                            onTapped: root.player.next()
                        }
                    }
                }
                LabelText {
                    leftPadding: Style.space(10)
                    text: I18n.t("audio.sources")
                    font.bold: true
                }
                Repeater {
                    model: popup.visible ? root.sessions : []
                    delegate: Rectangle {
                        required property var modelData
                        width: sheet.width
                        height: Style.space(54)
                        radius: Style.space(14)
                        color: Qt.alpha(root.ink, modelData === root.player ? 0.14 : 0.05)
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.chosen = modelData
                        }
                        Column {
                            x: Style.space(14)
                            width: parent.width - Style.space(74)
                            anchors.verticalCenter: parent.verticalCenter
                            LabelText {
                                width: parent.width
                                text: Metadata.clean(modelData?.identity || "")
                                font.pixelSize: Style.font.caption
                            }
                            LabelText {
                                width: parent.width
                                text: Metadata.clean(modelData?.trackTitle || modelData?.trackArtist || "♫")
                            }
                        }
                        KeyButton {
                            anchors.right: parent.right
                            anchors.rightMargin: Style.space(10)
                            anchors.verticalCenter: parent.verticalCenter
                            description: I18n.t(modelData?.isPlaying ? "media.pause" : "media.play")
                            caption: modelData?.isPlaying ? "󰏤" : "󰐊"
                            enabled: root.playable(modelData)
                            onTapped: {
                                root.chosen = modelData;
                                root.toggle(modelData);
                            }
                        }
                    }
                }
            }
        }
    }
}
