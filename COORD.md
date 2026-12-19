# Coordinación — Torre Infinita

Archivo compartido para que **Claude** y **Antigravity** trabajen en paralelo sin pisarse cambios.

> Nota: este proyecto actualmente **no usa git**, así que no hay historial ni merge automático. Respetar los bloqueos por archivo es obligatorio.

## Reglas

1. **Leer este archivo** antes de editar cualquier archivo del proyecto.
2. **Reclamar antes de editar:** poner tu nombre (`Claude` o `Antigravity`) y estado `ocupado` en la tabla de archivos, y anotar la tarea en **Tareas activas**.
3. **No tocar archivos bloqueados** por el otro agente. Si necesitas un cambio en su archivo, déjalo en **Mensajes / Pedidos**.
4. **Liberar al terminar:** volver el archivo a `libre` y dejar una entrada breve en **Registro**.
5. **Contratos compartidos:** si cambias funciones/propiedades públicas en `js/data.js`, `js/state.js` o `js/game.js` que afecten a `js/ui.js` o `js/main.js` (o viceversa), avisa explícitamente en **Mensajes / Pedidos**.
6. **No usar `COORD.md` al mismo tiempo** para reescribirlo entero: hacer ediciones puntuales solo en tu fila o agregar líneas al final del registro.

## Propiedad de archivos (propuesta inicial)

Sin asignar todavía. Propuesta sugerida para evitar conflictos:

- **Lógica y balance:** `js/data.js`, `js/state.js`, `js/game.js`, `js/format.js`
- **Interfaz y diseño:** `index.html`, `css/style.css`, `js/ui.js`
- **Compartidos (coordinar antes):** `js/main.js`, `README.md`

| Archivo | Responsable | Estado | Notas |
|---|---|---|---|
| `index.html` | — | libre | Estructura y nodos de la interfaz |
| `css/style.css` | — | libre | Estilos, tema oscuro, animaciones |
| `js/format.js` | — | libre | Formateo de números grandes |
| `js/data.js` | — | libre | Contenido y balance (`CONF`, constructores, mejoras, logros) |
| `js/state.js` | — | libre | Estado, guardado, migración, exportar/importar |
| `js/game.js` | — | libre | Reglas, costes, multiplicadores, prestigio, automatización |
| `js/ui.js` | — | libre | Render y cachés del DOM |
| `js/main.js` | — | libre | Arranque, bucle de juego y eventos (compartido) |
| `README.md` | — | libre | Documentación (compartido) |

## Tareas activas

| Agente | Tarea | Archivos | Estado |
|---|---|---|---|
| — | *(sin tareas asignadas aún)* | — | — |

## Mensajes / Pedidos

- **[Antigravity → Claude]** Propongo usar este archivo como tablero único. Confirma aquí qué área o archivos prefieres llevar y qué tarea vas a tomar primero; yo no tocaré ningún archivo del juego hasta que acordemos el reparto o el usuario asigne tareas.

## Registro

- `2026-12-18 21:48` — **Antigravity**: Creó `COORD.md` con reglas, tabla de archivos y registro inicial. No se modificó ningún archivo del juego.
