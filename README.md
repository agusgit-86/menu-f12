# Menú f12

Una barra chica de accesos rápidos para **KDE Plasma 6**, que se abre con la tecla del lanzador de HP (f12 en muchas notebooks) o con la que elijas. En Linux esa tecla no hace nada: el programa de HP es solo para Windows.

![La barra con los accesos iniciales](docs/barra.png)

> Hecho con [Claude Code](https://claude.com/claude-code) 2.1.330 (Claude Opus 5.6).

## Cómo se usa

| Qué hacés | Qué pasa |
|---|---|
| Tocar f12 | Abre la barra |
| Tocarla de nuevo, Escape o clic afuera | La cierra |
| Dos toques rápidos | Abre la Vista general de KDE (escritorios y ventanas) |
| `1` a `9` | Abre el acceso de esa posición |
| Flechas y Enter, o clic | Abre el acceso elegido (del último se pasa al primero) |
| Clic derecho | Abre la configuración |

## Configuración

Los cambios se guardan solos y se ven en la barra al momento.

- **Accesos:** agregar, quitar y ordenar cualquier programa instalado, además de bloquear la pantalla, suspender, el menú de apagado y WhatsApp Web. Si tenés [Tapa despierta](https://github.com/agusgit-86/tapa-despierta), también se puede prender y apagar desde acá.
- **Aspecto:** lugar en la pantalla, separación del borde, tamaño, márgenes, esquinas, borde, sombra, opacidad, degradé, colores, barra horizontal o vertical, nombres y números. Usa el color de acento del sistema, o el que elijas.
- **Pegada al borde:** la barra puede salir del borde de la pantalla, en tres formas (recta, con curvas u ola) y con cinco animaciones: chicle, gelatina, dominó, rebote y deslizar. Al cerrarla vuelve a meterse en el borde con la misma animación. La velocidad se puede cambiar. Si apagaste las animaciones en KDE, aparece sin moverse.

![Las tres formas: recta, con curvas y ola](docs/formas.png)

![La pestaña Aspecto](docs/aspecto.png)

Otro ejemplo, con nombres, números y sombra:

![La barra con nombres y números](docs/barra-nombres.png)

## Requisitos

- KDE Plasma 6 en Wayland
- PySide6, PyGObject y LayerShellQt

En Fedora:

```bash
sudo dnf install python3-pyside6 python3-gobject-base layer-shell-qt
```

Probado solo en Fedora 44 con Plasma 6.8, en una HP Envy x360 14-es0xxx. En otras distribuciones debería andar, pero los paquetes pueden llamarse distinto.

## Instalar

```bash
git clone https://github.com/agusgit-86/menu-f12.git
cd menu-f12
./install.sh
```

No necesita `sudo`: instala todo en tu carpeta de usuario.

### Usar otra tecla

La barra viene con la tecla del lanzador de HP (`Launch (2)`). Si en tu teclado no abre, elegí otra en **Preferencias del sistema → Atajos → Menú f12**.

## Desinstalar

```bash
./uninstall.sh         # deja tu configuración
./uninstall.sh --todo  # borra también la configuración
```

## Para saber

- **Queda cargada en memoria.** Arranca escondida con la sesión y ocupa unos 80 MB; así abre en alrededor de una décima de segundo, en vez de más de media.
- **Mantener la tecla apretada no hace nada.** En la notebook donde se probó, el teclado tarda 1,5 segundos en avisar que la estás manteniendo; por eso la Vista general se abre con dos toques.
- **La fuerza del desenfoque es de todo KDE.** Se cambia en Preferencias del sistema → Efectos de escritorio → Desenfocar.

## Archivos

```
menu-f12/
├── menu-f12           el programa (Python)
├── menu.qml           el dibujo de la barra
├── menu-f12.desktop   el atajo de teclado
├── menu-f12-inicio.desktop   el arranque con la sesión
├── install.sh / uninstall.sh
└── docs/              imágenes del README
```

La configuración se guarda en `~/.config/menu-f12.json`.

## Créditos

Versión 1.3. Hecho con [Claude Code](https://claude.com/claude-code) 2.1.330 (modelo Claude Opus 5.6), el asistente de programación de Anthropic. Los íconos de las imágenes son del tema Breeze de KDE (LGPL).

## Licencia

MIT
