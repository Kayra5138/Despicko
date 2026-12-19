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

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property int indicatorStyle: Plasmoid.configuration.indicatorStyle
    readonly property bool textMode: indicatorStyle !== 0
    readonly property int count: desktopInfo.numberOfDesktops

    // 0 = accent (focus) color, 1 = selection (highlight) color,
    // 2 = panel text color (monochrome, matches white/black icon themes). All from the theme.
    readonly property bool monochrome: Plasmoid.configuration.pillColor === 2
    readonly property color pillColor: monochrome ? Kirigami.Theme.textColor
        : Plasmoid.configuration.pillColor === 1 ? Kirigami.Theme.highlightColor
        : Kirigami.Theme.focusColor
    // Label color on top of the pill in number/name styles.
    readonly property color pillTextColor: monochrome ? Kirigami.Theme.backgroundColor
        : Kirigami.Theme.highlightedTextColor

    readonly property real dotOpacity: Plasmoid.configuration.dotOpacity / 100

    readonly property real dotSize: Plasmoid.configuration.dotSize
    readonly property real pillLength: Math.max(dotSize, Plasmoid.configuration.pillLength)
    readonly property real spacing: Plasmoid.configuration.spacing

    readonly property bool wrapping: Plasmoid.configuration.wrapMode === 0
        ? !!desktopInfo.navigationWrappingAround
        : Plasmoid.configuration.wrapMode === 1

    // Index the pill heads to. Set right away on click/scroll so the
    // animation starts without waiting for KWin, then confirmed by KWin.
    property int targetIndex: 0
    // Animated position of the pill, in desktop units (1.0 = one desktop).
    property real pos: targetIndex
    Behavior on pos {
        enabled: root.animationsReady
        NumberAnimation {
            duration: Plasmoid.configuration.animationDuration
            easing.type: Easing.OutCubic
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
        return Math.max(0, 1 - Math.abs(pos - i));
    }

    Component.onCompleted: {
        // Don't assign pos here: that would break its binding to targetIndex.
        syncToKWin();
        animationsReady = true;
    }

    readonly property real contentLength: textMode
        ? textRow.implicitLength
        : count * dotSize + (pillLength - dotSize) + Math.max(0, count - 1) * spacing
    readonly property real margin: Kirigami.Units.smallSpacing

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

        // Scrolling anywhere on the widget cycles desktops.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            property int accumulated: 0
            onWheel: wheel => {
                const d = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x;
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
                model: root.textMode ? 0 : root.count
                delegate: Slot {
                    required property int index
                    readonly property real a: root.activeness(index)
                    readonly property real start: index * (root.dotSize + root.spacing)
                        + (root.pillLength - root.dotSize) * Math.max(0, Math.min(1, index - root.pos))
                    readonly property real len: root.dotSize + (root.pillLength - root.dotSize) * a

                    desktopIndex: index
                    along: start - root.spacing / 2
                    alongLength: len + root.spacing

                    Rectangle {
                        anchors.centerIn: parent
                        width: root.dotSize
                        height: root.dotSize
                        radius: root.dotSize / 2
                        color: Kirigami.Theme.textColor
                        // Hover brightens the dot halfway towards fully opaque.
                        opacity: parent.containsMouse ? (1 + root.dotOpacity) / 2 : root.dotOpacity
                        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
                    }
                }
            }

            Rectangle {
                visible: !root.textMode && root.count > 0
                readonly property real start: root.pos * (root.dotSize + root.spacing)
                x: root.vertical ? (strip.width - width) / 2 : start
                y: root.vertical ? start : (strip.height - height) / 2
                width: root.vertical ? root.dotSize : root.pillLength
                height: root.vertical ? root.pillLength : root.dotSize
                radius: root.dotSize / 2
                color: root.pillColor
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
                radius: Math.min(width, height) / 2
                color: root.pillColor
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
                            color: Kirigami.ColorUtils.linearInterpolation(
                                Kirigami.Theme.textColor, root.pillTextColor,
                                root.activeness(textSlot.index))
                            opacity: textSlot.containsMouse || root.activeness(textSlot.index) > 0.5 ? 1 : 0.75
                        }
                    }
                }
            }
        }
    }

    // One desktop's hit area and tooltip, positioned along the strip axis.
    component Slot: PlasmaCore.ToolTipArea {
        id: slot
        property int desktopIndex
        property real along
        property real alongLength
        readonly property alias containsMouse: hit.containsMouse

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
            onClicked: root.activate(slot.desktopIndex)
        }
    }
}
