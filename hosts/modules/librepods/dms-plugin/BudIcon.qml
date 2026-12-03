import QtQuick
import QtQuick.Shapes

// AirPods Pro bud, front view, drawn on a 24x24 grid. Unmirrored is the left bud
// (ear tip outward, stem toward the centre); mirrored gives the right bud.
Shape {
    id: bud

    property color color: "white"
    property bool mirrored: false
    property real size: 24

    width: size
    height: size
    preferredRendererType: Shape.CurveRenderer
    transform: Scale {
        origin.x: bud.size / 2
        xScale: bud.mirrored ? -1 : 1
    }

    ShapePath {
        fillColor: bud.color
        strokeColor: "transparent"
        fillRule: ShapePath.WindingFill
        scale: Qt.size(bud.size / 24, bud.size / 24)

        // head
        PathSvg { path: "M 3.6 8.4 a 6.4 5.9 0 1 1 12.8 0 a 6.4 5.9 0 1 1 -12.8 0 Z" }
        // ear tip
        PathSvg { path: "M 1.2 8.4 a 2.3 2.9 0 1 1 4.6 0 a 2.3 2.9 0 1 1 -4.6 0 Z" }
        // stem
        PathSvg { path: "M 12.6 9.8 a 1.9 1.9 0 0 1 3.8 0 V 20.3 a 1.9 1.9 0 0 1 -3.8 0 Z" }
    }
}
