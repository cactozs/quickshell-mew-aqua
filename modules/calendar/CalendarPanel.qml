import Quickshell
import QtQuick
import "../../components"
import "../../services"
import "../../theme"

PixelPopup {
    id: root

    open: Panels.calendarScreen === root.screenName
    panelWidth: 360
    // Six week rows plus the optional "back to today" row: the plate measures
    // itself instead of leaving a strip of empty water at the bottom.
    autoHeight: true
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

    PanelTitle {
        id: header

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        title: "календарь"
        icon: "calendar"
    }

    Item {
        id: nav

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.topMargin: Theme.s2
        height: 24

        PixelText {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: root.monthName + " " + root.shownYear
            pixelSize: Theme.title
            bold: true
            color: Theme.text
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.s1

            PixelButton {
                width: 24
                height: 24
                icon: "arrowLeft"
                onClicked: root.monthOffset -= 1
            }

            PixelButton {
                width: 24
                height: 24
                icon: "arrowRight"
                onClicked: root.monthOffset += 1
            }
        }
    }

    Grid {
        id: weekdays

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: nav.bottom
        anchors.topMargin: Theme.s2
        columns: 7
        columnSpacing: Theme.s1
        rowSpacing: Theme.s1

        Repeater {
            model: ["пн", "вт", "ср", "чт", "пт", "сб", "вс"]

            Item {
                required property string modelData

                width: Theme.cellWidth(weekdays.width, 7, Theme.s1)
                height: 16

                PixelText {
                    anchors.centerIn: parent
                    text: modelData
                    pixelSize: Theme.micro
                    color: modelData === "сб" || modelData === "вс"
                        ? Theme.dot : Theme.muted
                }
            }
        }
    }

    Grid {
        id: days

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: weekdays.bottom
        anchors.topMargin: Theme.s1
        columns: 7
        columnSpacing: Theme.s1
        rowSpacing: Theme.s1

        Repeater {
            model: root.cells

            Item {
                id: day

                required property var modelData

                width: Theme.cellWidth(days.width, 7, Theme.s1)
                height: 32

                property bool hovered: false

                Rectangle {
                    anchors.fill: parent
                    color: day.hovered ? Theme.raised : "transparent"

                    Behavior on color {
                        enabled: Theme.motion
                        ColorAnimation { duration: Theme.animFast }
                    }
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: Theme.border
                    color: Theme.signal
                    visible: day.modelData.isToday
                }

                PixelText {
                    anchors.centerIn: parent
                    text: day.modelData.label
                    family: Theme.monoFont
                    pixelSize: Theme.micro
                    bold: day.modelData.isToday
                    color: day.modelData.isToday ? Theme.signal
                        : day.modelData.inMonth ? Theme.text
                        : Theme.disabled
                    horizontalAlignment: Text.AlignHCenter
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: day.hovered = true
                    onExited: day.hovered = false
                }
            }
        }
    }

    Row {
        id: todayRow

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: days.bottom
        anchors.topMargin: Theme.s2
        // Shown only when browsing another month; height 0 keeps the plate
        // from measuring an invisible row.
        visible: root.monthOffset !== 0
        height: root.monthOffset !== 0 ? Theme.control : 0

        PixelButton {
            width: 96
            height: Theme.control
            text: "сегодня"
            onClicked: root.monthOffset = 0
        }
    }
}
