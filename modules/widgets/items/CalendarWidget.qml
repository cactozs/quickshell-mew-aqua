import Quickshell
import QtQuick
import "../../../components"
import "../../../services"
import "../../../theme"
import ".."

// Month grid in the postcard style: the month rides over the sky, the days
// live on the plate. Today is marked in the accent colour, arrows flip
// months, Monday is the first column. A note marks its day with a dot, and
// clicking a day opens that day in the calendar popup.
Item {
    id: root

    property int monthOffset: 0

    onMonthOffsetChanged: {
        if (!Theme.motion)
            return;
        grid.opacity = 0.25;
        gridFade.restart();
    }

    NumberAnimation {
        id: gridFade

        target: grid
        property: "opacity"
        to: 1
        duration: Theme.animMed + 40
        easing.type: Easing.OutCubic
    }
    // Set by the widget frame: the popup opens on the screen the widget is on.
    property string screenName: ""

    readonly property color panelFill: Theme.widgetPlate
    readonly property int stageHeight: 56

    readonly property var months: [
        "январь", "февраль", "март", "апрель", "май", "июнь",
        "июль", "август", "сентябрь", "октябрь", "ноябрь", "декабрь"
    ]

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property date shownDate: {
        const now = clock.date;
        return new Date(now.getFullYear(), now.getMonth() + root.monthOffset, 1);
    }
    readonly property int shownYear: root.shownDate.getFullYear()
    readonly property int shownMonth: root.shownDate.getMonth()
    readonly property string monthTitle: root.months[root.shownMonth] + " " + root.shownYear

    readonly property int cellW: Math.floor(grid.width / 7)
    readonly property int rowH: 20

    readonly property var cells: {
        const today = clock.date;
        const first = new Date(root.shownYear, root.shownMonth, 1);
        const startDay = (first.getDay() + 6) % 7; // monday = 0
        const daysInMonth = new Date(root.shownYear, root.shownMonth + 1, 0).getDate();
        const daysInPrev = new Date(root.shownYear, root.shownMonth, 0).getDate();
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
                isToday: isToday,
                weekend: i % 7 >= 5,
                key: CalendarNotes.key(new Date(root.shownYear, root.shownMonth, dayNumber))
            });
        }
        return items;
    }

    Item {
        id: stage

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: root.stageHeight

        WidgetBackdrop {
            anchors.fill: parent
            horizon: 0.95
            hills: 0.8
            flat: 0.86
            ridge: 0.22
            fadeFrom: 0.86
            fadeColor: root.panelFill
        }

        PixelText {
            anchors.left: parent.left
            anchors.leftMargin: Theme.s3
            anchors.top: parent.top
            anchors.topMargin: Theme.s2
            text: root.monthTitle
            smoothText: true
            family: Theme.uiFont
            pixelSize: Theme.clock
            color: Theme.text
            shadow: true
            shadowColor: Theme.shadow
            shadowOffset: 2
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: Theme.s3
            anchors.top: parent.top
            anchors.topMargin: Theme.s2
            spacing: Theme.s1

            PixelButton {
                width: 20
                height: 20
                icon: "arrowLeft"
                onClicked: root.monthOffset -= 1
            }

            PixelButton {
                width: 20
                height: 20
                icon: "arrowRight"
                onClicked: root.monthOffset += 1
            }
        }
    }

    Rectangle {
        id: plate

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.top: stage.bottom
        color: root.panelFill
    }

    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: stage.bottom
        anchors.bottom: parent.bottom
        anchors.leftMargin: Theme.s3
        anchors.rightMargin: Theme.s3
        anchors.topMargin: Theme.s2

        Item {
            width: parent.width
            height: 14

            Row {
                anchors.fill: parent

                Repeater {
                    model: ["пн", "вт", "ср", "чт", "пт", "сб", "вс"]

                    Item {
                        required property string modelData

                        width: root.cellW
                        height: 14

                        PixelText {
                            anchors.centerIn: parent
                            text: parent.modelData
                            family: Theme.monoFont
                            pixelSize: Theme.micro
                            color: Theme.muted
                        }
                    }
                }
            }
        }

        Grid {
            id: grid

            anchors.top: parent.top
            anchors.topMargin: 16
            width: parent.width
            columns: 7
            rowSpacing: 0
            columnSpacing: 0

            Repeater {
                model: root.cells

                Item {
                    id: cell

                    required property var modelData

                    width: root.cellW
                    height: root.rowH

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 1
                        visible: cell.modelData.isToday
                        color: Theme.accent
                    }

                    PixelText {
                        anchors.centerIn: parent
                        text: cell.modelData.label
                        family: Theme.monoFont
                        pixelSize: Theme.body
                        color: cell.modelData.isToday
                            ? Theme.ink
                            : (cell.modelData.inMonth
                                ? (cell.modelData.weekend ? Theme.muted : Theme.text)
                                : Theme.disabled)
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 2
                        width: 4
                        height: 4
                        color: cell.modelData.isToday ? Theme.ink : Theme.accent
                        visible: CalendarNotes.has(cell.modelData.key)
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: cell.modelData.inMonth
                            ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            if (cell.modelData.inMonth)
                                Panels.openCalendarDay(root.screenName, cell.modelData.key);
                        }
                    }
                }
            }
        }
    }
}
