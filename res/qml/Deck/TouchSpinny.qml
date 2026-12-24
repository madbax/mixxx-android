import Mixxx 1.0 as Mixxx
// QtQuick 2.15 is required for cursorShape on pointer handlers below.
import QtQuick 2.15
import QtQuick.Controls 2.12

Item {
    id: root

    required property string group
    property bool indicatorVisible: true
    property bool ghostIndicatorVisible: false
    property alias indicator: indicatorContainer.contentItem
    property alias ghostIndicator: ghostIndicatorContainer.contentItem
    // Width of the outer ring, as a fraction of the radius, that bends the
    // tempo instead of scratching, like the side of a player's jog wheel.
    // 0 makes the whole platter scratch.
    property real bendRingWidth: 0
    // Tempo change (as a fraction, 0.08 = 8%) when the ring is turned one
    // full revolution per second
    property real bendSensitivity: 0.08
    readonly property bool bending: scratchHandler.bending

    // Avoid animation short blinking of spinny during startup
    Component.onCompleted: indicatorTransition.enabled = true

    Mixxx.ControlProxy {
        id: samplesControl

        group: root.group
        key: "track_samples"
    }

    Mixxx.ControlProxy {
        id: sampleRateControl

        group: root.group
        key: "track_samplerate"
    }

    Mixxx.ControlProxy {
        id: vinylSpeedTypeControl

        group: root.group
        key: "vinylcontrol_speed_type"
    }

    Mixxx.ControlProxy {
        id: trackLoadedControl

        group: root.group
        key: "track_loaded"
    }

    Mixxx.ControlProxy {
        id: slipEnabledControl

        group: root.group
        key: "slip_enabled"
    }

    Mixxx.SpinnyPosition {
        id: spinnyPosition

        visible: root.indicatorVisible && trackLoadedControl.value > 0
        group: root.group
    }

    Mixxx.ControlProxy {
        id: scratchEnableControl

        group: root.group
        key: "scratch_position_enable"
    }

    // Pitch bend: a speed added to the rate while the ring turns, springs
    // back to 0 when it stops
    Mixxx.ControlProxy {
        id: wheelControl

        group: root.group
        key: "wheel"
    }

    Mixxx.ControlProxy {
        id: scratchPositionControl

        group: root.group
        key: "scratch_position"
    }

    // Use the deck's configured vinyl speed, falling back to 33.33 RPM
    readonly property real rpm: vinylSpeedTypeControl.value > 0
        ? vinylSpeedTypeControl.value : 33.33
    readonly property real rps: Math.PI * rpm / 60.0
    readonly property real frameRate: sampleRateControl.value
    readonly property bool positionDataValid: spinnyPosition.valid &&
        isFinite(samplesControl.value) && samplesControl.value > 0 &&
        isFinite(sampleRateControl.value) && sampleRateControl.value > 0
    readonly property bool ghostVisible: root.ghostIndicatorVisible &&
        root.indicatorVisible &&
        trackLoadedControl.value > 0 &&
        slipEnabledControl.value > 0 &&
        spinnyPosition.valid

    Control {
        id: ghostIndicatorContainer

        anchors.fill: parent
        opacity: root.ghostVisible ? 1 : 0
        visible: opacity > 0
        z: 0

        transform: Rotation {
            property real totalFrames: samplesControl.value / 2
            property real positionSeconds: root.positionDataValid
                ? spinnyPosition.slipPosition * totalFrames / sampleRateControl.value : 0
            property real rotationFactor: roundsPerSecond * positionSeconds % 1
            property real roundsPerSecond: root.rps / Math.PI

            origin.x: root.width / 2
            origin.y: root.height / 2
            angle: 360 * rotationFactor
        }
    }

    Control {
        id: indicatorContainer

        anchors.fill: parent
        visible: opacity > 0
        z: 1

        contentItem: Rectangle {
            height: root.height / 2
            width: height / 12
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
        }

        transform: Rotation {
            id: indicatorRotation

            property real totalFrames: samplesControl.value / 2
            property real positionSeconds: root.positionDataValid
                ? spinnyPosition.playPosition * totalFrames / sampleRateControl.value : 0
            property real rotationFactor: indicatorRotation.roundsPerSecond * indicatorRotation.positionSeconds % 1
            property real roundsPerSecond: root.rps / Math.PI

            origin.x: root.width / 2
            origin.y: root.height / 2
            angle: 360 * rotationFactor
        }

        states: State {
            name: "hidden"
            when: !root.indicatorVisible

            PropertyChanges {
                target: indicatorContainer
                opacity: 0
            }
        }

        transitions: Transition {
            id: indicatorTransition

            enabled: false
            to: "hidden"
            reversible: true

            PropertyAnimation {
                property: "opacity"
                duration: 150
            }
        }
    }

    // Keeps the grab cursor on desktop, where the PointHandler below only
    // sets it while a button is held.
    HoverHandler {
        cursorShape: scratchHandler.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        enabled: trackLoadedControl.value > 0
    }

    // A PointHandler tracks one touch point (or the mouse) on its own, so
    // both decks can be scratched at the same time with two fingers. A
    // MouseArea would only ever see the single synthesized mouse pointer.
    PointHandler {
        id: scratchHandler

        property real lastAngle: 0
        property bool bending: false
        property real lastTime: 0
        // Smoothed angular speed of the ring, radians per second
        property real angularSpeed: 0

        function getAngle(position) {
            return Math.atan2(position.y - root.height / 2, position.x - root.width / 2);
        }

        function isOnRing(position) {
            if (root.bendRingWidth <= 0) {
                return false;
            }
            const radius = Math.min(root.width, root.height) / 2;
            const distance = Math.hypot(position.x - root.width / 2, position.y - root.height / 2);
            return distance >= radius * (1 - root.bendRingWidth);
        }

        function setBend(speed) {
            scratchHandler.angularSpeed = speed;
            const bend = speed / (2 * Math.PI) * root.bendSensitivity;
            wheelControl.value = Math.max(-0.5, Math.min(0.5, bend));
        }

        acceptedButtons: Qt.LeftButton
        enabled: trackLoadedControl.value > 0
        cursorShape: active ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        onActiveChanged: {
            if (scratchHandler.active) {
                const position = scratchHandler.point.position;
                scratchHandler.lastAngle = scratchHandler.getAngle(position);
                scratchHandler.lastTime = Date.now();
                scratchHandler.bending = scratchHandler.isOnRing(position);
                if (scratchHandler.bending) {
                    scratchHandler.setBend(0);
                    bendDecay.start();
                } else {
                    scratchPositionControl.value = 0.0;
                    scratchEnableControl.value = 1;
                }
            } else {
                if (scratchHandler.bending) {
                    bendDecay.stop();
                    scratchHandler.setBend(0);
                    scratchHandler.bending = false;
                } else {
                    scratchEnableControl.value = 0;
                }
            }
        }

        onPointChanged: {
            if (!scratchHandler.active) {
                return;
            }
            const currentAngle = scratchHandler.getAngle(scratchHandler.point.position);
            let delta = currentAngle - scratchHandler.lastAngle;

            // Normalize to [-π, π] to handle atan2 boundary crossing
            while (delta > Math.PI) delta -= 2 * Math.PI;
            while (delta < -Math.PI) delta += 2 * Math.PI;

            scratchHandler.lastAngle = currentAngle;

            if (scratchHandler.bending) {
                // Faster while turning clockwise, slower anticlockwise,
                // in proportion to how fast the ring turns
                const now = Date.now();
                const seconds = Math.max(0.008, (now - scratchHandler.lastTime) / 1000);
                scratchHandler.lastTime = now;
                const speed = delta / seconds;
                scratchHandler.setBend(scratchHandler.angularSpeed * 0.5 + speed * 0.5);
                return;
            }

            if (isNaN(sampleRateControl.value) || sampleRateControl.value <= 0) {
                console.error(`Could not find a valid sample rate on group ${root.group}, got ${sampleRateControl.value}`);
                return;
            }
            // Convert angular delta (radians) to samples:
            // samples = radians * (frameRate * 2) / (2π * rps)
            //         = radians * frameRate / (π * rps)
            scratchPositionControl.value += delta * root.frameRate / root.rps;
        }
    }

    // A finger resting on the ring without turning it lets the tempo spring
    // back, like a jog wheel that stops
    Timer {
        id: bendDecay

        interval: 40
        repeat: true

        onTriggered: {
            if (Date.now() - scratchHandler.lastTime < 60) {
                return;
            }
            const speed = scratchHandler.angularSpeed * 0.5;
            scratchHandler.setBend(Math.abs(speed) < 0.05 ? 0 : speed);
        }
    }
}
