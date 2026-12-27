import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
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
    // lugar alrededor de la barra para la sombra y, si sale animada, para que se pase un poco
    readonly property int aire: aspecto.sombra + caida + (pegada ? Math.ceil(salto * 0.3) : 0)

    // Pegada al borde: "u" es la posición a lo largo del borde y "v" lo que se aleja de él.
    readonly property string costado: {
        const lateral = ["izquierda", "derecha"].find(l => lugar.includes(l)) ?? ""
        const otro = ["abajo", "arriba"].find(l => lugar.includes(l)) ?? ""
        return !aspecto.forma ? "" : aspecto.vertical ? lateral || otro : otro || lateral
    }
    readonly property bool pegada: costado !== ""
    readonly property bool lateral: costado === "izquierda" || costado === "derecha"
    readonly property real salto: (lateral ? grid.width : grid.height) + aspecto.margen * 2
    readonly property real punta: aspecto.forma === "curvas" ? Math.min(Math.max(aspecto.radio, 8), salto / 2)
        : aspecto.forma === "ola" ? salto * 1.2 : 0  // lo que ocupa la forma antes y después de los íconos
    readonly property real largo: (lateral ? grid.height : grid.width) + (aspecto.margen + punta) * 2

    property real t: 1  // la salida, de 0 a 1
    readonly property var duraciones: ({chicle: 800, gelatina: 1000, rebote: 750, deslizar: 350, domino: 950})
    readonly property var quieta: pegada ? contorno(1) : []
    readonly property var curva: pegada ? contorno(t) : []  // la usa también desenfocar(), en menu-f12

    // Cuánto dura la salida; 0 si aparece de una. longDuration es 1 o menos con las animaciones de KDE apagadas
    readonly property real duracion: pegada && Kirigami.Units.longDuration > 1
        ? (duraciones[aspecto.animacion] ?? 0) * 100 / aspecto.velocidad : 0

    function salir() {
        if (duracion) {
            salida.duration = duracion
            salida.restart()
        } else {
            salida.stop()
            t = 1
        }
    }
    NumberAnimation { id: salida; target: menu; property: "t"; from: 0; to: 1 }

    // Al cerrar vuelve por donde vino, más rápido
    property bool yendose: false
    property bool completa: false  // se va después de haber salido del todo; si no, solo retrocede
    function irse() {
        if (!visible || yendose) return
        salida.stop()
        if (duracion) {
            completa = t > 0.95
            yendose = true
            vuelta.restart()
        } else {
            close()
        }
    }
    NumberAnimation {
        id: vuelta
        target: menu
        property: "t"
        to: 0
        // Dominó avanza a la misma velocidad que al entrar
        duration: menu.duracion * (menu.sigue ? 0.41 : 0.33)
        easing.type: Easing.OutCubic  // apurada al principio, que es cuando casi no se mueve
        onFinished: menu.close()
    }
    // Recién con la ventana dibujada: si no, se pierde el principio
    property bool dibujada: false
    Component.onCompleted: preparar()
    function preparar() {  // antes de cada vez que se muestra
        salida.stop()
        vuelta.stop()
        yendose = false
        completa = false
        t = duracion ? 0 : 1
        dibujada = false
        grid.currentIndex = 0
    }
    onFrameSwapped: if (!dibujada) { dibujada = true; salir() }

    function limitar(x) { return Math.min(Math.max(x, 0), 1) }
    function resorte(x, freno, vueltas) { return x <= 0 ? 0 : 1 - Math.exp(-freno * x) * Math.cos(vueltas * x) }
    function picar(x) {
        for (const [desde, hasta, piso] of [[0, 4, 0], [4, 8, 0.75], [8, 10, 0.9375], [10, 11, 0.984375]])
            if (x * 11 < hasta) {
                const y = x * 11 - (desde ? (desde + hasta) / 2 : 0)
                return piso + y * y / 16
            }
        return 1
    }

    // Dónde está en el momento t el punto que termina en (u, v), y de qué tamaño se ve un ícono ahí
    function deformar(u, v, t) {
        if (t >= 1) return {u: u, v: v, k: 1}
        const medio = largo / 2
        const lejos = Math.abs(u - medio) / medio
        let k = 1
        switch (aspecto.animacion) {
        case "chicle":  // el medio tira de las puntas
            k = resorte(limitar(t * 1.5 - lejos * lejos * 0.5), 7, 11)
            return {u: u, v: v * k, k: k}
        case "domino":  // de una punta a la otra
            k = resorte(limitar(t * 1.7 - u / largo * 0.7), 7, 11)
            return {u: u, v: v * k, k: k}
        case "gelatina":  // sale pareja, se pasa y queda temblando, igual para los dos lados; se va derecha
            k = resorte(t, 7, 13)
                + (completa ? 0 : 0.16 * Math.sin(24 * t) * Math.exp(-4 * t) * Math.cos(2 * Math.PI * lejos))
            return {u: medio + (u - medio) * (1 + (1 - k) * 0.06), v: v * k, k: k}
        case "rebote":
            return {u: u, v: v - salto * (1 - picar(t)), k: 1}
        case "deslizar":  // entra derecho desde el borde y frena suave
            return {u: u, v: v - salto * Math.pow(1 - t, 3), k: 1}
        }
        return {u: u, v: v, k: 1}
    }

    // La ida de "domino" sigue el movimiento de la entrada: la punta de arriba (o de la izquierda) avanza sin
    // cambiar de forma hasta la otra, y al final las dos juntas se achican parejo. Así nunca queda un ángulo agudo.
    readonly property bool sigue: completa && aspecto.animacion === "domino"
    function seguir(u, v, t, icono) {
        const inicio = largo * (1 - Math.cbrt(t))  // la raíz deshace el OutCubic de la vuelta: avanza parejo
        const f = Math.min(1, (largo - inicio) / (2 * hombro)), h = hombro * f
        if (icono) {  // los íconos se quedan en su lugar y se achican justo antes de que los alcance la punta
            const celda = lateral ? grid.cellHeight : grid.cellWidth
            const primero = punta + aspecto.margen + celda / 2
            const x = limitar(1 - (inicio + primero - u) / (celda * 0.55))
            return {u: u, v: v * f, k: x * x * (3 - 2 * x) * f}
        }
        return {u: u < hombro ? inicio + u * f : u > largo - hombro ? largo - (largo - u) * f
                    : inicio + h + (u - hombro) / Math.max(largo - 2 * hombro, 1) * (largo - inicio - 2 * h),
                v: v * f, k: f}
    }

    function aPantalla(u, v) {
        return costado === "abajo" ? Qt.point(aire + u, height - v)
            : costado === "arriba" ? Qt.point(aire + u, v)
            : costado === "izquierda" ? Qt.point(v, aire + u) : Qt.point(width - v, aire + u)
    }

    // Las esquinas de adentro, y lo que ocupa cada punta hasta llegar a la parte recta
    readonly property real esquina:
        Math.min(aspecto.radio, salto - (aspecto.forma === "curvas" ? punta : 0), largo / 2 - punta)
    readonly property real hombro: aspecto.forma === "ola" ? salto * 1.6 : punta + esquina

    // El contorno, como una lista de puntos muy juntos para que se pueda deformar
    function contorno(t) {
        const mitad = [], paso = Math.PI / 32, r = esquina
        const mover = sigue && t < 1 ? seguir : deformar
        if (aspecto.forma === "ola") {
            const ancho = hombro
            for (let i = 0; i <= 40; i++) {
                const s = i / 40, q = 1 - s
                mitad.push([ancho * (3 * q * q * s * 0.55 + 3 * q * s * s * 0.45 + s * s * s), salto * (3 * q * s * s + s * s * s)])
            }
        } else {
            if (punta)
                for (let i = 0; i <= 16; i++)
                    mitad.push([punta * Math.sin(i * paso), punta * (1 - Math.cos(i * paso))])
            else
                mitad.push([0, 0])
            for (let i = 0; i <= 16; i++)
                mitad.push([punta + r * (1 - Math.cos(i * paso)), salto - r + r * Math.sin(i * paso)])
        }
        const desde = mitad[mitad.length - 1][0], hasta = largo - desde, n = Math.max(1, Math.ceil((hasta - desde) / 5))
        const todos = mitad.slice()
        for (let i = 1; i < n; i++)
            todos.push([desde + (hasta - desde) * i / n, salto])
        for (const [u, v] of mitad.reverse())
            todos.push([largo - u, v])
        const puntos = todos.map(([u, v]) => { const p = mover(u, v, t); return aPantalla(p.u, p.v) })
        // Se cierra del otro lado del borde, donde no se ve
        const a = mover(0, 0, t).u, b = mover(largo, 0, t).u
        return [aPantalla(a, -80), ...puntos, aPantalla(b, -80), aPantalla(a, -80)]
    }

    component Silueta: Shape {
        property alias trazo: trazo
        width: menu.width
        height: menu.height
        ShapePath {
            id: trazo
            strokeWidth: -1
            fillColor: "black"
            PathPolyline { path: menu.curva }
        }
    }

    flags: Qt.FramelessWindowHint | (previa ? Qt.WindowTransparentForInput : 0)
    color: "transparent"

    LayerShell.Window.anchors: (lugar.includes("abajo") ? LayerShell.Window.AnchorBottom : 0)
        | (lugar.includes("arriba") ? LayerShell.Window.AnchorTop : 0)
        | (lugar.includes("izquierda") ? LayerShell.Window.AnchorLeft : 0)
        | (lugar.includes("derecha") ? LayerShell.Window.AnchorRight : 0)
    LayerShell.Window.layer: LayerShell.Window.LayerTop
    // Con "utility" KWin no le aplica el efecto de abrir y cerrar ventanas, que la achica y la despega del borde
    LayerShell.Window.scope: pegada ? "utility" : "menu-f12"
    LayerShell.Window.keyboardInteractivity: previa
        ? LayerShell.Window.KeyboardInteractivityNone : LayerShell.Window.KeyboardInteractivityOnDemand
    // La barra queda en el mismo lugar con o sin sombra: lo que sobra se sale por el borde
    readonly property int afuera: (pegada ? 0 : aspecto.distancia) - aire
    LayerShell.Window.margins.top: costado === "arriba" ? 0 : afuera
    LayerShell.Window.margins.bottom: costado === "abajo" ? 0 : afuera
    LayerShell.Window.margins.left: costado === "izquierda" ? 0 : afuera
    LayerShell.Window.margins.right: costado === "derecha" ? 0 : afuera
    LayerShell.Window.exclusionZone: 0  // al lado de los paneles, no encima

    width: lateral ? salto + aire : (pegada ? largo : grid.width + aspecto.margen * 2) + aire * 2
    height: pegada && !lateral ? salto + aire : (pegada ? largo : grid.height + aspecto.margen * 2) + aire * 2
    visible: previa  // si no, la muestra mostrar(), en menu-f12
    onActiveChanged: if (!active && !previa) irse()

    // La sombra, recortada con la forma de la barra para que no se vea a través de ella. Se dibuja
    // más grande que la ventana para que, pegada al borde, no se corte antes de llegar a él.
    readonly property int sobra: 64
    Item {
        id: sombra
        anchors.fill: parent
        anchors.margins: -menu.sobra
        visible: false
        layer.enabled: menu.aspecto.sombra > 0
        layer.samples: 4
        RectangularShadow {
            visible: !menu.pegada
            anchors.fill: parent
            anchors.margins: menu.aire + menu.sobra
            radius: menu.aspecto.radio
            blur: menu.aspecto.sombra
            offset.y: menu.caida
        }
        Silueta { visible: menu.pegada; x: menu.sobra; y: menu.sobra + menu.caida }
    }
    Item {
        id: recorte
        anchors.fill: sombra
        visible: false
        layer.enabled: menu.aspecto.sombra > 0
        layer.samples: 4
        Rectangle {
            visible: !menu.pegada
            anchors.fill: parent
            anchors.margins: menu.aire + menu.sobra
            radius: menu.aspecto.radio
        }
        Silueta { visible: menu.pegada; x: menu.sobra; y: menu.sobra }
    }
    MultiEffect {
        anchors.fill: sombra
        visible: menu.aspecto.sombra > 0
        opacity: menu.aspecto.fuerza / 100
        source: sombra
        autoPaddingEnabled: false
        blurEnabled: menu.pegada  // RectangularShadow ya viene difuminada
        blurMax: 64
        blur: menu.aspecto.sombra / 64
        maskEnabled: true
        maskInverted: true
        maskSource: recorte
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }

    readonly property color arriba: Qt.alpha(fondo, aspecto.opacidad / 100)
    readonly property color tinte: Qt.tint(fondo, Qt.alpha(realce, aspecto.degrade / 100))
    readonly property color abajo: Qt.alpha(tinte, aspecto.opacidad / 100)
    Rectangle {
        visible: !menu.pegada
        anchors.fill: parent
        anchors.margins: menu.aire
        radius: menu.aspecto.radio
        border.width: menu.aspecto.borde
        border.color: menu.realce
        gradient: Gradient {
            GradientStop { position: 0; color: menu.arriba }
            GradientStop { position: 1; color: menu.abajo }
        }
    }
    Silueta {
        visible: menu.pegada
        layer.enabled: visible
        layer.samples: 4  // bordes suaves
        trazo.strokeWidth: menu.aspecto.borde || -1
        trazo.strokeColor: menu.realce
        trazo.fillGradient: LinearGradient {
            y1: menu.lateral ? menu.aire : menu.costado === "abajo" ? menu.aire : 0
            y2: menu.lateral ? menu.height - menu.aire : menu.costado === "abajo" ? menu.height : menu.salto
            GradientStop { position: 0; color: menu.arriba }
            GradientStop { position: 1; color: menu.abajo }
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
        x: menu.costado === "izquierda" ? menu.aspecto.margen
            : menu.costado === "derecha" ? menu.width - menu.aspecto.margen - width : (menu.width - width) / 2
        y: menu.costado === "arriba" ? menu.aspecto.margen
            : menu.costado === "abajo" ? menu.height - menu.aspecto.margen - height : (menu.height - height) / 2
        width: menu.aspecto.vertical ? cellWidth : cellWidth * count
        height: menu.aspecto.vertical ? cellHeight * count : cellHeight
        cellWidth: menu.aspecto.nombres ? Math.max(lado, Kirigami.Units.gridUnit * 4) : lado
        cellHeight: menu.aspecto.nombres ? lado + Math.ceil(letra.height) : lado
        interactive: false
        keyNavigationEnabled: true
        keyNavigationWraps: true  // del último se pasa al primero, y al revés
        focus: true
        model: menu.accesos
        // Cuánto hay que correr y achicar, mientras sale, la celda que termina en (cx, cy)
        function viaje(cx, cy) {
            if (menu.t >= 1 || !menu.pegada) return {x: 0, y: 0, k: 1}
            const x = grid.x + cx + cellWidth / 2, y = grid.y + cy + cellHeight / 2
            const mover = menu.sigue ? menu.seguir : menu.deformar
            const p = mover((menu.lateral ? y : x) - menu.aire,
                {abajo: menu.height - y, arriba: y, izquierda: x, derecha: menu.width - x}[menu.costado], menu.t, true)
            const d = menu.aPantalla(p.u, p.v)
            return {x: d.x - x, y: d.y - y, k: Math.max(p.k, 0)}
        }
        highlight: Item {
            id: marca
            readonly property var paso: grid.viaje(x, y)
            transform: Translate { x: marca.paso.x; y: marca.paso.y }
            scale: paso.k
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

        enabled: !menu.yendose
        function abrir(i) { menu.lanzador.abrir(i); menu.irse() }
        Keys.onReturnPressed: abrir(currentIndex)
        Keys.onEnterPressed: abrir(currentIndex)
        Keys.onEscapePressed: menu.irse()
        Keys.onPressed: event => {
            const i = event.key - Qt.Key_1
            if (i >= 0 && i < count) {
                abrir(i)
                event.accepted = true
            }
        }

        delegate: MouseArea {
            id: celda
            readonly property var paso: grid.viaje(x, y)
            transform: Translate { x: celda.paso.x; y: celda.paso.y }
            scale: paso.k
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
                    menu.irse()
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
