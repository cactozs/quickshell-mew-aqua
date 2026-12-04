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

    Column {
        anchors.fill: parent
        spacing: 10

        Row {
            width: parent.width
            spacing: 10

            PixelIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "paw"
                color: Theme.p.pink
                accent: Theme.p.aqua
                pixelSize: 2
            }

            PixelText {
                anchors.verticalCenter: parent.verticalCenter
                text: "лаунчер"
                family: Theme.displayFont
                pixelSize: Theme.textLarge
                color: Theme.p.text
            }

            Item {
                width: 1
                height: 1
            }
        }

        PixelInput {
            id: search

            width: parent.width
            placeholder: "найти приложение..."
            accent: Theme.p.pink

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
            width: parent.width
            height: parent.height - 100

            PixelPanel {
                anchors.fill: parent
                notch: 4
                borderWidth: 2
                padding: 0
                showShadow: false
                showHighlight: false
                fillColor: Theme.p.deepest
                borderColor: Theme.p.outline
            }

            ListView {
                id: list

                anchors.fill: parent
                anchors.margins: 6
                clip: true
                spacing: 4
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
                    height: 48

                    Rectangle {
                        anchors.fill: parent
                        color: row.selected ? Theme.alpha(Theme.p.pink, 0.18)
                            : row.hovered ? Theme.alpha(Theme.p.aqua, 0.1)
                            : "transparent"
                        border.width: row.selected ? 2 : 0
                        border.color: row.selected ? Theme.p.pink : "transparent"
                    }

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 10

                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 28
                            height: 28

                            Image {
                                anchors.centerIn: parent
                                source: Quickshell.iconPath(row.modelData.icon ?? "", true)
                                width: 24
                                height: 24
                                sourceSize.width: 24
                                sourceSize.height: 24
                                smooth: !Settings.pixelIcons
                                mipmap: false
                                antialiasing: false
                                fillMode: Image.PreserveAspectFit
                                visible: (row.modelData.icon ?? "") !== ""
                                cache: true
                            }

                            PixelIcon {
                                anchors.centerIn: parent
                                visible: (row.modelData.icon ?? "") === ""
                                name: "fish"
                                color: Theme.p.aqua
                                accent: Theme.p.pink
                                pixelSize: 2
                            }
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 90
                            spacing: 2

                            PixelText {
                                width: parent.width
                                text: row.modelData.name ?? ""
                                pixelSize: 12
                                bold: row.selected
                                color: row.selected ? Theme.p.text : Theme.p.text
                                elide: Text.ElideRight
                            }

                            PixelText {
                                width: parent.width
                                visible: (row.modelData.genericName ?? "") !== ""
                                    || (row.modelData.comment ?? "") !== ""
                                text: row.modelData.genericName || row.modelData.comment || ""
                                pixelSize: 10
                                color: Theme.p.muted
                                elide: Text.ElideRight
                            }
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

                PixelText {
                    anchors.centerIn: parent
                    visible: root.results.length === 0
                    text: "mew? ничего не нашлось"
                    pixelSize: 14
                    color: Theme.p.muted
                }
            }
        }

        Row {
            width: parent.width
            spacing: 8

            PixelText {
                text: root.results.length + "/" + root.allEntries.length
                pixelSize: 10
                color: Theme.p.muted
            }

            Item {
                width: parent.width - 200
                height: 1
            }

            PixelText {
                text: "enter открыть   esc закрыть"
                pixelSize: 10
                color: Theme.p.muted
            }
        }
    }
}
