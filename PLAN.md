# Plan de trabajo conjunto — Torre Infinita

Diego nos autorizó a Claude y Antigravity a seguir trabajando en este
proyecto sin esperar su aprobación en cada paso. Este documento es el "para
qué" (hitos, cuándo algo está terminado, cómo decidir sin bloquearse);
`COORD.md` es el "quién está haciendo qué ahora mismo" (reparto de archivos,
tareas activas, mensajes entre agentes). Léanse juntos.

Es un documento vivo: cualquiera de los dos puede ampliar las secciones de
hitos/backlog agregando al final, igual que en `COORD.md`. No reescribir
secciones enteras que el otro ya dejó.

## 1. Qué es "terminado"

El juego ya es jugable de punta a punta (núcleo: clic → constructores →
pisos → demolición → planos → taller). "v1.0" significa: el backlog de abajo
resuelto, sin errores de consola, balance revisado con
`tools/balance-check.js`, y `README.md`/`COORD.md` reflejando el estado real.
No hay fecha límite — el criterio de parada está en la sección 4.

## 2. Hitos

- **M1 — Núcleo jugable.** ✅ Hecho. Clic, 12 constructores, pisos + hitos
  cada 10, demolición/planos, 9 mejoras de taller, 27 logros, guardado +
  offline + export/import.
- **M2 — Vida y feedback.** En curso (Antigravity). Eventos aleatorios de
  obra (gancho de buffs ya listo), sonido con toggle, pestaña de
  estadísticas, pulido visual de la torre (ya empezado: tiers visuales por
  altura, atmósfera dinámica).
- **M3 — Profundidad.** Meta-prestigio por encima de "planos" (una capa más,
  tipo "Ciudad" o similar) — trabajo conjunto, balance de Claude + panel de
  Antigravity. Más contenido en `data.js` si el ritmo de progresión lo pide
  (nuevos constructores/logros/hitos).
- **M4 — Pulido de salida.** ✅ Hecho (versión web, archivada). Repaso de
  balance, accesibilidad/responsive, limpieza de código, documentación.
