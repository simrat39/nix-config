import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Plugins
import "."

// Reads the status file written by the (patched) librepods daemon and drives
// it back through librepods-ctl. While disconnected the pill becomes a
// one-click connect button for the paired AirPods.
PluginComponent {
    id: root

    property var status: ({})
    readonly property bool ready: status.connected === true
    readonly property var battery: status.battery || {}
    readonly property var inEar: status.inEar || {}
    readonly property string noiseControl: status.noiseControl || "unknown"

    // Remember the last address librepods reported so we pick the right device
    property string lastAddress: ""
    onStatusChanged: if (status.address) lastAddress = status.address

    readonly property var adapter: BluetoothService.adapter
    readonly property bool btEnabled: BluetoothService.enabled
    readonly property var device: {
        const devs = BluetoothService.devices?.values ?? [];
        const paired = devs.filter(d => d && (d.paired || d.bonded));
        return paired.find(d => lastAddress && d.address === lastAddress)
            ?? paired.find(d => /airpods/i.test(d.name || d.deviceName || ""))
            ?? null;
    }
    readonly property bool btConnected: device?.connected ?? false
    property bool connectRequested: false
    readonly property bool connecting: !ready && (connectRequested || btConnected || device?.state === BluetoothDeviceState.Connecting)

    // ready | connecting | disconnected | off | missing
    readonly property string mode: {
        if (ready)
            return "ready";
        if (!device)
            return "missing";
        if (!btEnabled)
            return "off";
        if (connecting)
            return "connecting";
        return "disconnected";
    }

    // Lowest available bud level; falls back to headset, then to BlueZ's battery while librepods attaches
    readonly property int budLevel: {
        const levels = ["left", "right"].filter(k => battery[k]?.available).map(k => battery[k].level);
        if (levels.length)
            return Math.min(...levels);
        if (battery.headset?.available)
            return battery.headset.level;
        if (btConnected && device?.batteryAvailable)
            return Math.round(device.battery * 100);
        return -1;
    }
    readonly property bool budsCharging: ["left", "right", "headset"].some(k => battery[k]?.available && battery[k]?.charging)

    readonly property var noiseModes: [
        { id: "off", label: "Off", icon: "noise_control_off" },
        { id: "transparency", label: "Transparency", icon: "hearing" },
        { id: "adaptive", label: "Adaptive", icon: "noise_aware" },
        { id: "anc", label: "Noise Cancel", icon: "noise_control_on" }
    ]

    function modeIcon(mode) {
        const m = noiseModes.find(x => x.id === mode);
        return m ? m.icon : "";
    }

    function levelColor(level, charging) {
        if (charging)
            return Theme.primary;
        if (level >= 0 && level <= 20)
            return Theme.error;
        return Theme.widgetIconColor;
    }

    function ctl(cmd) {
        Quickshell.execDetached(["librepods-ctl", cmd]);
    }

    function quickConnect() {
        if (!device || connecting)
            return;
        connectRequested = true;
        connectTimeout.restart();
        if (!btEnabled && adapter) {
            adapter.enabled = true; // connect once the adapter is up (see Connections below)
            return;
        }
        BluetoothService.connectDeviceWithTrust(device);
    }

    function disconnect() {
        device?.disconnect();
        closePopout();
    }

    // Disconnected: click connects. Connected: default behaviour (open popout).
    pillClickAction: mode === "ready" ? null : quickConnect

    // Hidden only when no AirPods are paired at all
    onModeChanged: {
        if (mode === "ready")
            connectRequested = false;
        setVisibilityOverride(mode !== "missing");
    }
    Component.onCompleted: setVisibilityOverride(mode !== "missing")

    Connections {
        target: root.adapter
        function onEnabledChanged() {
            if (root.adapter.enabled && root.connectRequested && root.device)
                BluetoothService.connectDeviceWithTrust(root.device);
        }
    }

    Timer {
        id: connectTimeout
        interval: 20000
        onTriggered: root.connectRequested = false
    }

    FileView {
        id: statusFile
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/librepods/status.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.status = JSON.parse(text());
            } catch (e) {
                root.status = {};
            }
        }
        onLoadFailed: root.status = {}
    }

    // The file is replaced atomically and may not exist yet; poll as a fallback to inotify
    Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: statusFile.reload()
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS

            PairIcon {
                id: pillIcon
                size: root.iconSize
                anchors.verticalCenter: parent.verticalCenter
                color: {
                    if (root.mode === "ready")
                        return root.levelColor(root.budLevel, root.budsCharging);
                    if (root.mode === "connecting")
                        return Theme.primary;
                    return Theme.widgetInactiveIconColor;
                }

                SequentialAnimation on opacity {
                    running: root.mode === "connecting"
                    loops: Animation.Infinite
                    alwaysRunToEnd: true
                    NumberAnimation { to: 0.35; duration: 600; easing.type: Easing.InOutQuad }
                    NumberAnimation { to: 1; duration: 600; easing.type: Easing.InOutQuad }
                }
            }

            StyledText {
                text: {
                    if (root.mode === "ready" || (root.mode === "connecting" && root.budLevel >= 0))
                        return root.budLevel >= 0 ? root.budLevel + "%" : "";
                    if (root.mode === "connecting")
                        return "Connecting…";
                    return "Connect";
                }
                visible: text !== ""
                font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                color: root.mode === "ready" ? Theme.widgetTextColor : Theme.withAlpha(Theme.widgetTextColor, 0.7)
                anchors.verticalCenter: parent.verticalCenter
            }

            DankIcon {
                visible: root.mode === "ready" && root.modeIcon(root.noiseControl) !== ""
                name: root.modeIcon(root.noiseControl)
                size: root.iconSize - 2
                color: root.noiseControl === "off" ? Theme.widgetInactiveIconColor : Theme.widgetIconColor
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: Theme.spacingXS

            PairIcon {
                size: root.iconSize
                anchors.horizontalCenter: parent.horizontalCenter
                color: root.mode === "ready" ? root.levelColor(root.budLevel, root.budsCharging)
                     : root.mode === "connecting" ? Theme.primary : Theme.widgetInactiveIconColor
            }

            StyledText {
                visible: root.mode === "ready" && root.budLevel >= 0
                text: root.budLevel
                font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig?.fontScale, root.barConfig?.maximizeWidgetText)
                color: Theme.widgetTextColor
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }

    popoutWidth: 380

    popoutContent: Component {
        PopoutComponent {
            headerText: root.status.name || root.device?.name || "AirPods"
            detailsText: root.ready ? "Connected via LibrePods" : "Not connected"
            showCloseButton: true

            Column {
                width: parent.width
                spacing: Theme.spacingM

                // Battery tiles
                Row {
                    width: parent.width
                    spacing: Theme.spacingS

                    Repeater {
                        model: [
                            { key: "left", label: "Left" },
                            { key: "right", label: "Right" },
                            { key: "case", label: "Case" }
                        ]

                        StyledRect {
                            id: tile
                            required property var modelData
                            readonly property var comp: root.battery[modelData.key] || {}
                            readonly property bool avail: comp.available === true
                            readonly property bool worn: root.inEar[modelData.key] === true
                            readonly property color tint: avail ? root.levelColor(comp.level, comp.charging) : Theme.surfaceVariantText

                            width: (parent.width - Theme.spacingS * 2) / 3
                            height: 104
                            radius: Theme.cornerRadius
                            color: Theme.surfaceContainerHigh
                            opacity: avail ? 1 : 0.5

                            Column {
                                anchors.centerIn: parent
                                spacing: Theme.spacingXS

                                Item {
                                    width: 32
                                    height: 32
                                    anchors.horizontalCenter: parent.horizontalCenter

                                    BudIcon {
                                        visible: tile.modelData.key !== "case"
                                        anchors.centerIn: parent
                                        size: 32
                                        mirrored: tile.modelData.key === "right"
                                        color: tile.tint
                                    }

                                    CaseIcon {
                                        visible: tile.modelData.key === "case"
                                        anchors.centerIn: parent
                                        size: 32
                                        color: tile.tint
                                    }

                                    DankIcon {
                                        visible: tile.comp.charging === true
                                        name: "bolt"
                                        size: 16
                                        color: Theme.primary
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        anchors.rightMargin: -6
                                    }
                                }

                                StyledText {
                                    text: tile.avail ? tile.comp.level + "%" : "—"
                                    font.pixelSize: Theme.fontSizeLarge
                                    font.weight: Font.Medium
                                    color: Theme.surfaceText
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }

                                StyledText {
                                    text: tile.modelData.label + (tile.worn ? " · in ear" : "")
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: tile.worn ? Theme.primary : Theme.surfaceVariantText
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }
                            }
                        }
                    }
                }

                StyledText {
                    text: "Noise Control"
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.Medium
                    color: Theme.surfaceText
                }

                Row {
                    width: parent.width
                    spacing: Theme.spacingXS

                    Repeater {
                        model: root.noiseModes

                        StyledRect {
                            id: modeBtn
                            required property var modelData
                            readonly property bool active: root.noiseControl === modelData.id

                            width: (parent.width - Theme.spacingXS * 3) / 4
                            height: 64
                            radius: Theme.cornerRadius
                            color: active ? Theme.primary : (modeMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh)

                            Column {
                                anchors.centerIn: parent
                                spacing: 2

                                DankIcon {
                                    name: modeBtn.modelData.icon
                                    size: Theme.iconSize - 2
                                    color: modeBtn.active ? Theme.onPrimary : Theme.surfaceText
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }

                                StyledText {
                                    text: modeBtn.modelData.label
                                    font.pixelSize: Theme.fontSizeSmall - 1
                                    color: modeBtn.active ? Theme.onPrimary : Theme.surfaceVariantText
                                    anchors.horizontalCenter: parent.horizontalCenter
                                }
                            }

                            MouseArea {
                                id: modeMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: root.ready
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.ctl("noise:" + modeBtn.modelData.id)
                            }
                        }
                    }
                }

                StyledRect {
                    width: parent.width
                    height: 48
                    radius: Theme.cornerRadius
                    color: caMouse.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh

                    DankIcon {
                        id: caIcon
                        name: "record_voice_over"
                        size: Theme.iconSize - 2
                        color: Theme.surfaceText
                        anchors.left: parent.left
                        anchors.leftMargin: Theme.spacingM
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    StyledText {
                        text: "Conversational Awareness"
                        font.pixelSize: Theme.fontSizeMedium
                        color: Theme.surfaceText
                        anchors.left: caIcon.right
                        anchors.leftMargin: Theme.spacingS
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    DankIcon {
                        name: root.status.conversationalAwareness ? "toggle_on" : "toggle_off"
                        size: Theme.iconSizeLarge
                        color: root.status.conversationalAwareness ? Theme.primary : Theme.surfaceVariantText
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.spacingM
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    MouseArea {
                        id: caMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: root.ready
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.ctl(root.status.conversationalAwareness ? "ca:off" : "ca:on")
                    }
                }

                StyledRect {
                    width: parent.width
                    height: 40
                    radius: Theme.cornerRadius
                    color: dcMouse.containsMouse ? Theme.withAlpha(Theme.error, 0.15) : Theme.surfaceContainerHigh

                    Row {
                        anchors.centerIn: parent
                        spacing: Theme.spacingS

                        DankIcon {
                            name: "bluetooth_disabled"
                            size: Theme.iconSize - 4
                            color: Theme.error
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        StyledText {
                            text: "Disconnect"
                            font.pixelSize: Theme.fontSizeMedium
                            color: Theme.error
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: dcMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.disconnect()
                    }
                }
            }
        }
    }
}
