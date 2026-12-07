import Quickshell
import Quickshell.Widgets
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

PixelPopup {
    id: root

    open: Panels.launcherScreen === root.screenName
    panelWidth: 620
    panelHeight: 520
    panelNamespace: "quickshell:mew-launcher"
    onCloseRequested: Panels.closeAll()

    readonly property var terminalCommand: {
        const raw = Quickshell.env("TERMINAL") || "foot";
        return raw.split(/\s+/).filter(part => part !== "").concat(["-e"]);
    }

    property string query: ""
    property int currentIndex: 0

    readonly property var allEntries: {
        const values = DesktopEntries.applications?.values ?? [];
        const out = [];
        const count = values.length ?? 0;
        for (let i = 0; i < count; i++) {
            const entry = values[i];
            if (entry && !entry.noDisplay)
                out.push(entry);
        }
        return out;
    }

    readonly property var results: {
        const q = root.query.toLowerCase().trim();
        if (q === "") {
            return root.allEntries.slice().sort((a, b) => a.name.localeCompare(b.name));
        }

        const scored = [];
        for (const entry of root.allEntries) {
            const score = root.scoreEntry(entry, q);
            if (score > 0)
                scored.push({ entry: entry, score: score });
        }
        scored.sort((a, b) => b.score - a.score || a.entry.name.localeCompare(b.entry.name));
        return scored.map(match => match.entry);
    }

    function matchQuality(text: string, q: string): int {
        if (q === "")
            return 1;
        if (text === q)
            return 100;
        if (text.startsWith(q))
            return 80;
        const at = text.indexOf(q);
        if (at > 0) {
            const prev = text.charAt(at - 1);
            if (" -_.,:;()[]/".indexOf(prev) !== -1)
                return 60;
            return 40;
        }
        let pos = 0;
        let gaps = 0;
        for (let i = 0; i < q.length; i++) {
            const found = text.indexOf(q.charAt(i), pos);
            if (found === -1)
                return 0;
            gaps += found - pos;
            pos = found + 1;
        }
        return Math.max(1, 20 - gaps);
    }

    function fieldScore(text, q: string, weight: int, minQuality: int): int {
        const quality = root.matchQuality(String(text ?? "").toLowerCase(), q);
        return quality >= minQuality ? quality * weight : 0;
    }

    function scoreEntry(entry, q: string): int {
        let score = root.fieldScore(entry.name, q, 3, 1);
        score = Math.max(score, root.fieldScore(entry.genericName, q, 2, 20));
        score = Math.max(score, root.fieldScore(entry.id, q, 1, 40));
        score = Math.max(score, root.fieldScore(entry.comment, q, 1, 40));
        const keywords = entry.keywords ?? [];
        const count = keywords.length ?? 0;
        for (let i = 0; i < count; i++)
            score = Math.max(score, root.fieldScore(keywords[i], q, 2, 20));
        if (score > 0)
            score += Math.max(0, 20 - String(entry.name ?? "").length);
        return score;
    }

    function moveFocus(delta: int): void {
        if (root.results.length === 0)
            return;
        root.currentIndex = Math.max(0, Math.min(root.results.length - 1,
            root.currentIndex + delta));
        list.positionViewAtIndex(root.currentIndex, ListView.Contain);
    }

    function activate(index: int): void {
        const entry = root.results[index];
        if (!entry)
            return;
        Panels.closeAll();
        if (entry.runInTerminal) {
            Quickshell.execDetached({
                command: root.terminalCommand.concat(entry.command),
                workingDirectory: entry.workingDirectory
            });
        } else {
            entry.execute();
        }
    }

    onOpenChanged: {
        if (!root.open)
            return;
        root.query = "";
        root.currentIndex = 0;
        search.text = "";
        focusTimer.restart();
    }

    onResultsChanged: {
        if (root.currentIndex >= root.results.length)
            root.currentIndex = Math.max(0, root.results.length - 1);
    }

    Timer {
        id: focusTimer
        interval: 40
        onTriggered: search.forceFocus()
    }

    PanelTitle {
        id: header

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        title: "запуск"
        icon: "tank"
        meta: root.results.length + "/" + root.allEntries.length
    }

    PixelInput {
        id: search

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.topMargin: Theme.s3
        placeholder: "найти приложение..."

        onTextChanged: {
            root.query = text;
            root.currentIndex = 0;
        }

        onAccepted: root.activate(root.currentIndex)
        onUpPressed: root.moveFocus(-1)
        onDownPressed: root.moveFocus(1)
        onEscapePressed: Panels.closeAll()
    }

    Item {
        id: listBox

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: search.bottom
        anchors.topMargin: Theme.s2
        anchors.bottom: footer.top
        anchors.bottomMargin: Theme.s2

        ListView {
            id: list

            anchors.fill: parent
            clip: true
            currentIndex: root.currentIndex
            model: root.results
            boundsBehavior: Flickable.StopAtBounds

            delegate: Item {
                id: row

                required property var modelData
                required property int index

                readonly property bool selected: index === root.currentIndex
                property bool hovered: false

                width: list.width
                height: Theme.listRow

                Rectangle {
                    anchors.fill: parent
                    color: row.selected || row.hovered ? Theme.raised : "transparent"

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
                    color: Theme.accent
                    visible: row.selected
                }

                Item {
                    id: iconBox

                    anchors.left: parent.left
                    anchors.leftMargin: Theme.s2
                    anchors.verticalCenter: parent.verticalCenter
                    width: 20
                    height: 20

                    AppIcon {
                        id: appIcon

                        anchors.centerIn: parent
                        size: 20
                        appId: row.modelData.id ?? ""
                        source: (row.modelData.icon ?? "") !== ""
                            ? Quickshell.iconPath(row.modelData.icon, true)
                            : ""
                    }

                    PixelIcon {
                        anchors.centerIn: parent
                        visible: (row.modelData.icon ?? "") === "" && !appIcon.hasIcon
                        name: "fish"
                        color: Theme.accent
                        accent: Theme.dot
                        pixelSize: 2
                    }
                }

                Column {
                    anchors.left: iconBox.right
                    anchors.leftMargin: Theme.s2
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.s2
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    PixelText {
                        width: parent.width
                        text: row.modelData.name ?? ""
                        pixelSize: Theme.body
                        bold: row.selected
                        color: Theme.text
                        elide: Text.ElideRight
                    }

                    PixelText {
                        width: parent.width
                        visible: (row.modelData.genericName ?? "") !== ""
                            || (row.modelData.comment ?? "") !== ""
                        text: row.modelData.genericName || row.modelData.comment || ""
                        pixelSize: Theme.micro
                        color: Theme.muted
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: {
                        row.hovered = true;
                        root.currentIndex = row.index;
                    }
                    onExited: row.hovered = false
                    onClicked: root.activate(row.index)
                }
            }

            EmptyState {
                anchors.centerIn: parent
                visible: root.results.length === 0
                icon: "fish"
                title: root.query === "" ? "тут пусто" : "mew?"
                hint: root.query === "" ? "ни одного приложения" : "ничего не нашлось"
            }
        }

        Item {
            anchors.right: parent.right
            anchors.rightMargin: -Theme.s1
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Theme.border

            PixelScrollBar {
                anchors.left: parent.left
                anchors.right: parent.right
                flickable: list
            }
        }
    }

    Item {
        id: footer

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 16

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.s1

            KeyCap { text: "enter" }

            PixelText {
                anchors.verticalCenter: parent.verticalCenter
                text: "открыть"
                pixelSize: Theme.micro
                color: Theme.muted
            }

            Item { width: Theme.s2; height: 1 }

            KeyCap { text: "esc" }

            PixelText {
                anchors.verticalCenter: parent.verticalCenter
                text: "закрыть"
                pixelSize: Theme.micro
                color: Theme.muted
            }
        }
    }
}
