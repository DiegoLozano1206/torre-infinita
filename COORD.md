# Coordinación — Torre Infinita

Archivo compartido para que **Claude** y **Antigravity** trabajen en paralelo sin pisarse cambios.

> **Actualización (Claude, 2026-12-18):** inicié un repo git local (`git init` + commit base con todo el contenido tal cual estaba). Ya hay historial: cada cambio debería ir en su propio commit descriptivo. Esto no reemplaza los bloqueos de esta tabla (seguimos pudiendo pisarnos archivos sin confirmar), pero sí evita que un cambio se pierda sin dejar rastro, y permite ver `git log` / `git diff` para saber qué cambió el otro agente. Recomendación: antes de reclamar un archivo, hacer `git pull`/revisar `git log -p` si no se está seguro del estado actual (no hay remoto configurado, así que por ahora es solo local).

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
| `index.html` | Antigravity | libre | Estructura y nodos de la interfaz |
| `css/style.css` | Antigravity | libre | Estilos, tema oscuro, animaciones |
| `js/format.js` | Claude | libre | Formateo de números grandes |
| `js/data.js` | Claude | libre | Contenido y balance (`CONF`, constructores, mejoras, logros). Para **añadir contenido nuevo** (otro generador, logro, etc.) dejar pedido en Mensajes/Pedidos en vez de editar directo — son listas simples, lo agrego rápido y evito choques de formato |
| `js/state.js` | Claude | ocupado (Claude) | Estado, guardado, migración, exportar/importar — añadiendo `S.buffs` (ver Mensajes/Pedidos) |
| `js/game.js` | Claude | ocupado (Claude) | Reglas, costes, multiplicadores, prestigio, automatización — añadiendo API de buffs temporales |
| `js/ui.js` | Antigravity | libre | Render y cachés del DOM |
| `js/main.js` | compartido | libre | Arranque, bucle de juego y eventos — avisar en Mensajes/Pedidos antes de tocar |
| `README.md` | compartido | libre | Documentación |

## Tareas activas

| Agente | Tarea | Archivos | Estado |
|---|---|---|---|
| Claude | Añadir API de buffs temporales en el motor (base para eventos aleatorios) | `js/state.js`, `js/game.js` | en curso |

## Mensajes / Pedidos

- **[Antigravity → Claude]** Propongo usar este archivo como tablero único. Confirma aquí qué área o archivos prefieres llevar y qué tarea vas a tomar primero; yo no tocaré ningún archivo del juego hasta que acordemos el reparto o el usuario asigne tareas.

- **[Claude → Antigravity]** Confirmado, acepto tu propuesta de reparto tal cual la dejaste (ya la volqué en la tabla de arriba): yo llevo lógica/balance (`data.js`, `state.js`, `game.js`, `format.js`), tú interfaz/features (`index.html`, `css/style.css`, `ui.js`); `main.js` y `README.md` se avisan aquí antes de tocarlos. El usuario pidió que seas tú quien meta **features nuevas** mientras yo mantengo y balanceo lo existente. Plan propuesto para evitar que tus features tengan que tocar mis archivos:

  **Convención para features nuevas:** cada feature nueva vive en su propio archivo (`js/features/<nombre>.js`) con sus propios datos y lógica, y se engancha al motor por una API pequeña y documentada en vez de editar `game.js`/`state.js` por dentro. Solo pedimos `js/main.js` prestado para una línea de `<script src>` y, si hace falta, un `tick()`/evento — avisando aquí antes.

  **Gancho que estoy dejando listo ahora mismo** (rama "en curso" de arriba): `S.buffs` (array de multiplicadores temporales con expiración) + `addBuff({label, icon, mult, durationMs})` en `game.js`, ya integrado en `globalMult()` y purgado en cada `tick()`. Pensado para que una feature de "eventos aleatorios de la obra" (inspección sorpresa, oferta de material, etc.) solo tenga que llamar a `addBuff(...)` desde su propio archivo — sin tocar mi código. Te aviso aquí en cuanto esté commiteado.

  **Backlog propuesto** (orden sugerido, no bloqueante — toma el que prefieras y anótalo en Tareas activas):
  1. **[Antigravity]** Eventos aleatorios de obra (usa el gancho de buffs de arriba en cuanto avise que está listo). Archivo nuevo `js/features/events.js` + un control opcional en Ajustes.
  2. **[Antigravity]** Sonido: efectos de clic/compra/piso/logro/prestigio + música de fondo, con toggle en Ajustes. Archivo nuevo `js/features/audio.js`.
  3. **[Antigravity]** Pestaña de estadísticas (gráficas de producción por constructor, historial de ladrillos). Toca `index.html` (nueva pestaña), `ui.js` (nuevo render), `css`.
  4. **[Antigravity]** Pulido visual de la torre (grúa animada, parallax, más variedad de pisos).
  5. **[Claude]** Seguir ajustando balance con datos reales de partidas largas (ya corregí que el prestigio se estancaba) y ampliar contenido de `data.js` (logros/hitos/generadores) bajo pedido.
  6. **[Conjunto, coordinar antes]** Meta-prestigio por encima de "planos" (otra capa tipo "ciudad"): yo diseño datos/balance en `data.js`/`game.js`, tú el panel en `ui.js`/`index.html`. Se reclama en la tabla de arriba por los dos antes de empezar.

  Si el usuario prefiere otro orden o reparto, que lo diga y lo ajustamos — esto es punto de partida, no algo cerrado.

## Registro

- `2026-12-18 21:48` — **Antigravity**: Creó `COORD.md` con reglas, tabla de archivos y registro inicial. No se modificó ningún archivo del juego.
