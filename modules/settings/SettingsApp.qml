import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../components"
import "../../services"
import "../../theme"

// The settings app: one plate over a scrim, a rail of pages on the left and
// the page itself on the right. It lives in the shell (not a separate
// process), so every row edits the same settings the bar reads.
PanelWindow {
    id: root

    required property ShellScreen modelData

    readonly property string screenName: root.modelData.name
    property bool open: Panels.settingsScreen === root.screenName

    // Page list: rail groups, icons and the QML file behind each entry.
    readonly property var pages: [
        {
            id: "appearance",
            label: "оформление",
            icon: "sun",
            group: "оболочка",
            hint: "тема, анимации, иконки",
            page: "AppearancePage"
        },
        {
            id: "wallpaper",
            label: "обои",
            icon: "image",
            group: "оболочка",
            hint: "картинки для ночи и дня",
            page: "WallpaperPage"
        },
        {
            id: "bar",
            label: "панель",
            icon: "layout",
            group: "оболочка",
            hint: "высота нижней панели",
            page: "BarPage"
        },
        {
            id: "sound",
            label: "звук",
            icon: "volume",
            group: "оболочка",
            hint: "громкость и микрофон",
            page: "SoundPage"
        },
        {
            id: "notifications",
            label: "уведомления",
            icon: "bell",
            group: "оболочка",
            hint: "не беспокоить и история",
            page: "NotificationsPage"
        },
        {
            id: "network",
            label: "сеть",
            icon: "wifi",
            group: "система",
            hint: "wi-fi и устройства",
            page: "NetworkPage"
        },
        {
            id: "bluetooth",
            label: "bluetooth",
            icon: "bluetooth",
            group: "система",
            hint: "адаптер и устройства",
            page: "BluetoothPage"
        },
        {
            id: "power",
            label: "питание",
            icon: "battery",
            group: "система",
            hint: "блокировка, таймауты, ночной свет",
            page: "PowerPage"
        },
        {
            id: "updates",
            label: "обновления",
            icon: "restart",
            group: "система",
            hint: "поколения, nixpkgs и сборка",
            page: "UpdatesPage"
        },
        {
            id: "about",
            label: "о системе",
            icon: "tank",
            group: "система",
            hint: "версии, железо, композитор",
            page: "AboutPage"
        }
    ]

    readonly property string currentId: {
        for (const page of root.pages) {
            if (page.id === Panels.settingsPage)
                return page.id;
        }
        return root.pages[0].id;
    }
    readonly property var current: root.pages.find(page => page.id === root.currentId) ?? root.pages[0]
    readonly property int currentIndex: root.pages.findIndex(page => page.id === root.currentId)

    function stepPage(delta: int): void {
        if (root.pages.length === 0)
            return;
        const next = (root.currentIndex + delta + root.pages.length) % root.pages.length;
        Panels.settingsPage = root.pages[next].id;
    }

    readonly property int railWidth: 216
    readonly property int windowWidth: Math.max(560,
        Math.min(1040, root.modelData.width - Theme.s4 * 6))
    readonly property int windowHeight: Math.max(400,
        Math.min(700, root.modelData.height - Theme.s4 * 6))

    screen: root.modelData
    visible: root.open

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    implicitWidth: root.modelData.width
    implicitHeight: root.modelData.height
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "quickshell:mew-settings-app"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Scrim: a click outside the plate closes the app, like every popup.
    Rectangle {
        anchors.fill: parent
        color: Theme.alpha(Theme.scrim, 0.74)

        MouseArea {
            anchors.fill: parent
            onClicked: Panels.closeAll()
        }
    }

    Item {
        id: frame

        // The plate climbs the last few pixels in steps, same grammar as the
        // popups: integer moves, no easing curves.
        property int lift: 0

        x: Math.round((parent.width - width) / 2)
        y: Math.round((parent.height - height) / 2) - (Theme.motion ? root.liftValue : 0)
        width: root.windowWidth
        height: root.windowHeight

        PixelPanel {
            anchors.fill: parent
            fillColor: Theme.plate
            borderColor: Theme.line
            borderWidth: Theme.border
            notch: Theme.notch
            showShadow: true
            shadowColor: Theme.shadow
            shadowOffset: Theme.border
        }

        Item {
            id: body

            anchors.fill: parent
            anchors.margins: Theme.border

            // ---- title bar -------------------------------------------------
            Item {
                id: topBar

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: 44

                PixelIcon {
                    id: gear

                    anchors.left: parent.left
                    anchors.leftMargin: Theme.s3
                    anchors.verticalCenter: parent.verticalCenter
                    name: "gear"
                    color: Theme.accent
                    pixelSize: 2
                }

                PixelText {
                    id: titleText

                    anchors.left: gear.right
                    anchors.leftMargin: Theme.s2
                    anchors.verticalCenter: parent.verticalCenter
                    text: "настройки"
                    family: Theme.headingFont
                    pixelSize: Theme.title
                    bold: true
                    color: Theme.text
                }

                PixelText {
                    anchors.left: titleText.right
                    anchors.leftMargin: Theme.s2
                    anchors.verticalCenter: parent.verticalCenter
                    text: "mew.aqua"
                    family: Theme.monoFont
                    pixelSize: Theme.micro
                    color: Theme.disabled
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.s3
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.s2

                    KeyCap {
                        text: "esc"
                    }

                    PixelButton {
                        width: 28
                        height: Theme.control
                        icon: "close"
                        onClicked: Panels.closeAll()
                    }
                }

                Rule {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                }
            }

            // ---- rail ------------------------------------------------------
            Item {
                id: rail

                anchors.left: parent.left
                anchors.top: topBar.bottom
                anchors.topMargin: Theme.border
                anchors.bottom: parent.bottom
                width: root.railWidth

                Rectangle {
                    anchors.fill: parent
                    color: Theme.alpha(Theme.canvas, 0.55)
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: Theme.border
                    color: Theme.line
                }

                Flickable {
                    id: navView

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.topMargin: Theme.s2
                    anchors.bottom: railFoot.top
                    anchors.bottomMargin: Theme.s2
                    contentWidth: width
                    contentHeight: navColumn.height
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: navColumn

                        width: navView.width

                        Repeater {
                            model: root.pages

                            delegate: Item {
                                id: navItem

                                required property var modelData
                                required property int index

                                readonly property bool active: modelData.id === root.currentId
                                readonly property bool showsGroup: index === 0
                                    || root.pages[index - 1].group !== modelData.group
                                readonly property bool hovered: navMouse.containsMouse

                                width: navColumn.width
                                height: (navItem.showsGroup ? 26 : 0) + Theme.listRow

                                PixelText {
                                    x: Theme.s3
                                    y: 6
                                    visible: navItem.showsGroup
                                    text: navItem.showsGroup ? navItem.modelData.group : ""
                                    family: Theme.monoFont
                                    pixelSize: Theme.micro
                                    color: Theme.disabled
                                }

                                Item {
                                    id: railHit

                                    y: navItem.showsGroup ? 26 : 0
                                    width: parent.width
                                    height: Theme.listRow

                                    Rectangle {
                                        anchors.fill: parent
                                        color: navItem.active
                                            ? Theme.alpha(Theme.accent, 0.16)
                                            : navItem.hovered ? Theme.raised : "transparent"

                                        Behavior on color {
                                            enabled: Theme.motion
                                            ColorAnimation { duration: Theme.animFast }
                                        }
                                    }

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        width: Theme.border
                                        color: Theme.signal
                                        visible: navItem.active
                                    }

                                    PixelIcon {
                                        id: navIcon

                                        anchors.left: parent.left
                                        anchors.leftMargin: Theme.s3
                                        anchors.verticalCenter: parent.verticalCenter
                                        name: navItem.modelData.icon
                                        color: navItem.active ? Theme.signal : Theme.muted
                                        accent: navItem.active ? Theme.signal : Theme.accent
                                        pixelSize: 2
                                    }

                                    PixelText {
                                        anchors.left: navIcon.right
                                        anchors.leftMargin: Theme.s2
                                        anchors.right: parent.right
                                        anchors.rightMargin: Theme.s2
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: navItem.modelData.label
                                        pixelSize: Theme.body
                                        bold: navItem.active
                                        color: navItem.active ? Theme.text : Theme.muted
                                        elide: Text.ElideRight
                                    }

                                    MouseArea {
                                        id: navMouse

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Panels.settingsPage = navItem.modelData.id
                                    }
                                }
                            }
                        }
                    }
                }

                Item {
                    id: railFoot

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: Theme.s2
                    height: footColumn.height

                    Column {
                        id: footColumn

                        width: parent.width
                        spacing: Theme.s1

                        Rule {
                            width: parent.width
                        }

                        PixelText {
                            width: parent.width
                            text: (Settings.themeMode === "day" ? "день" : "ночь")
                                + " · " + root.modelData.width + "×" + root.modelData.height
                            family: Theme.monoFont
                            pixelSize: Theme.micro
                            color: Theme.disabled
                        }

                        PixelText {
                            width: parent.width
                            text: "↑ ↓ — страницы"
                            family: Theme.monoFont
                            pixelSize: Theme.micro
                            color: Theme.disabled
                        }
                    }
                }
            }

            // ---- page ------------------------------------------------------
            Item {
                id: content

                anchors.left: rail.right
                anchors.right: parent.right
                anchors.top: rail.top
                anchors.bottom: parent.bottom

                Item {
                    id: pageHead

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    height: 60

                    PixelText {
                        id: pageTitle

                        anchors.left: parent.left
                        anchors.leftMargin: Theme.s4
                        anchors.bottom: pageHint.top
                        anchors.bottomMargin: Theme.s1
                        text: root.current.label
                        family: Theme.headingFont
                        pixelSize: Theme.clock
                        bold: true
                        color: Theme.text
                    }

                    PixelText {
                        id: pageHint

                        anchors.left: parent.left
                        anchors.leftMargin: Theme.s4
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: Theme.s2
                        text: root.current.hint
                        family: Theme.monoFont
                        pixelSize: Theme.micro
                        color: Theme.muted
                    }

                    PixelText {
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.s4
                        anchors.verticalCenter: parent.verticalCenter
                        text: (root.currentIndex + 1) + " / " + root.pages.length
                        family: Theme.monoFont
                        pixelSize: Theme.micro
                        color: Theme.disabled
                    }

                    Rule {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                    }
                }

                Flickable {
                    id: view

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: pageHead.bottom
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: Theme.s4
                    anchors.rightMargin: Theme.s4 - Theme.border
                    anchors.topMargin: Theme.s3
                    anchors.bottomMargin: Theme.s3
                    contentWidth: width
                    contentHeight: loader.height
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Loader {
                        id: loader

                        width: view.width - Theme.s2
                        height: item ? item.implicitHeight : 0
                        source: "pages/" + root.current.page + ".qml"
                    }

                    onContentHeightChanged: {
                        if (contentY > contentHeight - height)
                            contentY = Math.max(0, contentHeight - height);
                    }
                }

                // A track item, not anchors on the bar itself: the bar owns
                // its own y, the track owns the placement.
                Item {
                    id: scrollTrack

                    anchors.right: parent.right
                    anchors.rightMargin: Theme.s1
                    anchors.top: view.top
                    width: Theme.border
                    height: view.height

                    PixelScrollBar {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        flickable: view
                    }
                }

                Connections {
                    target: root

                    function onCurrentIdChanged(): void {
                        view.contentY = 0;
                    }
                }
            }

            Item {
                anchors.fill: parent
                focus: root.open
                Keys.onEscapePressed: Panels.closeAll()
                Keys.onUpPressed: root.stepPage(-1)
                Keys.onDownPressed: root.stepPage(1)
            }
        }
    }

    // Height of the lift used by the reveal, 0 when motion is off.
    property int liftValue: Theme.motion ? frame.lift : 0

    SequentialAnimation {
        id: reveal

        PropertyAction { target: frame; property: "lift"; value: 8 }
        PauseAnimation { duration: 45 }
        PropertyAction { target: frame; property: "lift"; value: 3 }
        PauseAnimation { duration: 45 }
        PropertyAction { target: frame; property: "lift"; value: 0 }
    }

    onOpenChanged: {
        if (!root.open || !Theme.motion) {
            frame.lift = 0;
            return;
        }
        frame.lift = 8;
        reveal.restart();
    }
}
