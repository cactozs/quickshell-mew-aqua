import Quickshell
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

PixelPopup {
    id: root

    open: Panels.calendarScreen === root.screenName
    panelWidth: 360
    panelHeight: 360
    panelNamespace: "quickshell:mew-calendar"
    onCloseRequested: Panels.closeAll()

    property int monthOffset: 0

    readonly property var shownDate: {
        const now = new Date();
        return new Date(now.getFullYear(), now.getMonth() + root.monthOffset, 1);
    }
    readonly property int shownYear: shownDate.getFullYear()
    readonly property int shownMonth: shownDate.getMonth()
    readonly property string monthName: {
        const names = [
            "январь", "февраль", "март", "апрель", "май", "июнь",
            "июль", "август", "сентябрь", "октябрь", "ноябрь", "декабрь"
        ];
        return names[root.shownMonth];
    }

    readonly property var cells: {
        const first = new Date(root.shownYear, root.shownMonth, 1);
        let startDay = first.getDay(); // 0 sun
        startDay = (startDay + 6) % 7; // monday = 0
        const daysInMonth = new Date(root.shownYear, root.shownMonth + 1, 0).getDate();
        const daysInPrev = new Date(root.shownYear, root.shownMonth, 0).getDate();
        const today = new Date();
        const items = [];

        for (let i = 0; i < 42; i++) {
            const dayNumber = i - startDay + 1;
            let label = "";
            let inMonth = false;
            let isToday = false;

            if (dayNumber < 1) {
                label = String(daysInPrev + dayNumber);
            } else if (dayNumber > daysInMonth) {
                label = String(dayNumber - daysInMonth);
            } else {
                label = String(dayNumber);
                inMonth = true;
                isToday = today.getFullYear() === root.shownYear
                    && today.getMonth() === root.shownMonth
                    && today.getDate() === dayNumber;
            }
            items.push({
                label: label,
                inMonth: inMonth,
                isToday: isToday
            });
        }
        return items;
    }

    onOpenChanged: {
        if (root.open)
            root.monthOffset = 0;
    }

    Column {
        anchors.fill: parent
        spacing: 10

        Row {
            width: parent.width
            spacing: 8

            PixelIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: "calendar"
                color: Theme.clockColor
                accent: Theme.p.orange
                pixelSize: 2
            }

            PixelText {
                anchors.verticalCenter: parent.verticalCenter
                text: "календарь"
                family: Theme.displayFont
                pixelSize: Theme.textLarge
                color: Theme.p.text
            }
        }

        Row {
            width: parent.width
            height: 28
            spacing: 8

            PixelButton {
                width: 28
                height: 28
                text: "<"
                onClicked: root.monthOffset -= 1
            }

            Item {
                width: parent.width - 72
                height: 28

                PixelText {
                    anchors.centerIn: parent
                    text: root.monthName + " " + root.shownYear
                    pixelSize: 14
                    bold: true
                    color: Theme.p.text
                }
            }

            PixelButton {
                width: 28
                height: 28
                text: ">"
                onClicked: root.monthOffset += 1
            }
        }

        Grid {
            width: parent.width
            columns: 7
            rowSpacing: 4
            columnSpacing: 4

            Repeater {
                model: ["пн", "вт", "ср", "чт", "пт", "сб", "вс"]

                Item {
                    required property string modelData
                    width: Math.floor((parent.width - 24) / 7)
                    height: 20

                    PixelText {
                        anchors.centerIn: parent
                        text: modelData
                        pixelSize: 10
                        color: modelData === "сб" || modelData === "вс"
                            ? Theme.p.pink : Theme.p.muted
                    }
                }
            }

            Repeater {
                model: root.cells

                Item {
                    required property var modelData

                    width: Math.floor((parent.width - 24) / 7)
                    height: 28

                    PixelPanel {
                        anchors.fill: parent
                        visible: modelData.isToday
                        notch: 4
                        borderWidth: 2
                        padding: 0
                        showShadow: false
                        showHighlight: false
                        fillColor: Theme.alpha(Theme.p.pink, 0.22)
                        borderColor: Theme.p.pink
                    }

                    PixelText {
                        anchors.centerIn: parent
                        text: modelData.label
                        pixelSize: 10
                        bold: modelData.isToday
                        color: modelData.isToday ? (Theme.light ? Theme.p.ink : Theme.p.lemon)
                            : modelData.inMonth ? Theme.p.text
                            : Theme.p.disabled
                    }
                }
            }
        }

        PixelButton {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "сегодня"
            onClicked: root.monthOffset = 0
        }
    }
}
