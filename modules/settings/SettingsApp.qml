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
    // The plate sinks back out the way it climbed in; the surface stays up
    // for the two steps of the fall.
    property bool closing: false
    // Wiping every preference needs a second press, like clearing the
    // notifications; the ask expires so a stray click cannot linger.
    property bool confirmReset: false

    // Page list: rail groups, icons and the QML file behind each entry.
    readonly property var pages: [
        {
            id: "appearance",
            label: "оформление",
            icon: "sun",
            group: "оболочка",
            hint: "тема, анимации, иконки",
            keywords: "день ночь расписание тема по расписанию 24 часа формат анимации движение системные темы matugen иконки пиксельные",
            page: "AppearancePage"
        },
        {
            id: "wallpaper",
            label: "обои",
            icon: "image",
            group: "оболочка",
            hint: "картинки для ночи и дня",
            keywords: "обои картинка ночь день папка pictures wallpapers перетащить",
            page: "WallpaperPage"
        },
        {
            id: "bar",
            label: "панель",
            icon: "layout",
            group: "оболочка",
            hint: "высота нижней панели",
            keywords: "панель бар высота кот кромка рыбы скрыть показать mod+p",
            page: "BarPage"
        },
        {
            id: "widgets",
            label: "виджеты",
            icon: "clock",
            group: "оболочка",
            hint: "карточки на рабочем столе",
            keywords: "виджеты рабочий стол карточки часы таймер календарь погода солнце система скрыть показать вернуть раскладку сетка",
            page: "WidgetsPage"
        },
        {
            id: "sound",
            label: "звук",
            icon: "volume",
            group: "оболочка",
            hint: "громкость и микрофон",
            keywords: "звук громкость микрофон выход вход устройство по умолчанию mute выключить звук wpctl pactl",
            page: "SoundPage"
        },
        {
            id: "notifications",
            label: "уведомления",
            icon: "bell",
            group: "оболочка",
            hint: "не беспокоить и история",
            keywords: "уведомления днд не беспокоить режим история очистить тосты",
            page: "NotificationsPage"
        },
        {
            id: "network",
            label: "сеть",
            icon: "wifi",
            group: "система",
            hint: "wi-fi и устройства",
            keywords: "сеть wi-fi wifi вайфай беспроводная подключение пароль ключ сети устройства networkmanager",
            page: "NetworkPage"
        },
        {
            id: "bluetooth",
            label: "bluetooth",
            icon: "bluetooth",
            group: "система",
            hint: "адаптер и устройства",
            keywords: "bluetooth блютуз адаптер поиск устройств сопряжение наушники",
            page: "BluetoothPage"
        },
        {
            id: "weather",
            label: "погода",
            icon: "sun",
            group: "система",
            hint: "сейчас и на три дня",
            keywords: "погода прогноз температура дождь снег ветер влажность город wttr",
            page: "WeatherPage"
        },
        {
            id: "power",
            label: "питание",
            icon: "battery",
            group: "система",
            hint: "блокировка, таймауты, ночной свет",
            keywords: "питание блокировка экран лок таймаут гаснет кафеин ночной свет яркость батарея заряд профиль производительность энергосбережение",
            page: "PowerPage"
        },
        {
            id: "updates",
            label: "обновления",
            icon: "restart",
            group: "система",
            hint: "система и обновления пакетов",
            keywords: "обновления поколения сборка flake lock nixos nixpkgs nix pacman yay arch проверить обновить пересобрать пакеты",
            page: "UpdatesPage"
        },
        {
            id: "about",
            label: "о системе",
            icon: "tank",
            group: "система",
            hint: "версии, железо, композитор",
            keywords: "о системе версии железо композитор niri нагрузка cpu ram память процессор настройки экспорт копия сброс сбросить",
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

    // Search filters the rail by label, hint and the words each page carries.
    // Empty query keeps the full list and the old arrow behaviour.
    property string query: ""

    // Rows of the page that is currently loaded: { label, y }. Filled by
    // rebuildRowIndex() so a search can also point inside a page.
    property var rowIndex: []

    readonly property var rowMatches: {
        const q = root.fold(root.query.trim());
        if (q === "")
            return [];
        const words = q.split(/\s+/);
        return root.rowIndex.filter(row => {
            const hay = root.fold(row.label);
            return words.every(word => hay.includes(word));
        });
    }

    function rebuildRowIndex(): void {
        const page = loader.item;
        if (!page) {
            root.rowIndex = [];
            return;
        }
        const found = [];
        function walk(node) {
            const kids = node.children ?? [];
            for (let i = 0; i < kids.length; i++) {
                const child = kids[i];
                if (!child || child.visible === false)
                    continue;
                if (typeof child.label === "string" && child.label !== ""
                        && child.height > 0) {
                    const pos = child.mapToItem(page, 0, 0);
                    if (pos)
                        found.push({ label: child.label, y: Math.round(pos.y) });
                }
                walk(child);
            }
        }
        walk(page);
        found.sort((a, b) => a.y - b.y);
        root.rowIndex = found;
    }

    function jumpToRow(row: var): void {
        const maxY = Math.max(0, view.contentHeight - view.height);
        view.contentY = Math.max(0, Math.min(row.y - Theme.s1, maxY));
    }

    // Drag offset of the plate from its centred spot; reset when closed.
    property real dragX: 0
    property real dragY: 0

    function fold(text: string): string {
        return String(text).toLowerCase().replace(/ё/g, "е");
    }

    readonly property var filteredPages: {
        const q = root.fold(root.query.trim());
        if (q === "")
            return root.pages;
        const words = q.split(/\s+/);
        return root.pages.filter(page => {
            const hay = root.fold(page.label + " " + page.group + " " + page.hint
                + " " + (page.keywords ?? ""));
            return words.every(word => hay.includes(word));
        });
    }

    function stepPage(delta: int): void {
        const list = root.filteredPages;
        if (list.length === 0)
            return;
        let index = list.findIndex(page => page.id === root.currentId);
        if (index < 0)
            index = delta < 0 ? 0 : -1;
        const next = (index + delta + list.length) % list.length;
        Panels.settingsPage = list[next].id;
    }

    readonly property int railWidth: 216
    readonly property int windowWidth: Math.max(560,
        Math.min(1040, root.modelData.width - Theme.s4 * 6))
    readonly property int windowHeight: Math.max(400,
        Math.min(700, root.modelData.height - Theme.s4 * 6))

    screen: root.modelData
    visible: root.open || root.closing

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

        x: Math.round((parent.width - width) / 2) + root.dragX
        y: Math.round((parent.height - height) / 2) - (Theme.motion ? root.liftValue : 0) + root.dragY
        width: root.windowWidth
        height: root.windowHeight

        // Swallow clicks on the plate so they never reach the scrim below.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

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

                MouseArea {
                    id: dragArea

                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    cursorShape: Qt.SizeAllCursor
                    property real startX: 0
                    property real startY: 0
                    property real startDragX: 0
                    property real startDragY: 0

                    onPressed: mouse => {
                        const p = mapToItem(null, mouse.x, mouse.y);
                        startX = p.x;
                        startY = p.y;
                        startDragX = root.dragX;
                        startDragY = root.dragY;
                    }
                    onPositionChanged: mouse => {
                        if (!pressed)
                            return;
                        const p = mapToItem(null, mouse.x, mouse.y);
                        // Keep the plate on the screen: its centered spot has
                        // half the leftover space as room on every side.
                        const roomX = Math.max(0, Math.floor((root.modelData.width
                            - root.windowWidth) / 2) - Theme.s2);
                        const roomY = Math.max(0, Math.floor((root.modelData.height
                            - root.windowHeight) / 2) - Theme.s2);
                        root.dragX = Math.max(-roomX, Math.min(roomX,
                            startDragX + p.x - startX));
                        root.dragY = Math.max(-roomY, Math.min(roomY,
                            startDragY + p.y - startY));
                    }
                    // Double-click on the title bar puts the plate back in
                    // the middle.
                    onDoubleClicked: {
                        root.dragX = 0;
                        root.dragY = 0;
                    }
                }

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

                PixelInput {
                    id: search

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.leftMargin: Theme.s2
                    anchors.rightMargin: Theme.s2
                    anchors.topMargin: Theme.s2
                    height: 36
                    placeholder: "поиск по настройкам"

                    onTextChanged: root.query = text
                    onAccepted: {
                        if (root.rowMatches.length > 0) {
                            root.jumpToRow(root.rowMatches[0]);
                            return;
                        }
                        if (root.filteredPages.length > 0) {
                            Panels.settingsPage = root.filteredPages[0].id;
                            search.text = "";
                        }
                    }
                    onEscapePressed: {
                        if (search.text !== "")
                            search.text = "";
                        else
                            Panels.closeAll();
                    }
                    onUpPressed: root.stepPage(-1)
                    onDownPressed: root.stepPage(1)
                }

                Flickable {
                    id: navView

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: search.bottom
                    anchors.topMargin: Theme.s1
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
                            model: root.filteredPages

                            delegate: Item {
                                id: navItem

                                required property var modelData
                                required property int index

                                readonly property bool active: modelData.id === root.currentId
                                readonly property bool showsGroup: index === 0
                                    || root.filteredPages[index - 1].group !== modelData.group
                                readonly property bool hovered: navMouse.containsMouse

                                width: navColumn.width
                                height: (navItem.showsGroup ? 26 : 0) + Theme.listRow

                                // Group header with a rule running out to the
                                // rail edge: the two halves of the list read as
                                // groups instead of one long column.
                                PixelText {
                                    id: groupLabel

                                    x: Theme.s3
                                    y: 6
                                    visible: navItem.showsGroup
                                    text: navItem.showsGroup ? navItem.modelData.group : ""
                                    family: Theme.monoFont
                                    pixelSize: Theme.micro
                                    color: Theme.muted
                                }

                                Rule {
                                    visible: navItem.showsGroup
                                    x: groupLabel.x + groupLabel.width + Theme.s2
                                    y: groupLabel.y
                                        + Math.round((groupLabel.height - height) / 2)
                                    width: Math.max(0, navItem.width - x - Theme.s3)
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

                        // Matches inside the open page: a query like «микрофон»
                        // finds the row even when no page title contains it.
                        Column {
                            width: navColumn.width
                            visible: root.query.trim() !== "" && root.rowMatches.length > 0
                            height: visible ? implicitHeight : 0

                            Item {
                                width: parent.width
                                height: visible ? 26 : 0

                                PixelText {
                                    id: rowGroupLabel

                                    x: Theme.s3
                                    y: 6
                                    text: "на странице"
                                    family: Theme.monoFont
                                    pixelSize: Theme.micro
                                    color: Theme.muted
                                }

                                Rule {
                                    x: rowGroupLabel.x + rowGroupLabel.width + Theme.s2
                                    y: rowGroupLabel.y
                                        + Math.round((rowGroupLabel.height - height) / 2)
                                    width: Math.max(0, parent.width - x - Theme.s3)
                                }
                            }

                            Repeater {
                                model: root.rowMatches

                                delegate: Item {
                                    id: rowHit

                                    required property var modelData

                                    readonly property bool hovered: rowMouse.containsMouse

                                    width: navColumn.width
                                    height: Theme.listRow / 2 + Theme.s1

                                    Rectangle {
                                        anchors.fill: parent
                                        color: rowHit.hovered ? Theme.raised : "transparent"

                                        Behavior on color {
                                            enabled: Theme.motion
                                            ColorAnimation { duration: Theme.animFast }
                                        }
                                    }

                                    PixelText {
                                        anchors.left: parent.left
                                        anchors.leftMargin: Theme.s3
                                        anchors.right: parent.right
                                        anchors.rightMargin: Theme.s2
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: rowHit.modelData.label
                                        pixelSize: Theme.micro
                                        color: Theme.text
                                        elide: Text.ElideRight
                                    }

                                    MouseArea {
                                        id: rowMouse

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.jumpToRow(rowHit.modelData)
                                    }
                                }
                            }
                        }

                        Item {
                            visible: root.filteredPages.length === 0
                                && root.rowMatches.length === 0
                            width: navColumn.width
                            height: 48

                            PixelText {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: Theme.s3
                                anchors.rightMargin: Theme.s3
                                anchors.verticalCenter: parent.verticalCenter
                                text: "ничего не нашлось"
                                pixelSize: Theme.micro
                                color: Theme.muted
                                horizontalAlignment: Text.AlignHCenter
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

                        Timer {
                            id: resetTimer

                            interval: 3000
                            onTriggered: root.confirmReset = false
                        }

                        Rule {
                            width: parent.width
                        }

                        PixelText {
                            width: parent.width
                            text: (Settings.themeMode === "day" ? "день" : "ночь")
                                + " · " + root.modelData.width + "×" + root.modelData.height
                            family: Theme.monoFont
                            pixelSize: Theme.micro
                            color: Theme.muted
                        }

                        PixelText {
                            width: parent.width
                            text: "↑ ↓ — страницы · / — поиск"
                            family: Theme.monoFont
                            pixelSize: Theme.micro
                            color: Theme.muted
                        }

                        PixelButton {
                            width: parent.width
                            height: 24
                            text: root.confirmReset ? "точно сбросить?" : "сбросить настройки"
                            active: root.confirmReset
                            onClicked: {
                                if (!root.confirmReset) {
                                    root.confirmReset = true;
                                    resetTimer.restart();
                                    return;
                                }
                                root.confirmReset = false;
                                resetTimer.stop();
                                Settings.resetToDefaults();
                            }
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

                        onLoaded: root.rebuildRowIndex()
                    }

                    onContentHeightChanged: {
                        if (contentY > contentHeight - height)
                            contentY = Math.max(0, contentHeight - height);
                        root.rebuildRowIndex();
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
                Keys.onPressed: event => {
                    const slash = event.text === "/" || event.key === Qt.Key_Slash;
                    const ctrlF = event.key === Qt.Key_F
                        && (event.modifiers & Qt.ControlModifier);
                    if (slash || ctrlF) {
                        search.forceFocus();
                        event.accepted = true;
                    }
                }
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

    SequentialAnimation {
        id: collapse

        PropertyAction { target: frame; property: "lift"; value: 0 }
        PauseAnimation { duration: 45 }
        PropertyAction { target: frame; property: "lift"; value: 3 }
        PauseAnimation { duration: 45 }
        PropertyAction { target: frame; property: "lift"; value: 8 }
        ScriptAction { script: root.finishClose() }
    }

    function finishClose(): void {
        root.closing = false;
        frame.lift = 0;
        search.text = "";
        root.dragX = 0;
        root.dragY = 0;
    }

    onOpenChanged: {
        if (root.open) {
            collapse.stop();
            root.closing = false;
            if (!Theme.motion) {
                frame.lift = 0;
                return;
            }
            frame.lift = 8;
            reveal.restart();
            return;
        }
        if (!Theme.motion || !root.visible) {
            root.finishClose();
            return;
        }
        reveal.stop();
        root.closing = true;
        collapse.restart();
    }
}
