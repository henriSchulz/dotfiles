pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

// Dashboard tab "iPad": the iPad that shows this Mac (ipad-link + ipadcast). ipadcast writes what it
// reports to $XDG_RUNTIME_DIR/ipadcast/cast.json every 2 s and removes the file when the iPad goes;
// switches go back to it as Hyprland events.
Item {
    id: root

    readonly property string runtime: Quickshell.env("XDG_RUNTIME_DIR") + "/ipadcast"
    property var info: null
    property real now: Date.now() / 1000
    readonly property bool connected: !!info && now - info.time < 8
    readonly property var i: info ?? ({})
    property bool rotationLocked: false
    // a switch shows its new state at the click; the report follows up to a few seconds later
    property var pending: ({})

    function state(key: string, reported: bool): bool {
        const p = pending[key];
        return p && now < p.until ? p.on : reported;
    }
    function want(key: string, on: bool): void {
        const p = Object.assign({}, pending);
        p[key] = {
            on: on,
            until: Date.now() / 1000 + 6
        };
        pending = p;
    }
    function send(what: string, on: bool): void {
        Quickshell.execDetached(["hyprctl", "dispatch", `hl.dsp.event("ipadcast ${what} ${on ? "on" : "off"}")`]);
    }
    function rate(kbit: real): string {
        return kbit >= 1000 ? `${(kbit / 1000).toFixed(1)} Mbit/s` : `${Math.round(kbit)} kbit/s`;
    }

    implicitWidth: 840
    implicitHeight: layout.implicitHeight

    FileView {
        id: castFile

        path: `${root.runtime}/cast.json`
        printErrors: false
        onLoaded: {
            try {
                root.info = JSON.parse(text() || "null");
            } catch (e) {}
        }
        onLoadFailed: root.info = null
    }

    FileView {
        id: lockFile

        path: `${root.runtime}/rotation-lock`
        printErrors: false
        onLoaded: root.rotationLocked = root.state("rotation", true)
        onLoadFailed: root.rotationLocked = root.state("rotation", false)
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: {
            root.now = Date.now() / 1000;
            castFile.reload();
            lockFile.reload();
        }
    }

    ColumnLayout {
        id: layout

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Tokens.spacing.medium

        StyledRect {
            Layout.fillWidth: true
            implicitHeight: hero.implicitHeight + Tokens.padding.extraLarge * 2
            radius: Tokens.rounding.extraLarge
            color: Colours.tPalette.m3surfaceContainer

            RowLayout {
                id: hero

                anchors.fill: parent
                anchors.margins: Tokens.padding.extraLarge
                spacing: Tokens.spacing.largeIncreased

                MaterialIcon {
                    text: "tablet_mac"
                    fontStyle: Tokens.font.icon.builders.extraLarge.scale(2).build()
                    color: root.connected ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    StyledText {
                        text: root.connected ? "iPad Connected" : "No iPad Connected"
                        font: Tokens.font.title.large
                        color: Colours.palette.m3onSurface
                    }

                    StyledText {
                        text: {
                            if (!root.connected)
                                return "Plug in the iPad to cast this screen";
                            const parts = [root.i.link === "cable" ? "Cable" : "Wi-Fi", root.i.mode === "own" ? "Own Screen" : "Mirror"];
                            if (root.i.size)
                                parts.push(`${root.i.size[0]} × ${root.i.size[1]}`, `${root.i.hz} Hz`);
                            parts.push(root.i.encoder === "apple-ave" ? "Hardware Encoder" : "Software Encoder");
                            return parts.join(" · ");
                        }
                        font: Tokens.font.body.small
                        color: Colours.palette.m3onSurfaceVariant
                    }
                }

                ColumnLayout {
                    visible: root.connected && root.i.battery !== null
                    spacing: 0

                    StyledText {
                        Layout.alignment: Qt.AlignRight
                        text: `${Math.round(root.i.battery ?? 0)} %`
                        font: Tokens.font.body.builders.large.size(36).weight(Font.Medium).build()
                        color: Colours.palette.m3primary
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignRight
                        text: `${root.i.state === "Charging" ? "Charging" : root.i.state === "Discharging" ? "On Battery" : "On Power"} · ${Math.abs(root.i.watts ?? 0).toFixed(1)} W`
                        font: Tokens.font.body.small
                        color: Colours.palette.m3onSurfaceVariant
                    }
                }
            }
        }

        RowLayout {
            visible: root.connected
            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            Stat {
                icon: "timer"
                label: "Latency"
                value: `${Math.round(root.i.latency ?? 0)} ms`
            }
            Stat {
                icon: "animation"
                label: "Frame Rate"
                value: `${Math.round(root.i.fps ?? 0)} fps`
            }
            Stat {
                icon: "swap_vert"
                label: "Data Rate"
                value: root.rate(root.i.kbit ?? 0)
            }
        }

        RowLayout {
            visible: root.connected && root.i.brightness >= 0
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.padding.medium
            Layout.rightMargin: Tokens.padding.medium
            spacing: Tokens.spacing.medium

            MaterialIcon {
                text: "brightness_6"
                fontStyle: Tokens.font.icon.large
                color: Colours.palette.m3onSurfaceVariant
            }

            StyledSlider {
                Layout.fillWidth: true
                implicitHeight: 24
                value: root.i.brightness ?? 0
                onInteraction: v => Quickshell.execDetached(["brightnessctl", "-q", "-c", "backlight", "set", `${Math.max(1, Math.round(v * 100))}%`])
            }
        }

        RowLayout {
            visible: root.connected
            Layout.fillWidth: true
            spacing: Tokens.spacing.small

            Switch {
                icon: "keyboard"
                text: "Mac Input"
                checked: root.state("mac", root.i.macInput !== false)
                onClicked: {
                    root.want("mac", internalChecked);
                    root.send("macinput", internalChecked);
                }
            }
            Switch {
                icon: "bolt"
                text: "Fast Mode"
                checked: root.state("fast", root.i.fast === true)
                onClicked: {
                    root.want("fast", internalChecked);
                    root.send("fast", internalChecked);
                }
            }
            Switch {
                icon: "screen_lock_rotation"
                text: "Rotation Lock"
                checked: root.rotationLocked
                onClicked: {
                    root.want("rotation", internalChecked);
                    root.rotationLocked = internalChecked;
                    Quickshell.execDetached([internalChecked ? "touch" : "rm", internalChecked ? "--" : "-f", `${root.runtime}/rotation-lock`]);
                }
            }
            Switch {
                visible: root.i.link === "wifi"
                isToggle: false
                icon: "wifi_off"
                text: "End Wi-Fi"
                onClicked: Quickshell.execDetached(["systemctl", "--user", "kill", "--kill-whom=main", "-s", "USR1", "ipad-link.service"])
            }
        }
    }

    component Switch: IconTextButton {
        Layout.fillWidth: true
        isToggle: true
        isRound: true
        verticalPadding: Tokens.padding.medium
        type: IconTextButton.Tonal
        inactiveColour: Colours.layer(Colours.palette.m3surfaceContainerHighest, 2)
        inactiveOnColour: Colours.palette.m3onSurfaceVariant
    }

    component Stat: StyledRect {
        id: stat

        required property string icon
        required property string label
        required property string value

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: statRow.implicitHeight + Tokens.padding.large * 2
        radius: Tokens.rounding.large
        color: Colours.tPalette.m3surfaceContainer

        Row {
            id: statRow

            anchors.centerIn: parent
            spacing: Tokens.spacing.medium

            MaterialIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: stat.icon
                fontStyle: Tokens.font.icon.large
                color: Colours.palette.m3secondary
            }

            Column {
                StyledText {
                    text: stat.label
                    font: Tokens.font.body.small
                    color: Colours.palette.m3onSurfaceVariant
                }
                StyledText {
                    text: stat.value
                    font: Tokens.font.body.builders.small.weight(Font.DemiBold).build()
                    color: Colours.palette.m3onSurface
                }
            }
        }
    }
}
