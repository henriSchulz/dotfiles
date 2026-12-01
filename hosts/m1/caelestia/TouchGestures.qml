// Finger gestures for the drawers (iPad cast touchscreen). Upstream drives them through hover and
// emulated mouse drags; here real touch points decide, and the mouse handlers stand back while the
// last input was a finger. Added by caelestia-overlay.
import QtQuick

Item {
    id: root

    required property var area       // Interactions
    required property var panels
    required property var screenState

    property bool touchMode: false
    property bool fired: false

    readonly property real edge: 26         // swipe has to start this close to the edge
    readonly property real distance: 22     // and travel this far to count
    readonly property real longDistance: 220 // right edge: this far opens the session menu

    anchors.fill: parent
    z: 1000

    function move(start: point, pos: point): void {
        const dx = pos.x - start.x;
        const dy = pos.y - start.y;
        const vertical = Math.abs(dy) > Math.abs(dx);

        if (fired || Math.max(Math.abs(dx), Math.abs(dy)) < distance)
            return;

        const s = screenState;
        if (!vertical && dx < 0 && start.x > width - edge && s.osd && -dx > longDistance) {
            s.osd = false;
            panels.osd.hovered = false;
            s.session = true;
            fired = true;
            return;
        }

        if (close(start, dx, dy, vertical))
            fired = true;
        else
            open(start, dx, dy, vertical);
    }

    function close(start: point, dx: real, dy: real, vertical: bool): bool {
        const s = screenState;
        if (vertical && dy < 0 && s.dashboard && start.y > edge && area.withinPanelWidth(panels.dashboard, start.x, start.y)) {
            s.dashboard = false;
        } else if (vertical && dy > 0 && s.launcher && start.y > height - 120) {
            s.launcher = false;
        } else if (vertical && dy > 0 && s.utilities && start.y > height - panels.utilities.height - 20 && area.withinPanelWidth(panels.utilities, start.x, start.y)) {
            s.utilities = false;
        } else if (!vertical && dx > 0 && s.session && start.x > width - panels.sessionWrapper.width - 40) {
            s.session = false;
        } else if (!vertical && dx > 0 && s.osd && start.x > width - panels.osdWrapper.width - 60) {
            s.osd = false;
            panels.osd.hovered = false;
        } else if (!vertical && dx > 0 && s.sidebar && start.x > width - panels.sidebar.width - 30) {
            s.sidebar = false;
        } else {
            return false;
        }
        return true;
    }

    // Opening does not set `fired` for the OSD, so the same swipe can go on to the session menu.
    function open(start: point, dx: real, dy: real, vertical: bool): void {
        const s = screenState;
        if (vertical && dy > 0 && start.y < edge && area.withinPanelWidth(panels.dashboard, start.x, start.y)) {
            s.dashboard = true;
        } else if (vertical && dy < 0 && start.y > height - edge) {
            if (start.x > width * 0.75)
                s.utilities = true;
            else
                s.launcher = true;
        } else if (!vertical && dx < 0 && start.x > width - edge) {
            if (start.y < height * 0.25) {
                s.sidebar = true;
            } else {
                panels.osd.hovered = true; // keeps the hide timer off
                s.osd = true;
                return;
            }
        } else {
            return;
        }
        fired = true;
    }

    PointHandler {
        id: finger

        acceptedDevices: PointerDevice.TouchScreen
        onActiveChanged: {
            if (active) {
                root.touchMode = true;
                root.fired = false;
            }
        }
        onPointChanged: {
            if (active)
                root.move(point.pressPosition, point.position);
        }
    }

    HoverHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onPointChanged: {
            if (hovered && !finger.active)
                root.touchMode = false;
        }
    }
}
