import QtQuick
import Quickshell
import Quickshell.Io
import "../../../components"
import "../../../theme"

// Updates: what pacman would install right now. Read-only until the user
// presses the update row, which opens a real terminal on `sudo pacman -Syu`.
Column {
    id: root

    width: parent ? parent.width : implicitWidth
    spacing: Theme.s3

    property var packages: []
    property bool checking: false
    property bool checked: false

    function check(): void {
        if (checkProc.running)
            return;
        root.checking = true;
        root.checked = false;
        checkProc.running = true;
    }

    function update(): void {
        Quickshell.execDetached(["foot", "-e", "sh", "-lc", "sudo pacman -Syu"]);
    }

    Component.onCompleted: root.check()

    Process {
        id: checkProc

        command: ["sh", "-c",
            "command -v checkupdates >/dev/null 2>&1 && checkupdates; "
            + "pacman -Qu 2>/dev/null || true"]

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n").filter(line => line.trim() !== "");
                const list = [];
                for (const line of lines) {
                    const parts = line.trim().split(/\s+/);
                    list.push({
                        name: parts[0] ?? "",
                        old: parts[1] ?? "",
                        next: parts[3] ?? ""
                    });
                }
                root.packages = list;
            }
        }

        onExited: {
            root.checking = false;
            root.checked = true;
            if (!root.packages || root.packages.length === undefined)
                root.packages = [];
        }
    }

    SettingsCard {
        width: root.width
        title: "система"

        Column {
            width: parent.width

            InfoRow {
                width: parent.width
                label: "пакетов к обновлению"
                icon: "restart"
                value: root.checking ? "проверяю…"
                    : root.packages.length === 0 ? "всё свежее"
                    : root.packages.length + " шт."
            }

            Row {
                x: Theme.s2
                height: Theme.listRow
                spacing: Theme.s1

                PixelButton {
                    width: 108
                    height: Theme.control
                    text: root.checking ? "проверяю…" : "проверить"
                    onClicked: root.check()
                }

                PixelButton {
                    width: 132
                    height: Theme.control
                    text: "обновить"
                    active: root.packages.length > 0
                    onClicked: root.update()
                }
            }

            CardNote {
                width: parent.width
                text: "«обновить» открывает foot и запускает sudo pacman -Syu: "
                    + "пароль спрашивает сам pacman, оболочка его не видит"
            }
        }
    }

    SettingsCard {
        width: root.width
        title: "пакеты"
        note: root.packages.length > 6
            ? "первые 6 из " + root.packages.length
            : ""

        Column {
            width: parent.width

            Repeater {
                model: root.packages.slice(0, 6)

                delegate: InfoRow {
                    required property var modelData

                    width: parent.width
                    label: modelData.name
                    value: modelData.next !== "" ? modelData.old + " → " + modelData.next
                        : modelData.old
                }
            }

            CardNote {
                width: parent.width
                visible: root.checked && root.packages.length === 0
                text: "обновлять нечего — pacman доволен"
            }

            CardNote {
                width: parent.width
                visible: !root.checked
                text: "checkupdates обновляет свою базу, первый запуск может занять пару секунд"
            }
        }
    }
}
