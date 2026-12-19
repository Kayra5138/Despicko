/*
    SPDX-FileCopyrightText: 2026 Kayra
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.kquickcontrols as KQuickControls

KCM.SimpleKCM {
    id: page

    property alias cfg_indicatorStyle: styleCombo.currentIndex
    property alias cfg_pillColor: activeColorRow.mode
    property alias cfg_activeCustomColor: activeColorRow.customColor
    property alias cfg_activeOpacity: activeOpacitySpin.value
    property alias cfg_inactiveColorMode: inactiveColorRow.mode
    property alias cfg_inactiveCustomColor: inactiveColorRow.customColor
    property alias cfg_dotOpacity: dotOpacitySpin.value
    property alias cfg_inactiveShape: shapeCombo.currentIndex
    property alias cfg_roundness: roundnessSpin.value
    property alias cfg_dotSize: dotSizeSpin.value
    property alias cfg_activeDotSize: activeDotSizeSpin.value
    property alias cfg_pillLength: pillLengthSpin.value
    property alias cfg_spacing: spacingSpin.value
    property alias cfg_easing: easingCombo.currentIndex
    property alias cfg_animationDuration: durationSpin.value
    property alias cfg_wrapMode: wrapCombo.currentIndex
    property alias cfg_invertScroll: invertScrollCheck.checked
    property alias cfg_currentClickAction: clickCombo.currentIndex
    property alias cfg_hideWhenSingle: hideCheck.checked

    readonly property bool pillStyle: styleCombo.currentIndex === 0
    readonly property bool dotsStyle: styleCombo.currentIndex === 3
    readonly property bool anyDots: pillStyle || dotsStyle

    // A color-mode combo plus a color button that shows up for "Custom".
    component ColorRow: RowLayout {
        id: row
        property alias mode: combo.currentIndex
        property alias customColor: button.color
        property string dialogTitle

        QQC2.ComboBox {
            id: combo
            model: [i18n("Accent color"), i18n("Selection color"), i18n("Panel text color"), i18n("Custom")]
        }
        KQuickControls.ColorButton {
            id: button
            visible: combo.currentIndex === 3
            showAlphaChannel: false
            dialogTitle: row.dialogTitle
        }
    }

    component PercentSpin: QQC2.SpinBox {
        from: 10
        to: 100
        stepSize: 5
        textFromValue: (value, locale) => i18n("%1%", value)
        valueFromText: (text, locale) => parseInt(text)
    }

    component PixelSpin: QQC2.SpinBox {
        textFromValue: (value, locale) => i18n("%1 px", value)
        valueFromText: (text, locale) => parseInt(text)
    }

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: styleCombo
            Kirigami.FormData.label: i18n("Indicator:")
            model: [i18n("Dots and pill"), i18n("Desktop numbers"), i18n("Desktop names"), i18n("Dots (active larger)")]
        }

        // ---- Active ----
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Current desktop")
        }

        ColorRow {
            id: activeColorRow
            Kirigami.FormData.label: i18n("Color:")
            dialogTitle: i18n("Current desktop color")
        }

        PercentSpin {
            id: activeOpacitySpin
            Kirigami.FormData.label: i18n("Opacity:")
        }

        // ---- Inactive ----
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Other desktops")
        }

        ColorRow {
            id: inactiveColorRow
            Kirigami.FormData.label: i18n("Color:")
            dialogTitle: i18n("Other desktops color")
        }

        PercentSpin {
            id: dotOpacitySpin
            Kirigami.FormData.label: i18n("Opacity:")
        }

        QQC2.ComboBox {
            id: shapeCombo
            Kirigami.FormData.label: i18n("Dot shape:")
            enabled: page.anyDots
            model: [i18n("Filled"), i18n("Outline")]
        }

        // ---- Size ----
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Size and shape")
        }

        PixelSpin {
            id: dotSizeSpin
            Kirigami.FormData.label: i18n("Dot size:")
            enabled: page.anyDots
            from: 3
            to: 32
        }

        PixelSpin {
            id: activeDotSizeSpin
            Kirigami.FormData.label: i18n("Active dot size:")
            enabled: page.dotsStyle
            from: dotSizeSpin.value
            to: 48
        }

        PixelSpin {
            id: pillLengthSpin
            Kirigami.FormData.label: i18n("Active pill length:")
            enabled: page.pillStyle
            from: dotSizeSpin.value
            to: 96
        }

        PixelSpin {
            id: spacingSpin
            Kirigami.FormData.label: i18n("Spacing:")
            from: 0
            to: 32
        }

        QQC2.SpinBox {
            id: roundnessSpin
            Kirigami.FormData.label: i18n("Corner roundness:")
            from: 0
            to: 100
            stepSize: 10
            textFromValue: (value, locale) => i18n("%1%", value)
            valueFromText: (text, locale) => parseInt(text)
        }

        // ---- Animation ----
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Animation")
        }

        QQC2.ComboBox {
            id: easingCombo
            Kirigami.FormData.label: i18n("Motion:")
            model: [i18n("Smooth"), i18n("Bouncy"), i18n("Linear")]
        }

        QQC2.SpinBox {
            id: durationSpin
            Kirigami.FormData.label: i18n("Duration:")
            from: 0
            to: 1000
            stepSize: 20
            textFromValue: (value, locale) => i18n("%1 ms", value)
            valueFromText: (text, locale) => parseInt(text)
        }

        // ---- Behavior ----
        Item {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Behavior")
        }

        QQC2.ComboBox {
            id: wrapCombo
            Kirigami.FormData.label: i18n("Scroll past the last desktop:")
            model: [i18n("Follow system setting"), i18n("Wrap around"), i18n("Stop at the ends")]
        }

        QQC2.CheckBox {
            id: invertScrollCheck
            text: i18n("Invert scroll direction")
        }

        QQC2.ComboBox {
            id: clickCombo
            Kirigami.FormData.label: i18n("Clicking the current desktop:")
            model: [i18n("Does nothing"), i18n("Opens Overview"), i18n("Opens Grid View")]
        }

        QQC2.CheckBox {
            id: hideCheck
            text: i18n("Hide when there is only one desktop")
        }
    }
}
