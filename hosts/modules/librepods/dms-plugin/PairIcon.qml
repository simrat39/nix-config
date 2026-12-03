import QtQuick

// Both buds side by side, stems toward the centre
Item {
    id: pair

    property color color: "white"
    property real size: 24
    readonly property real budSize: size * 0.76

    width: size
    height: size

    BudIcon {
        size: pair.budSize
        color: pair.color
        x: -pair.size * 0.08
        y: (pair.size - pair.budSize) / 2
    }

    BudIcon {
        size: pair.budSize
        color: pair.color
        mirrored: true
        x: pair.size - pair.budSize + pair.size * 0.08
        y: (pair.size - pair.budSize) / 2
    }
}
