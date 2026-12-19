/*
    SPDX-FileCopyrightText: 2026 Kayra
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager
import org.kde.plasma.workspace.dbus as DBus

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    // 0 = dots and a sliding pill, 1 = numbers, 2 = names, 3 = dots only (active one larger)
    readonly property int indicatorStyle: cfg.indicatorStyle
    readonly property bool pillMode: indicatorStyle === 0
    readonly property bool dotsMode: indicatorStyle === 3
    readonly property bool textMode: indicatorStyle === 1 || indicatorStyle === 2
    readonly property int count: desktopInfo.numberOfDesktops
    readonly property bool hidden: cfg.hideWhenSingle && count <= 1

    // ---- Colors ----
    // Color modes: 0 = accent, 1 = selection, 2 = panel text color, 3 = custom.
    // The first three come from the theme, so they follow theme/accent changes.
    function themeColor(mode, custom) {
        switch (mode) {
        case 0: return Kirigami.Theme.focusColor;
        case 1: return Kirigami.Theme.highlightColor;
        case 2: return Kirigami.Theme.textColor;
        default: return custom;
        }
    }
    function withAlpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, c.a * a);
    }
    function mix(c1, c2, t) {
        return Kirigami.ColorUtils.linearInterpolation(c1, c2, t);
    }
    readonly property color activeColor: themeColor(cfg.pillColor, cfg.activeCustomColor)
    readonly property color inactiveColor: themeColor(cfg.inactiveColorMode, cfg.inactiveCustomColor)
    readonly property real activeOpacity: cfg.activeOpacity / 100
    readonly property real inactiveOpacity: cfg.dotOpacity / 100
    // Label color on the active pill (number/name styles): black or white, whichever reads better.
    readonly property color activeTextColor: {
        const c = activeColor;
        return 0.299 * c.r + 0.587 * c.g + 0.114 * c.b > 0.6 ? Qt.rgba(0, 0, 0, 0.87) : "white";
    }

    // ---- Shape and size ----
    readonly property real dotSize: cfg.dotSize
    readonly property real activeDotSize: Math.max(dotSize, cfg.activeDotSize)
    readonly property real pillLength: Math.max(dotSize, cfg.pillLength)
    readonly property real spacing: cfg.spacing
    readonly property bool outlineInactive: cfg.inactiveShape === 1
    readonly property real roundness: cfg.roundness / 100
    function radiusFor(w, h) {
        return Math.min(w, h) / 2 * roundness;
    }

    // ---- Behavior ----
    readonly property bool wrapping: cfg.wrapMode === 0
        ? !!desktopInfo.navigationWrappingAround
        : cfg.wrapMode === 1

    // Index the pill heads to. Set right away on click/scroll so the
    // animation starts without waiting for KWin, then confirmed by KWin.
    property int targetIndex: 0
    // Animated position of the pill, in desktop units (1.0 = one desktop).
    property real pos: targetIndex
    Behavior on pos {
        enabled: root.animationsReady
        NumberAnimation {
            duration: root.cfg.animationDuration
            // 0 = smooth, 1 = bouncy, 2 = linear
            easing.type: root.cfg.easing === 1 ? Easing.OutBack
                : root.cfg.easing === 2 ? Easing.Linear
                : Easing.OutCubic
            easing.overshoot: 1.2
        }
    }
    property bool animationsReady: false

    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    toolTipMainText: ""

    TaskManager.VirtualDesktopInfo {
        id: desktopInfo
        onCurrentDesktopChanged: root.syncToKWin()
        onDesktopIdsChanged: root.syncToKWin()
    }

    function kwinIndex() {
        const ids = desktopInfo.desktopIds;
        for (let i = 0; i < ids.length; ++i) {
            if (ids[i] == desktopInfo.currentDesktop) {
                return i;
            }
        }
        return 0;
    }

    function syncToKWin() {
        targetIndex = kwinIndex();
    }

    function activate(index) {
        if (index < 0 || index >= count) {
            return;
        }
        targetIndex = index;
        DBus.SessionBus.asyncCall({
            service: "org.kde.KWin",
            path: "/KWin",
            iface: "org.kde.KWin",
            member: "setCurrentDesktop",
            arguments: [new DBus.int32(index + 1)]
        }, () => {}, () => root.syncToKWin());
    }

    // Clicking the desktop you are already on: 0 = nothing, 1 = Overview, 2 = Grid View.
    function clicked(index) {
        if (index !== targetIndex || cfg.currentClickAction === 0) {
            activate(index);
            return;
        }
        DBus.SessionBus.asyncCall({
            service: "org.kde.kglobalaccel",
            path: "/component/kwin",
            iface: "org.kde.kglobalaccel.Component",
            member: "invokeShortcut",
            arguments: [new DBus.string(cfg.currentClickAction === 2 ? "Grid View" : "Overview")]
        });
    }

    function step(delta) {
        if (count < 2) {
            return;
        }
        let next = targetIndex + delta;
        if (wrapping) {
            next = ((next % count) + count) % count;
        } else {
            next = Math.max(0, Math.min(count - 1, next));
        }
        if (next !== targetIndex) {
            activate(next);
        }
    }

    // How "active" desktop i is during the animation, 0..1.
    function activeness(i) {
        return Math.max(0, Math.min(1, 1 - Math.abs(pos - i)));
    }

    Component.onCompleted: {
        // Don't assign pos here: that would break its binding to targetIndex.
        syncToKWin();
        animationsReady = true;
    }

    readonly property real contentLength: hidden ? 0
        : textMode ? textRow.implicitLength
        : dotsMode ? count * activeDotSize + Math.max(0, count - 1) * spacing
        : count * dotSize + (pillLength - dotSize) + Math.max(0, count - 1) * spacing
    readonly property real margin: hidden ? 0 : Kirigami.Units.smallSpacing

    Layout.minimumWidth: vertical ? -1 : contentLength + 2 * margin
    Layout.preferredWidth: Layout.minimumWidth
    Layout.maximumWidth: Layout.minimumWidth
    Layout.minimumHeight: vertical ? contentLength + 2 * margin : -1
    Layout.preferredHeight: Layout.minimumHeight
    Layout.maximumHeight: Layout.minimumHeight
    Layout.fillWidth: vertical
    Layout.fillHeight: !vertical

    fullRepresentation: Item {
        id: canvas
        visible: !root.hidden

        // Scrolling anywhere on the widget cycles desktops.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            property int accumulated: 0
            onWheel: wheel => {
                let d = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x;
                if (root.cfg.invertScroll) {
                    d = -d;
                }
                accumulated += d;
                let steps = 0;
                while (accumulated >= 120) { accumulated -= 120; steps--; }
                while (accumulated <= -120) { accumulated += 120; steps++; }
                if (steps !== 0) {
                    root.step(steps);
                }
            }
        }

        // The strip: laid out along x on horizontal panels, along y on vertical ones.
        Item {
            id: strip
            anchors.centerIn: parent
            width: root.vertical ? parent.width : root.contentLength
            height: root.vertical ? root.contentLength : parent.height

            // ---- Pill style ----
            Repeater {
                model: root.pillMode ? root.count : 0
                delegate: Slot {
                    id: pillSlot
                    required property int index
                    readonly property real a: root.activeness(index)
                    readonly property real start: index * (root.dotSize + root.spacing)
                        + (root.pillLength - root.dotSize) * Math.max(0, Math.min(1, index - root.pos))
                    readonly property real len: root.dotSize + (root.pillLength - root.dotSize) * a

                    desktopIndex: index
                    along: start - root.spacing / 2
                    alongLength: len + root.spacing

                    Dot {
                        anchors.centerIn: parent
                        size: root.dotSize
                        tint: root.inactiveColor
                        alpha: pillSlot.hoverOpacity
                        filled: root.outlineInactive ? 0 : 1
                    }
                }
            }

            Rectangle {
                visible: root.pillMode && root.count > 0
                readonly property real start: root.pos * (root.dotSize + root.spacing)
                x: root.vertical ? (strip.width - width) / 2 : start
                y: root.vertical ? start : (strip.height - height) / 2
                width: root.vertical ? root.dotSize : root.pillLength
                height: root.vertical ? root.pillLength : root.dotSize
                radius: root.radiusFor(width, height)
                color: root.withAlpha(root.activeColor, root.activeOpacity)
            }

            // ---- Dots-only style: every slot is as wide as the active dot, so
            // nothing shifts; the dots just grow, shrink and recolor in place.
            Repeater {
                model: root.dotsMode ? root.count : 0
                delegate: Slot {
                    id: dotSlot
                    required property int index
                    readonly property real a: root.activeness(index)

                    desktopIndex: index
                    along: index * (root.activeDotSize + root.spacing) - root.spacing / 2
                    alongLength: root.activeDotSize + root.spacing

                    Dot {
                        anchors.centerIn: parent
                        size: root.dotSize + (root.activeDotSize - root.dotSize) * dotSlot.a
                        tint: root.mix(root.inactiveColor, root.activeColor, dotSlot.a)
                        alpha: dotSlot.hoverOpacity + (root.activeOpacity - dotSlot.hoverOpacity) * dotSlot.a
                        filled: root.outlineInactive ? dotSlot.a : 1
                    }
                }
            }

            // ---- Number / name styles ----
            Rectangle {
                id: textPill
                visible: root.textMode && textRepeater.count > 0
                readonly property int lower: Math.max(0, Math.min(textRepeater.count - 1, Math.floor(root.pos)))
                readonly property int upper: Math.min(textRepeater.count - 1, lower + 1)
                readonly property real f: root.pos - lower
                readonly property Item lo: textRepeater.count > 0 ? textRepeater.itemAt(lower) : null
                readonly property Item hi: textRepeater.count > 0 ? textRepeater.itemAt(upper) : null
                readonly property real start: lo && hi ? lo.labelStart + (hi.labelStart - lo.labelStart) * f : 0
                readonly property real len: lo && hi ? lo.labelLength + (hi.labelLength - lo.labelLength) * f : 0
                readonly property real thickness: textMetrics.height + Kirigami.Units.smallSpacing

                x: root.vertical ? (strip.width - width) / 2 : start
                y: root.vertical ? start : (strip.height - height) / 2
                width: root.vertical ? Math.max(thickness, textRow.crossLength) : len
                height: root.vertical ? len : thickness
                radius: root.radiusFor(width, height)
                color: root.withAlpha(root.activeColor, root.activeOpacity)
            }

            TextMetrics {
                id: textMetrics
                font: Kirigami.Theme.defaultFont
                text: String(Math.max(1, root.count))
            }

            Item {
                id: textRow
                anchors.fill: parent
                readonly property real padding: Kirigami.Units.smallSpacing * 1.5
                // Lengths of all labels plus gaps between them.
                readonly property real implicitLength: {
                    let total = 0;
                    for (let i = 0; i < textRepeater.count; ++i) {
                        const it = textRepeater.itemAt(i);
                        total += it ? it.labelLength : 0;
                    }
                    return total + Math.max(0, textRepeater.count - 1) * root.spacing;
                }
                readonly property real crossLength: {
                    let m = 0;
                    for (let i = 0; i < textRepeater.count; ++i) {
                        const it = textRepeater.itemAt(i);
                        m = Math.max(m, it ? it.labelCross : 0);
                    }
                    return m;
                }

                Repeater {
                    id: textRepeater
                    model: root.textMode ? root.count : 0
                    delegate: Slot {
                        id: textSlot
                        required property int index
                        readonly property real a: root.activeness(index)
                        readonly property string name: desktopInfo.desktopNames[index] || ""
                        readonly property string labelText: root.indicatorStyle === 1 ? String(index + 1) : name
                        readonly property real labelLength: root.vertical
                            ? textMetrics.height + textRow.padding
                            : (root.indicatorStyle === 1 ? textMetrics.advanceWidth : label.implicitWidth) + 2 * textRow.padding
                        readonly property real labelCross: label.implicitWidth + 2 * textRow.padding
                        readonly property real labelStart: {
                            let s = 0;
                            for (let i = 0; i < index; ++i) {
                                const it = textRepeater.itemAt(i);
                                s += (it ? it.labelLength : 0) + root.spacing;
                            }
                            return s;
                        }

                        desktopIndex: index
                        along: labelStart - root.spacing / 2
                        alongLength: labelLength + root.spacing

                        PlasmaComponents.Label {
                            id: label
                            anchors.centerIn: parent
                            text: textSlot.labelText
                            textFormat: Text.PlainText
                            color: root.mix(root.withAlpha(root.inactiveColor, textSlot.hoverOpacity),
                                            root.activeTextColor, textSlot.a)
                        }
                    }
                }
            }
        }
    }

    // A round (or rounded-square) dot. `filled` 0..1 fades from an outline ring to a solid dot.
    component Dot: Rectangle {
        property real size
        property color tint
        property real alpha: 1
        property real filled: 1

        width: size
        height: size
        radius: root.radiusFor(size, size)
        color: root.withAlpha(tint, alpha * filled)
        border.width: filled < 1 ? Math.max(1, Math.round(size / 5)) : 0
        border.color: root.withAlpha(tint, alpha)
    }

    // One desktop's hit area and tooltip, positioned along the strip axis.
    component Slot: PlasmaCore.ToolTipArea {
        id: slot
        property int desktopIndex
        property real along
        property real alongLength
        readonly property alias containsMouse: hit.containsMouse
        // Inactive opacity, brightened halfway towards opaque while hovered.
        property real hover: containsMouse ? 1 : 0
        Behavior on hover { NumberAnimation { duration: Kirigami.Units.shortDuration } }
        readonly property real hoverOpacity: root.inactiveOpacity + (1 - root.inactiveOpacity) * hover / 2

        x: root.vertical ? 0 : along
        y: root.vertical ? along : 0
        width: root.vertical ? parent.width : alongLength
        height: root.vertical ? alongLength : parent.height

        mainText: desktopInfo.desktopNames[desktopIndex] || i18n("Desktop %1", desktopIndex + 1)
        subText: desktopIndex === root.targetIndex ? i18n("Current desktop") : ""

        MouseArea {
            id: hit
            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.clicked(slot.desktopIndex)
        }
    }
}
