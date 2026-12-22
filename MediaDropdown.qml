import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

PanelWindow {
    id: root

    required property Item anchorItem
    required property QtObject bar
    property var owner: null
    property int margin: floating ? Style.gapsOut : 0
    property int padding: Style.spacing.popupPadding
    property int contentWidth: Style.space(280)
    property int contentHeight: Style.space(200)
    property color borderColor: Commons.Color.popups.border
    property var borderSpec: floating ? Border.localOrSurfaceSpec("popups", "border", borderColor, Commons.Color.popups.border, Math.max(1, Style.space(2))) : Border.none()
    property bool open: false
    property bool centerOnBar: false
    // "click" — uses HyprlandFocusGrab so clicking outside dismisses the popup.
    // "hover" — passive overlay; the owning widget controls open via hover.
    property string triggerMode: "click"

    readonly property var coordinatorKey: owner || root
    readonly property var anchorWindow: anchorItem ? anchorItem.QsWindow.window : null
    readonly property var popupScreen: anchorWindow ? anchorWindow.screen : null
    readonly property bool containsMouse: cardHover.hovered
    readonly property real screenW: popupScreen ? popupScreen.width : 0
    readonly property real screenH: popupScreen ? popupScreen.height : 0
    readonly property string edge: bar?.position ?? "top"
    readonly property bool sideBar: edge === "left" || edge === "right"
    readonly property real barThickness: !anchorWindow ? 0 : sideBar ? anchorWindow.width : anchorWindow.height
    readonly property real availableCardWidth: screenW > 0 ? Math.max(120, screenW - (sideBar ? barThickness : 2 * shoulder) - margin * 2) : 0
    readonly property real availableCardHeight: screenH > 0 ? Math.max(120, screenH - (sideBar ? 2 * shoulder : barThickness) - margin * 2) : 0
    readonly property real verticalContentInset: padding * 2 + Border.top(borderSpec) + Border.bottom(borderSpec)

    function fittedContentWidth(width, cap) {
        var desired = Math.max(1, Number(width) || 1);
        var maxWidth = root.availableCardWidth > 0 ? root.availableCardWidth : desired;
        if (cap !== undefined && Number(cap) > 0)
            maxWidth = Math.min(maxWidth, Number(cap));
        return Math.round(Math.min(desired, maxWidth));
    }

    function fittedContentHeight(implicitHeight, cap) {
        var desired = Math.max(root.verticalContentInset, (Number(implicitHeight) || 0) + root.verticalContentInset);
        var maxHeight = root.availableCardHeight > 0 ? root.availableCardHeight : desired;
        if (cap !== undefined && Number(cap) > 0)
            maxHeight = Math.min(maxHeight, Number(cap));
        return Math.round(Math.min(desired, maxHeight));
    }

    function cappedContentHeight(height) {
        var desired = Math.max(root.padding * 2, Number(height) || root.padding * 2);
        var maxHeight = root.availableCardHeight > 0 ? root.availableCardHeight : desired;
        return Math.round(Math.min(desired, maxHeight));
    }

    function close() {
        if (owner && "close" in owner)
            owner.close();
        else
            root.open = false;
    }

    default property alias contentItem: contentHolder.children

    visible: open || card.shown > 0
    color: "transparent"
    // Let clicks through while the panel retracts.
    mask: Region {
        item: root.open ? card : null
    }
    readonly property string barLook: bar?.shell?.barConfig?.background ?? "opaque"
    readonly property bool floating: barLook === "none"
    readonly property int shoulder: floating ? 0 : Style.space(20)
    implicitWidth: contentWidth + (sideBar ? 0 : 2 * shoulder)
    implicitHeight: contentHeight + (sideBar ? 2 * shoulder : 0)

    onOpenChanged: {
        if (!bar)
            return;
        if (open)
            bar.requestPopout(coordinatorKey);
        else if (bar.activePopout === coordinatorKey)
            bar.releasePopout(coordinatorKey);
    }

    // Outside-click dismissal via Hyprland's focus grab. While `active`, input
    // is routed only to the listed windows; clicking anywhere else clears the
    // grab and we close the popup. Skipped for hover-mode popups so the cursor
    // can move freely between the trigger and the popup.
    HyprlandFocusGrab {
        active: root.open && root.triggerMode === "click"
        windows: root.anchorWindow ? [root, root.anchorWindow] : [root]
        onCleared: root.close()
    }

    // A separate layer lets Hyprland blur the wallpaper without sampling the bar.
    screen: popupScreen
    exclusionMode: ExclusionMode.Ignore
    // Choose the backdrop before mapping. Layer namespaces are fixed while visible.
    property bool desktopBlur: false
    Binding on desktopBlur {
        when: !root.backingWindowVisible
        restoreMode: Binding.RestoreNone
        value: {
            const monitor = root.anchorWindow ? Hyprland.monitorFor(root.anchorWindow.screen) : null
            return root.barLook === "glassy" && monitor?.activeWorkspace?.toplevels.values.length === 0 && !monitor.lastIpcObject?.specialWorkspace?.id
        }
    }
    WlrLayershell.namespace: root.desktopBlur ? "adii9669-island-desktop" : "adii9669-island"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    TransformWatcher {
        id: anchorWatcher
        a: root.anchorWindow ? root.anchorWindow.contentItem : null
        b: root.anchorItem
    }
    readonly property int alongBar: {
        if (!anchorWindow || !anchorItem) return 0
        const transform = anchorWatcher.transform
        const center = anchorItem.mapToItem(anchorWindow.contentItem, anchorItem.width / 2, anchorItem.height / 2)
        const span = sideBar ? screenH : screenW
        const length = sideBar ? implicitHeight : implicitWidth
        const middle = centerOnBar ? span / 2 : sideBar ? center.y : center.x
        return Math.round(Math.max(margin, Math.min(middle - length / 2, span - length - margin)))
    }
    anchors {
        top: root.edge !== "bottom"
        bottom: root.edge === "bottom"
        left: root.edge !== "right"
        right: root.edge === "right"
    }
    margins {
        top: root.sideBar ? root.alongBar : root.edge === "top" ? root.barThickness + root.margin : 0
        bottom: root.edge === "bottom" ? root.barThickness + root.margin : 0
        left: !root.sideBar ? root.alongBar : root.edge === "left" ? root.barThickness + root.margin : 0
        right: root.edge === "right" ? root.barThickness + root.margin : 0
    }

    // Keep the surface and layout stable. Only the visible strip grows.
    Item {
        id: card
        width: root.sideBar ? Math.round(parent.width * shown) : parent.width
        height: root.sideBar ? parent.height : Math.round(parent.height * shown)
        x: root.edge === "right" ? parent.width - width : 0
        y: root.edge === "bottom" ? parent.height - height : 0
        clip: true
        property real shown: root.open ? 1 : 0
        Behavior on shown {
            id: reveal
            NumberAnimation {
                duration: Style.duration(reveal.targetValue > 0 ? 240 : 160)
                easing.type: Easing.OutCubic
            }
        }
        BorderSurface {
            visible: root.floating
            anchors.fill: parent
            radius: Style.cornerRadius
            color: Commons.Color.popups.background
            borderSpec: root.borderSpec
        }
        Shape {
            id: outline
            visible: !root.floating
            anchors.centerIn: parent
            anchors.alignWhenCentered: false
            width: root.sideBar ? parent.height : parent.width
            height: root.sideBar ? parent.width : parent.height
            rotation: root.edge === "bottom" ? 180 : root.edge === "left" ? -90 : root.edge === "right" ? 90 : 0
            preferredRendererType: Shape.CurveRenderer
            readonly property real inset: root.shoulder
            readonly property real curve: Math.min(inset, height / 2)
            readonly property real rightEdge: width - inset
            readonly property real radius: Math.min(Style.space(28), height / 2)
            ShapePath {
                strokeWidth: -1
                // The compositor samples the tinted bar again along the first 16 pixels.
                fillGradient: LinearGradient {
                  id: joinTint
                  y2: 16
                  readonly property color tint: Commons.Color.bar.background
                  readonly property real alpha: Math.min(tint.a, 0.35)
                  function at(factor) {
                    if (root.barLook !== "glassy") return Qt.alpha(tint, 1)
                    if (root.desktopBlur) return Qt.alpha(tint, alpha)
                    return Qt.rgba(Math.min(1, tint.r / factor), Math.min(1, tint.g / factor), Math.min(1, tint.b / factor), alpha * factor)
                  }
                  GradientStop { position: 0; color: joinTint.at(0.62) }
                  GradientStop { position: 0.5; color: joinTint.at(0.87) }
                  GradientStop { position: 1; color: joinTint.at(1) }
                }
                startX: 0
                startY: 0
                PathLine { x: outline.width; y: 0 }
                PathQuad { controlX: outline.rightEdge; controlY: 0; x: outline.rightEdge; y: outline.curve }
                PathLine { x: outline.rightEdge; y: outline.height - outline.radius }
                PathQuad { controlX: outline.rightEdge; controlY: outline.height; x: outline.rightEdge - outline.radius; y: outline.height }
                PathLine { x: outline.inset + outline.radius; y: outline.height }
                PathQuad { controlX: outline.inset; controlY: outline.height; x: outline.inset; y: outline.height - outline.radius }
                PathLine { x: outline.inset; y: outline.curve }
                PathQuad { controlX: outline.inset; controlY: 0; x: 0; y: 0 }
            }
        }
        Item {
            id: contentHolder
            x: root.padding + Border.left(root.borderSpec) + (root.sideBar ? -card.x : root.shoulder)
            y: root.padding + Border.top(root.borderSpec) + (root.sideBar ? root.shoulder : -card.y)
            width: root.contentWidth - 2 * root.padding - Border.left(root.borderSpec) - Border.right(root.borderSpec)
            height: root.contentHeight - root.verticalContentInset
            LayoutMirroring.enabled: Commons.I18n.rightToLeft
            LayoutMirroring.childrenInherit: true
        }
        HoverHandler {
            id: cardHover
        }
    }
}
