import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami
import org.kde.layershell as LayerShell

// Ventana común y no PlasmaCore.Window (la de KRunner), que siempre pone sombra.
Window {
    id: menu
    required property var accesos
    required property var lanzador
    required property string lugar  // por ejemplo "abajo" o "arriba izquierda"
    required property var aspecto   // las claves están explicadas en ASPECTO, en menu-f12
    property bool previa: false     // muestra para la ventana de configuración: no recibe teclas ni clics

    readonly property color realce: aspecto.realce || Kirigami.Theme.focusColor
    readonly property color fondo: aspecto.fondo
    readonly property int caida: Math.round(aspecto.sombra / 4)  // la sombra cae un poco hacia abajo
    readonly property int aire: aspecto.sombra + caida           // lugar para la sombra alrededor de la barra

    flags: Qt.FramelessWindowHint | (previa ? Qt.WindowTransparentForInput : 0)
    color: "transparent"

    LayerShell.Window.anchors: (lugar.includes("abajo") ? LayerShell.Window.AnchorBottom : 0)
        | (lugar.includes("arriba") ? LayerShell.Window.AnchorTop : 0)
        | (lugar.includes("izquierda") ? LayerShell.Window.AnchorLeft : 0)
        | (lugar.includes("derecha") ? LayerShell.Window.AnchorRight : 0)
    LayerShell.Window.layer: LayerShell.Window.LayerTop
    LayerShell.Window.keyboardInteractivity: previa
        ? LayerShell.Window.KeyboardInteractivityNone : LayerShell.Window.KeyboardInteractivityOnDemand
    // La barra queda en el mismo lugar con o sin sombra: lo que sobra se sale por el borde
    LayerShell.Window.margins.top: -aire
    LayerShell.Window.margins.bottom: -aire
    LayerShell.Window.margins.left: -aire
    LayerShell.Window.margins.right: -aire
    LayerShell.Window.exclusionZone: 0  // al lado de los paneles, no encima

    width: grid.width + (aspecto.margen + aire) * 2
    height: grid.height + (aspecto.margen + aire) * 2
    visible: true
    onActiveChanged: if (!active && !previa) close()

    // La sombra, recortada con la forma de la barra para que no se vea a través de ella
    Item {
        id: sombra
        anchors.fill: parent
        visible: false
        layer.enabled: menu.aspecto.sombra > 0
        RectangularShadow {
            anchors.fill: parent
            anchors.margins: menu.aire
            radius: menu.aspecto.radio
            blur: menu.aspecto.sombra
            offset.y: menu.caida
            color: Qt.rgba(0, 0, 0, menu.aspecto.fuerza / 100)
        }
    }
    Item {
        id: recorte
        anchors.fill: parent
        visible: false
        layer.enabled: menu.aspecto.sombra > 0
        Rectangle {
            anchors.fill: parent
            anchors.margins: menu.aire
            radius: menu.aspecto.radio
        }
    }
    MultiEffect {
        anchors.fill: parent
        visible: menu.aspecto.sombra > 0
        source: sombra
        maskEnabled: true
        maskInverted: true
        maskSource: recorte
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: menu.aire
        radius: menu.aspecto.radio
        border.width: menu.aspecto.borde
        border.color: menu.realce
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(menu.fondo, menu.aspecto.opacidad / 100) }
            GradientStop {
                position: 1
                readonly property color c: Qt.tint(menu.fondo, Qt.alpha(menu.realce, menu.aspecto.degrade / 100))
                color: Qt.alpha(c, menu.aspecto.opacidad / 100)
            }
        }
    }

    TextMetrics {
        id: letra
        font: Kirigami.Theme.smallFont
        text: "Mg"
    }

    GridView {
        id: grid
        readonly property int lado: menu.aspecto.icono + menu.aspecto.separacion
        anchors.centerIn: parent
        width: menu.aspecto.vertical ? cellWidth : cellWidth * count
        height: menu.aspecto.vertical ? cellHeight * count : cellHeight
        cellWidth: menu.aspecto.nombres ? Math.max(lado, Kirigami.Units.gridUnit * 4) : lado
        cellHeight: menu.aspecto.nombres ? lado + Math.ceil(letra.height) : lado
        interactive: false
        keyNavigationEnabled: true
        focus: true
        model: menu.accesos
        highlight: Item {
            Rectangle {
                anchors.fill: parent
                anchors.margins: Math.max(0, menu.aspecto.separacion / 2 - menu.aspecto.recuadro)
                radius: menu.aspecto.radio
                color: Qt.alpha(menu.realce, 0.3)
                border.width: 1
                border.color: menu.realce
            }
        }
        highlightMoveDuration: 0

        function abrir(i) { menu.lanzador.abrir(i); menu.close() }
        Keys.onReturnPressed: abrir(currentIndex)
        Keys.onEnterPressed: abrir(currentIndex)
        Keys.onEscapePressed: menu.close()
        Keys.onPressed: event => {
            const i = event.key - Qt.Key_1
            if (i >= 0 && i < count) {
                abrir(i)
                event.accepted = true
            }
        }

        delegate: MouseArea {
            required property int index
            required property var modelData
            width: grid.cellWidth
            height: grid.cellHeight
            hoverEnabled: true
            onPositionChanged: grid.currentIndex = index
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    menu.lanzador.configurar()
                    menu.close()
                } else {
                    grid.abrir(index)
                }
            }
            Accessible.role: Accessible.Button
            Accessible.name: modelData.nombre

            Kirigami.Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                y: (grid.lado - height) / 2
                // Achicado con scale: pedido a menos de 24, el tema da versiones de líneas.
                width: Math.max(menu.aspecto.icono, Kirigami.Units.iconSizes.medium)
                height: width
                scale: menu.aspecto.icono / width
                roundToIconSize: false
                source: modelData.icono
                fallback: "application-x-executable"
            }
            Text {
                visible: menu.aspecto.nombres
                y: grid.lado - menu.aspecto.separacion / 2
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                font: Kirigami.Theme.smallFont
                color: Kirigami.Theme.textColor
                text: modelData.nombre
            }
            Text {
                visible: menu.aspecto.numeros && index < 9
                x: 2
                font: Kirigami.Theme.smallFont
                color: Kirigami.Theme.textColor
                text: index + 1
            }
        }
    }
}
