import Quickshell
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

PixelPopup {
    id: root

    open: Panels.quickSettingsScreen === root.screenName
    panelWidth: 400
    // The plate measures itself: sliders come and go with the hardware and the
    // media card appears only while something plays, so a fixed height was
    // three magic numbers waiting to clip. Everything lives in one top-anchored
    // stack: bottom-anchored children do not feed the plate's measurement.
    autoHeight: true
    panelNamespace: "quickshell:mew-quicksettings"
    // Opens under the gear, not in the middle of the screen.
    anchorSide: "right"
    onCloseRequested: Panels.closeAll()

    // Row under the keyboard cursor; -1 means "the pointer owns the panel".
    property int focusIndex: -1

    function toggleTheme(): void {
        Settings.themeMode = Settings.themeMode === "day" ? "night" : "day";
    }

    // The switches that change the machine right now. Look-and-feel lives in
    // the two buttons at the bottom: it is a setting, not a quick action.
    readonly property var toggles: {
        const list = [];
        if (BluetoothState.available) {
            list.push({
                label: "bluetooth",
                icon: "bluetooth",
                active: BluetoothState.enabled,
                action: () => BluetoothState.toggle()
            });
        }
        return list.concat([
            {
                label: "wifi",
                icon: "wifi",
                active: Network.wifiEnabled,
                action: () => Network.setWifiEnabled(!Network.wifiEnabled)
            },
            {
                label: "ночной свет",
                icon: "moon",
                active: NightLight.enabled,
                action: () => NightLight.toggle()
            },
            {
                label: "микрофон",
                icon: "mic",
                active: !Audio.micMuted,
                action: () => Audio.toggleMicMute()
            },
            {
                label: "не беспокоить",
                icon: "bellOff",
                active: Settings.dnd,
                action: () => { Settings.dnd = !Settings.dnd; }
            },
            {
                label: "кафеин",
                icon: "coffee",
                active: Caffeine.enabled,
                action: () => Caffeine.toggle()
            }
        ]);
    }

    // An odd number of toggles leaves one over. It cannot be a full-width
    // cell inside the Grid: that widens column 0 and pushes the second column
    // out of the panel. So the grid takes the pairs and the leftover gets its
    // own full-width row underneath.
    readonly property var pairedToggles: root.toggles.length % 2 === 0
        ? root.toggles
        : root.toggles.slice(0, root.toggles.length - 1)
    readonly property var lastToggle: root.toggles.length % 2 === 0
        ? null
        : root.toggles[root.toggles.length - 1]

    function moveFocus(delta: int): void {
        if (root.toggles.length === 0)
            return;
        const from = root.focusIndex < 0 ? 0 : root.focusIndex;
        root.focusIndex = (from + delta + root.toggles.length) % root.toggles.length;
    }

    function activateFocused(): void {
        const item = root.toggles[root.focusIndex];
        if (item)
            item.action();
    }

    onOpenChanged: {
        if (!root.open)
            return;
        root.focusIndex = -1;
        focusTimer.restart();
    }

    Timer {
        id: focusTimer

        interval: 40
        onTriggered: keyCatcher.forceActiveFocus()
    }

    // One top-anchored stack: title, sliders, toggles, look buttons, status
    // line, footer. The plate measures this stack, so nothing can clip.
    Column {
        id: stack

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.s2

        PanelTitle {
            width: parent.width
            title: "быстрые настройки"
            icon: "bubble"
        }

        MediaCard {
            width: parent.width
        }

        PixelSlider {
            width: parent.width
            label: "громкость"
            icon: Audio.effectiveMuted ? "volumeOff" : "volume"
            iconAction: true
            color: Audio.effectiveMuted ? Theme.disabled : Theme.accent
            value: Audio.volume
            valueText: Audio.effectiveMuted ? "выкл" : ""
            onMoved: value => Audio.setVolume(value)
            onIconClicked: Audio.toggleMute()
        }

        PixelSlider {
            width: parent.width
            visible: Audio.hasMic
            label: "микрофон"
            icon: Audio.effectiveMicMuted ? "micOff" : "mic"
            iconAction: true
            color: Audio.effectiveMicMuted ? Theme.disabled : Theme.signal
            value: Audio.micVolume
            valueText: Audio.effectiveMicMuted ? "выкл" : ""
            onMoved: value => Audio.setMicVolume(value)
            onIconClicked: Audio.toggleMicMute()
        }

        PixelSlider {
            width: parent.width
            visible: Brightness.available
            label: "яркость"
            icon: "sun"
            color: Theme.signal
            value: Brightness.percent / 100
            onMoved: value => Brightness.setPercent(value * 100)
        }

        Rule {
            width: parent.width
        }

        Grid {
            id: grid

            width: parent.width
            columns: 2
            columnSpacing: Theme.s2
            rowSpacing: Theme.s1

            Repeater {
                model: root.pairedToggles

                SettingRow {
                    required property var modelData
                    required property int index

                    width: Theme.cellWidth(grid.width, 2, Theme.s2)
                    label: modelData.label
                    icon: modelData.icon
                    checked: modelData.active
                    focused: root.focusIndex === index
                    onToggled: modelData.action()
                    // Pointer and keyboard share one cursor: hovering a toggle
                    // takes the highlight off the previously focused one.
                    onHoveredChanged: if (hovered) root.focusIndex = index
                }
            }
        }

        SettingRow {
            width: parent.width
            visible: root.lastToggle !== null
            height: visible ? implicitHeight : 0
            label: root.lastToggle !== null ? root.lastToggle.label : ""
            icon: root.lastToggle !== null ? root.lastToggle.icon : ""
            checked: root.lastToggle !== null ? root.lastToggle.active : false
            focused: root.focusIndex === root.toggles.length - 1
            onToggled: {
                if (root.lastToggle !== null)
                    root.lastToggle.action();
            }
            onHoveredChanged: if (hovered) root.focusIndex = root.toggles.length - 1
        }

        Rule {
            width: parent.width
        }

        Row {
            id: look

            width: parent.width
            spacing: Theme.s2

            PixelButton {
                width: Theme.cellWidth(look.width, 2, Theme.s2)
                text: Settings.themeMode === "day" ? "ночь" : "день"
                active: Settings.themeMode === "day"
                onClicked: root.toggleTheme()
            }

            PixelButton {
                width: Theme.cellWidth(look.width, 2, Theme.s2)
                text: "анимации"
                active: Settings.motion
                onClicked: Settings.motion = !Settings.motion
            }
        }

        PixelText {
            width: parent.width
            text: "mew.aqua · " + (Network.online ? "сеть" : "нет сети")
                + (Battery.present
                    ? " · " + Math.round(Battery.percent * 100) + "%"
                        + (Battery.statusShort !== "" ? " · " + Battery.statusShort : "")
                    : "")
            family: Theme.monoFont
            pixelSize: Theme.micro
            color: Theme.muted
        }

        Row {
            id: footer

            width: parent.width
            spacing: Theme.s2

            PixelButton {
                width: Theme.cellWidth(footer.width, 2, Theme.s2)
                text: "настройки"
                onClicked: {
                    Panels.closeAll();
                    Panels.toggleSettings(root.screenName);
                }
            }

            PixelButton {
                width: Theme.cellWidth(footer.width, 2, Theme.s2)
                text: "питание"
                onClicked: {
                    Panels.closeAll();
                    Panels.togglePowerMenu(root.screenName);
                }
            }
        }

        PanelFooter {
            width: parent.width
            hints: [
                { keys: "←↑→↓", label: "выбрать" },
                { keys: "space", label: "переключить" },
                { keys: "esc", label: "закрыть" }
            ]
        }
    }

    Item {
        id: keyCatcher

        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: Panels.closeAll()
        Keys.onUpPressed: root.moveFocus(-2)
        Keys.onDownPressed: root.moveFocus(2)
        Keys.onLeftPressed: root.moveFocus(-1)
        Keys.onRightPressed: root.moveFocus(1)
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Space || event.key === Qt.Key_Return
                    || event.key === Qt.Key_Enter) {
                root.activateFocused();
                event.accepted = true;
            }
        }
    }
}