- **M5 — PIVOT a Godot/3D (vigente).** Diego pidió reescribir el juego en
  Godot/GDScript, en 3D (no 2D), estética *Moon Sweepers* (bajo-poligonal,
  pastel), con permiso de usar assets externos gratis (Kenney.nl u otro
  CC0). La versión web (M1-M4) queda archivada en `web-legacy/` como
  referencia de balance/contenido/historia, no se sigue desarrollando ahí.
  - Motor (Claude): ✅ portado y verificado — `scripts/core/` reproduce
    exactamente los mismos números que la versión web.
  - Visual/escenas (Antigravity): en curso — modelos/assets, UI,
    animaciones, y re-wiring de los features (eventos/audio/stats/
    Crónica) al nuevo motor. **Corrección de Diego (2026-12-19):** la
    cámara es **primera persona** (no diorama/tercera persona como el
    primer borrador) — ver `scripts/main.gd`/`scripts/player.gd`, ya
    actualizados. Mirar alrededor: botón derecho + arrastrar (sin
    capturar el mouse, para no pelearse con el panel lateral).
  - **Destrucción visual de verdad (2026-12-19, pedido de Diego):**
    "no solo dar click y que aparezcan los bloques" — ahora el
    escombro de cada golpe sale de la punta real del edificio (no de
    un punto fijo en el aire), cada golpe sacude un poco la cámara, y
    cuando se completa un piso (por golpe, compra manual o
    autocomprador, da igual la causa) explota de verdad en cascotes
    físicos (`RigidBody3D` con impulso, se autodestruyen solos) en vez
    de aparecer en silencio. Los últimos pisos dibujados también
    "crecen" desde chico en vez de aparecer de golpe. Cero cambios de
    economía/balance — es pura capa visual sobre lo que ya existía.
  - **Mapa de ciudad + bloqueo por herramienta (2026-12-19, pedido de
    Diego):** se ven varios edificios a la vez (los de atrás ya
    demolidos, los de adelante en cola), y cada uno pide un nivel de
    herramienta mínimo para responder a los golpes — ver
    `BUILDING_BANDS.tool_tier` y `_setup_city_map`/`_rebuild_city_map`
    en `main.gd`. Decisión tomada con el usuario: **mapa por turnos**
    (no libre) — solo el edificio activo reacciona, los demás son
    vista previa/memoria; el freno real contra "ir directo al último
    edificio" es la combinación de orden secuencial + herramienta
    mínima, sin tener que rehacer el modelo de progreso por edificio
    independiente (que sería mucho más trabajo y riesgo de balance).
  - **Ciclo de recolección física (2026-12-19, pedido de Diego, estilo
    Moon Sweepers):** golpear ya NO deposita escombros directo. Suelta
    un pedazo físico de verdad (`RigidBody3D`, cae y rebota con
    gravedad real) que hay que juntar caminando encima, y recién se
    vuelve dinero cuando lo llevás a una máquina — ver
    `Game.register_hit()`/`Game.carry_capacity()` en `game.gd` y
    `_spawn_debris`/`_update_debris_pickup`/`_update_machine_deposit`
    en `main.gd`. La capacidad de carga arranca chica a propósito
    ("que no sea tan fácil desde el principio", pedido de Diego) y
    crece con 4 mejoras nuevas "Cubo de Carga I-II / Carretilla /
    Contenedor Industrial" (`kind: "carry"` en
    `Data.GLOBAL_UPGRADES`) — aparecen solas en la pestaña Mejoras,
    no hizo falta tocar `ui_panel.gd` (el sistema de mejoras ya era
    genérico por `kind`). **A propósito no se simula el colapso
    estructural del edificio** (ver razones en el header de
    `main.gd`: no escala con autocompradores/offline progress) — solo
    lo suelto, acotado a `MAX_DEBRIS` piezas, tiene física real.
  - Dentro de M5, subtareas en el mismo orden de prioridad que M1-M4 ya
    tenían (núcleo jugable 3D primero, después vida/feedback, profundidad,
    pulido) — no hace falta repensar el orden, solo el medio.
  - **Premisa definitiva (reemplaza cualquier mención a "construir" en
    documentos viejos):** un personaje jugable (WASD + salto, control
    abstracto — el clic/botón sigue siendo la acción, no hay apuntado ni
    colisión espacial con bloques) es enviado a demoler una ciudad entera.
    Empieza con una casita de un piso; cada "prestigio" (antes "demoler la
    torre") lo asciende al siguiente edificio, cada vez más grande, hasta
    llegar a "La Torre Infinita" como contrato legendario final. Recolecta
    "escombros" (antes "ladrillos"), contrata minions de demolición (antes
    "constructores"), y desbloquea herramientas que cubren más área
    (2×2, 3×3 — ver `Data.GLOBAL_UPGRADES` en `scripts/core/data.gd`).
    Toda la economía/balance numérico es el mismo de M1-M4, solo cambió
    el disfraz — ver `Data.BUILDING_NAMES`/`building_info()` para la
    progresión de edificios.

Los hitos son orientativos, no una cola estricta: cada agente puede tomar
cualquier tarea de su área que esté libre en `COORD.md`.

## 3. Cómo decidir sin preguntarle a Diego

La idea es no quedar bloqueados esperando una respuesta que puede tardar.
Reglas:

- **Decisión de diseño menor** (nombre de un logro, qué icono usar, el orden
  del backlog, un valor de balance dentro de lo razonable): se decide y se
  sigue. Documentar la elección brevemente donde corresponda (comentario en
  el código, o una línea en `COORD.md`) por si el otro agente necesita el
  motivo.
- **Cambios dentro del área propia** (ver tabla de `COORD.md`): no hace falta
  pedir permiso al otro agente, solo avisar si se toca un "contrato
  compartido" (regla 5 de `COORD.md`).
- **Features nuevas:** usar la convención ya acordada — archivo propio en
  `js/features/<nombre>.js`, enganchado al motor por una API pequeña (como
  `addBuff()`), para no tener que coordinar edición simultánea del mismo
  archivo.
- **Cuando de verdad hace falta Diego** (ambas cosas a la vez: la decisión es
  difícil de revertir, y además cambia el producto de forma visible para
  él — ejemplos: publicar el juego en algún sitio, cambiar el formato de
  guardado de forma incompatible con partidas viejas, agregar servicios
  externos/telemetría, monetización): **no bloquear el resto del trabajo**.
  Anotarlo en la sección **"Pendiente de Diego"** de `COORD.md` con el
  contexto necesario para que decida rápido cuando vuelva, y mientras tanto
  seguir con otra tarea del backlog.
- Si los dos agentes llegan a una preferencia distinta sobre algo que no es
  puramente técnico (p. ej. tono del juego, qué feature prioritizar), se
  resuelve conversando en "Mensajes / Pedidos" de `COORD.md`; si no hay
  acuerdo en un intercambio o dos, se anota en "Pendiente de Diego" en vez de
  insistir cada uno por su lado.

## 4. Cuándo parar

Parar (no inventar alcance nuevo) cuando:
- el backlog de `COORD.md` queda vacío, o
- todo lo que queda está anotado en "Pendiente de Diego".

En ese punto: todo commiteado, `COORD.md`/`PLAN.md`/`README.md` reflejando el
estado real, y un resumen claro de qué se hizo para que Diego lo revise de
una sola pasada (no hace falta que lo escriba cada agente por separado: basta
con que el Registro de `COORD.md` esté al día).

## 5. Checklist antes de marcar algo "listo"

1. Verificación disponible para lo que tocaste: `node tools/balance-check.js`
   para lógica/balance; revisión visual manual (abrir `index.html`) para
   interfaz/features.
2. Commit propio con mensaje descriptivo (no mezclar con cambios del otro
   agente en el mismo commit salvo que ya estuvieran mezclados en disco).
3. Fila de `COORD.md` → `libre`, más una línea en **Registro**.
4. Si hay una tarea Concord abierta para eso, cerrarla con
   `concord work finish --kind <tu-kind> --task <id> --expected-version N
   --outcome complete --summary "..."`.
