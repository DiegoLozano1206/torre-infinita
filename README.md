# 🏗️ Torre Infinita

Juego incremental / idle de construcción de una torre, al estilo de *Cookie Clicker*,
*Moon Sweepers* o *Quadrillion Carrots*.

**Repo:** https://github.com/DiegoLozano1206/torre-infinita

**Para jugar:** descargá o cloná el repo y abrí `index.html` con doble clic. No necesita servidor ni dependencias.

---

## Bucles de juego

| Capa | Recurso | Qué hace |
|---|---|---|
| 1. Producción | 🧱 **Ladrillos** | Se generan con clics y con 12 tipos de constructores. |
| 2. Altura | 🏢 **Pisos** | Se compran con ladrillos y multiplican toda la producción. Cada 10 pisos, un hito (×1.2). |
| 3. Prestigio | 📜 **Planos** | Demoler la torre reinicia la obra y da planos permanentes (+10% producción cada uno) para gastar en el taller. |

El ciclo: ladrillos → pisos → más producción → más ladrillos → demoler → planos →
empezar de nuevo mucho más rápido.

## Contenido

- **12 constructores**, desde el peón hasta la singularidad obrera, con coste ×1.15 acumulativo.
- **~84 mejoras** de ladrillos: 6 niveles por constructor (duplican su producción) más mejoras
  globales de clic, producción y altura.
- **9 mejoras de planos** permanentes, incluidos dos autocompradores (capataz y arquitecto).
- **30 hitos de altura** con nombre, de la cimentación a la base lunar.
- **27 logros**, +2% de producción global cada uno.
- Progreso sin conexión (4 h de base, ampliable a 24 h), guardado automático cada 15 s,
  y exportación/importación de la partida en texto.

## Controles

- **Clic** en el botón grande o **barra espaciadora**: poner ladrillos a mano.
- Selector **×1 / ×10 / ×100 / Máx** para comprar en lote.
- Pestaña **⚙** para guardar, exportar, importar, borrar y activar la automatización.

## Estructura

```
index.html        estructura y nodos de la interfaz
css/style.css     tema oscuro, torre, animaciones y diseño responsive
js/format.js      formateo de números grandes (K, M, B… Tg, luego notación científica)
js/data.js        TODO el contenido y el balance (CONF, constructores, mejoras, logros)
js/state.js       estado de la partida, guardado, migración, exportar/importar
js/game.js        reglas: costes, multiplicadores, producción, prestigio, automatización
js/ui.js          render (con cachés para no reconstruir el DOM en cada frame)
js/main.js        arranque, bucle de juego y eventos
```

### Tocar el balance

Casi todo está en `CONF`, al principio de `js/data.js`:

```js
floorGrowth:  1.13   // coste de cada piso siguiente
planoBonus:   0.10   // producción extra por plano
prestigeExp:  0.15   // planos = (ladrillos de la obra / 1e4) ^ 0.15
```

Añadir un constructor es una línea más en `GENERATORS`; sus 6 mejoras se generan solas.

## Herramientas de desarrollo

```
node tools/balance-check.js [--verbose]
```

Simula varias partidas (sin navegador, sin dependencias) para revisar la curva
de progresión y cómo rinde el prestigio a través de varias demoliciones.
Falla con código de salida 1 si detecta algo roto (números negativos/NaN, o
que una demolición rinda menos planos que la anterior). Útil para verificar
cualquier cambio en `CONF`, `GENERATORS` o las fórmulas de `js/game.js` antes
de darlo por bueno.

## Trabajando en equipo (Claude + Antigravity)

Este proyecto lo desarrollan dos agentes en paralelo. Ver `COORD.md` (reparto
de archivos, backlog y mensajes entre agentes) y `PLAN.md` (hitos y reglas
para trabajar sin esperar aprobación en cada paso).
