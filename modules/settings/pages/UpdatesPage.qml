import QtQuick
import Quickshell
import Quickshell.Io
import "../../../components"
import "../../../theme"

// Updates: supports NixOS and Arch. Local facts come from one shell call;
// "проверить" compares against upstream; "обновить" opens a terminal.
Column {
    id: root

    width: parent ? parent.width : implicitWidth
    spacing: Theme.s3

    readonly property string home: Quickshell.env("HOME") ?? ""
    readonly property string repo: {
        const custom = Quickshell.env("MEW_NIXOS_REPO");
        if (custom)
            return custom;
        return home + "/nixos-config";
    }
    readonly property string flakeRef: "path:" + repo + "#nixos"

    property bool isNixos: false
    property bool isArch: false
    property bool detected: false

    property var info: []
    property bool loading: false

    property bool checking: false
    property bool checked: false
    property string phase: ""            // fresh | behind | error
    property string detail: ""
    property int archCount: 0

    readonly property string statusText: {
        if (root.checking)
            return root.isNixOSLike ? "спрашиваю github…" : "проверяю обновления…";
        if (!root.checked)
            return "не проверялось";
        if (root.phase === "fresh")
            return root.isNixOSLike ? "последний коммит" : "обновлений нет";
        if (root.phase === "behind")
            return root.detail;
        return "нет связи";
    }

    readonly property bool isNixOSLike: root.isNixos
    readonly property string systemTitle: root.isNixOSLike ? "nixos" : (root.isArch ? "arch linux" : "система")
    readonly property string upstreamTitle: root.isNixOSLike ? "nixpkgs" : (root.isArch ? "pacman" : "обновления")
    readonly property string upstreamLabel: root.isNixOSLike ? "nixos-unstable" : (root.isArch ? "доступные обновления" : "статус")

    function load(): void {
        if (!root.detected || infoProc.running)
            return;
        root.loading = true;
        infoProc.command = root.isNixOSLike ? root.nixosInfoCommand() : root.archInfoCommand();
        infoProc.running = true;
    }

    function check(): void {
        if (!root.detected || checkProc.running)
            return;
        root.checking = true;
        root.checked = false;
        root.phase = "";
        root.detail = "";
        root.archCount = 0;
        checkProc.command = root.isNixOSLike ? root.nixosCheckCommand() : root.archCheckCommand();
        checkProc.running = true;
    }

    function update(): void {
        if (root.isNixOSLike) {
            Quickshell.execDetached(["foot", "-e", "sh", "-lc",
                "cd " + root.repo + " && nix flake update && doas nixos-rebuild switch --flake "
                + root.flakeRef]);
            return;
        }
        Quickshell.execDetached(["foot", "-e", "sh", "-lc",
            "if command -v yay >/dev/null 2>&1; then yay -Syu; "
            + "elif command -v paru >/dev/null 2>&1; then paru -Syu; "
            + "else sudo pacman -Syu; fi; echo; echo '[готово] нажми Enter'; read -r _"]);
    }

    function nixosInfoCommand(): var {
        return ["sh", "-c",
            "repo=" + root.repo + "; "
            + "printf 'поколение\\t%s\\n' \"$(readlink /nix/var/nix/profiles/system"
            + " | sed -n 's/^system-\\([0-9]*\\)-link$/\\1/p')\"; "
            + "printf 'собрано\\t%s\\n' \"$(stat -c %y /nix/var/nix/profiles/system 2>/dev/null | cut -d. -f1)\"; "
            + "printf 'система\\t%s\\n' \"$(nixos-version 2>/dev/null | cut -d' ' -f1)\"; "
            + "printf 'nixpkgs\\t%s\\n' \"$(jq -r '.nodes.nixpkgs.locked.rev' \"$repo/flake.lock\" 2>/dev/null | cut -c1-7)\"; "
            + "printf 'flake.lock\\t%s\\n' \"$(date -d @$(stat -c %Y \"$repo/flake.lock\" 2>/dev/null) '+%d.%m.%Y %H:%M' 2>/dev/null)\""];
    }

    function archInfoCommand(): var {
        return ["sh", "-c",
            "printf 'пакетов\\t%s\\n' \"$(pacman -Qq 2>/dev/null | wc -l | tr -d ' ')\"; "
            + "printf 'явных\\t%s\\n' \"$(pacman -Qeq 2>/dev/null | wc -l | tr -d ' ')\"; "
            + "printf 'ядро\\t%s\\n' \"$(uname -r 2>/dev/null)\"; "
            + "printf 'последнее обновление\\t%s\\n' \"$(grep -a '\\[ALPM\\] upgraded\\|\\[ALPM\\] installed' /var/log/pacman.log 2>/dev/null | tail -1 | sed -n 's/^\\[\\([^]]*\\)\\].*/\\1/p' | cut -d' ' -f1)\""];
    }

    function nixosCheckCommand(): var {
        return ["sh", "-c",
            "repo=" + root.repo + "; "
            + "cur=$(jq -r '.nodes.nixpkgs.locked.rev' \"$repo/flake.lock\" 2>/dev/null); "
            + "body=$(curl -fsS --max-time 10 "
            + "https://api.github.com/repos/NixOS/nixpkgs/commits/nixos-unstable) || exit 0; "
            + "sha=$(printf '%s' \"$body\" | jq -r '.sha // empty'); "
            + "day=$(printf '%s' \"$body\" | jq -r '.commit.committer.date // empty' | cut -dT -f1); "
            + "[ -n \"$sha\" ] || exit 0; "
            + "printf '%s\\t%s\\t%s\\n' \"$cur\" \"$sha\" \"$day\""];
    }

    function archCheckCommand(): var {
        return ["sh", "-c",
            "if command -v checkupdates >/dev/null 2>&1; then "
            + "  n=$(checkupdates 2>/dev/null | wc -l | tr -d ' '); "
            + "elif command -v yay >/dev/null 2>&1; then "
            + "  n=$(yay -Qua 2>/dev/null | wc -l | tr -d ' '); "
            + "elif command -v paru >/dev/null 2>&1; then "
            + "  n=$(paru -Qua 2>/dev/null | wc -l | tr -d ' '); "
            + "else "
            + "  n=$(pacman -Qu 2>/dev/null | wc -l | tr -d ' '); "
            + "fi; "
            + "printf '%s\\n' \"${n:-0}\""];
    }

    Process {
        id: detectProc

        command: ["sh", "-c",
            "if [ -e /etc/NIXOS ] || command -v nixos-version >/dev/null 2>&1; then echo nixos; "
            + "elif command -v pacman >/dev/null 2>&1; then echo arch; else echo unknown; fi"]

        stdout: StdioCollector {
            onStreamFinished: {
                const kind = text.trim();
                root.isNixos = kind === "nixos";
                root.isArch = kind === "arch";
                root.detected = true;
                root.load();
            }
        }
    }

    Component.onCompleted: detectProc.running = true

    Process {
        id: infoProc

        stdout: StdioCollector {
            onStreamFinished: {
                const rows = [];
                for (const line of text.split("\n")) {
                    if (line.trim() === "")
                        continue;
                    const parts = line.split("\t");
                    rows.push({
                        label: parts[0] ?? "",
                        value: (parts[1] ?? "").trim()
                    });
                }
                root.info = rows;
            }
        }

        onExited: root.loading = false
    }

    Process {
        id: checkProc

        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.trim();
                if (root.isNixOSLike) {
                    if (line === "") {
                        root.phase = "error";
                        root.detail = "github не ответил — проверь сеть";
                        return;
                    }
                    const parts = line.split("\t");
                    const cur = parts[0] ?? "";
                    const next = parts[1] ?? "";
                    const day = parts[2] ?? "";
                    if (cur !== "" && cur === next) {
                        root.phase = "fresh";
                        root.detail = cur.slice(0, 7);
                    } else {
                        root.phase = "behind";
                        root.detail = cur.slice(0, 7) + " → " + next.slice(0, 7)
                            + (day !== "" ? " · " + day : "");
                    }
                    return;
                }

                const count = parseInt(line, 10);
                if (!Number.isFinite(count)) {
                    root.phase = "error";
                    root.detail = "не удалось проверить обновления";
                    return;
                }
                root.archCount = count;
                if (count <= 0) {
                    root.phase = "fresh";
                    root.detail = "";
                } else {
                    root.phase = "behind";
                    root.detail = "доступно обновлений: " + count;
                }
            }
        }

        onExited: {
            root.checking = false;
            root.checked = true;
        }
    }

    SettingsCard {
        width: root.width
        title: root.systemTitle

        Column {
            width: parent.width

            Repeater {
                model: root.info

                delegate: InfoRow {
                    required property var modelData

                    width: parent.width
                    label: modelData.label
                    value: modelData.value !== "" ? modelData.value : "—"
                }
            }

            Row {
                x: Theme.s2
                height: Theme.listRow
                spacing: Theme.s1

                PixelButton {
                    width: 108
                    height: Theme.control
                    text: "проверить"
                    onClicked: root.check()
                }

                PixelButton {
                    width: 132
                    height: Theme.control
                    text: "обновить"
                    active: root.phase === "behind"
                    onClicked: root.update()
                }
            }

            CardNote {
                width: parent.width
                visible: !root.loading && root.info.length === 0 && root.isNixOSLike
                text: "не смог прочитать поколения — проверь /nix/var/nix/profiles/system"
            }

            CardNote {
                width: parent.width
                visible: !root.loading && root.info.length === 0 && root.isArch
                text: "не смог прочитать состояние pacman"
            }

            CardNote {
                width: parent.width
                visible: root.isNixOSLike
                text: "«обновить» открывает foot и запускает nix flake update, а потом "
                    + "doas nixos-rebuild switch: пароль спрашивает doas, оболочка его не видит"
            }

            CardNote {
                width: parent.width
                visible: root.isArch
                text: "«обновить» открывает foot и запускает обновление системы (yay/paru или sudo pacman -Syu)"
            }
        }
    }

    SettingsCard {
        width: root.width
        title: root.upstreamTitle

        Column {
            width: parent.width

            InfoRow {
                width: parent.width
                label: root.upstreamLabel
                icon: "restart"
                value: root.statusText
            }

            CardNote {
                width: parent.width
                visible: root.isNixOSLike
                text: "«проверить» спрашивает github, какой коммит сейчас на nixos-unstable, "
                    + "и сравнивает его с flake.lock — локальные файлы не меняются"
            }

            CardNote {
                width: parent.width
                visible: root.isArch
                text: "«проверить» считает доступные обновления (checkupdates/yay/paru/pacman -Qu)."
            }

            CardNote {
                width: parent.width
                visible: root.checked && root.phase === "fresh" && root.isNixOSLike
                text: "nixpkgs на последнем коммите — обновлять нечего"
            }

            CardNote {
                width: parent.width
                visible: root.checked && root.phase === "fresh" && root.isArch
                text: "пакеты уже актуальны"
            }

            CardNote {
                width: parent.width
                visible: root.checked && root.phase === "behind" && root.isNixOSLike
                text: "upstream ушёл вперёд: «обновить» подтянет его и пересоберёт систему"
            }

            CardNote {
                width: parent.width
                visible: root.checked && root.phase === "behind" && root.isArch
                text: "есть обновления: нажми «обновить», чтобы установить их в терминале"
            }

            CardNote {
                width: parent.width
                visible: root.checked && root.phase === "error"
                text: root.detail
            }
        }
    }
}
