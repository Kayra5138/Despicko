/*
    SPDX-FileCopyrightText: 2026 Kayra
    SPDX-License-Identifier: GPL-3.0-or-later
*/

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

KCM.SimpleKCM {
    property alias cfg_indicatorStyle: styleCombo.currentIndex
    property alias cfg_pillColor: colorCombo.currentIndex
    property alias cfg_dotSize: dotSizeSpin.value
    property alias cfg_dotOpacity: dotOpacitySpin.value
    property alias cfg_activeDotSize: activeDotSizeSpin.value
    property alias cfg_pillLength: pillLengthSpin.value
    property alias cfg_spacing: spacingSpin.value
    property alias cfg_wrapMode: wrapCombo.currentIndex
    property alias cfg_animationDuration: durationSpin.value

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: styleCombo
            Kirigami.FormData.label: i18n("Indicator:")
            model: [i18n("Dots and pill"), i18n("Desktop numbers"), i18n("Desktop names"), i18n("Dots (active larger)")]
        }

        QQC2.ComboBox {
            id: colorCombo
            Kirigami.FormData.label: i18n("Active color:")
            model: [i18n("Accent color"), i18n("Selection color"), i18n("Panel text color")]
        }

        QQC2.SpinBox {
            id: dotSizeSpin
            Kirigami.FormData.label: i18n("Dot size:")
            enabled: styleCombo.currentIndex === 0 || styleCombo.currentIndex === 3
            from: 3
            to: 32
            textFromValue: (value, locale) => i18n("%1 px", value)
            valueFromText: (text, locale) => parseInt(text)
        }

        QQC2.SpinBox {
            id: dotOpacitySpin
            Kirigami.FormData.label: i18n("Inactive dot opacity:")
            enabled: styleCombo.currentIndex === 0 || styleCombo.currentIndex === 3
            from: 10
            to: 100
            stepSize: 5
            textFromValue: (value, locale) => i18n("%1%", value)
            valueFromText: (text, locale) => parseInt(text)
        }

        QQC2.SpinBox {
            id: activeDotSizeSpin
            Kirigami.FormData.label: i18n("Active dot size:")
            enabled: styleCombo.currentIndex === 3
            from: dotSizeSpin.value
            to: 48
            textFromValue: (value, locale) => i18n("%1 px", value)
            valueFromText: (text, locale) => parseInt(text)
        }

        QQC2.SpinBox {
            id: pillLengthSpin
            Kirigami.FormData.label: i18n("Active pill length:")
            enabled: styleCombo.currentIndex === 0
            from: dotSizeSpin.value
            to: 96
            textFromValue: (value, locale) => i18n("%1 px", value)
            valueFromText: (text, locale) => parseInt(text)
        }

        QQC2.SpinBox {
            id: spacingSpin
            Kirigami.FormData.label: i18n("Spacing:")
            from: 0
            to: 32
            textFromValue: (value, locale) => i18n("%1 px", value)
            valueFromText: (text, locale) => parseInt(text)
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.ComboBox {
            id: wrapCombo
            Kirigami.FormData.label: i18n("Scroll past the last desktop:")
            model: [i18n("Follow system setting"), i18n("Wrap around"), i18n("Stop at the ends")]
        }

        QQC2.SpinBox {
            id: durationSpin
            Kirigami.FormData.label: i18n("Animation duration:")
            from: 0
            to: 1000
            stepSize: 20
            textFromValue: (value, locale) => i18n("%1 ms", value)
            valueFromText: (text, locale) => parseInt(text)
        }
    }
}
