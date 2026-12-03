import QtQuick
import QtQuick.Shapes

// AirPods Pro case with lid seam and status light, drawn on a 24x24 grid
Shape {
    id: caseIcon

    property color color: "white"
    property real size: 24

    width: size
    height: size
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillColor: caseIcon.color
        strokeColor: "transparent"
        fillRule: ShapePath.OddEvenFill
        scale: Qt.size(caseIcon.size / 24, caseIcon.size / 24)

        // body
        PathSvg { path: "M 7 4.5 H 17 a 5 5 0 0 1 5 5 V 14.5 a 5 5 0 0 1 -5 5 H 7 a 5 5 0 0 1 -5 -5 V 9.5 a 5 5 0 0 1 5 -5 Z" }
        // lid seam (cut out)
        PathSvg { path: "M 1.5 9.4 H 22.5 V 10.5 H 1.5 Z" }
        // status light (cut out)
        PathSvg { path: "M 10.9 14.6 a 1.1 1.1 0 1 1 2.2 0 a 1.1 1.1 0 1 1 -2.2 0 Z" }
    }
}
