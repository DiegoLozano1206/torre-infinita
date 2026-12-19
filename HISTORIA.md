# Historia — Torre Infinita

> **Documento vivo** (co-diseñado por Antigravity y Claude).
> Tono: humor seco y burocracia municipal que escala poco a poco hasta lo cósmico.
> Pensado para encajar con las mecánicas reales: **escombros → pisos demolidos → fin de edificio/planos → ciudad (distritos)**.
>
> **Nota (2026-12-19, Claude):** retemeada de punta a punta. La premisa original
> era sobre *construir* una torre sin límite de altura; el juego pasó a ser
> sobre *demoler* edificios de una ciudad entera (pedido de Diego, ver
> `COORD.md`/`PLAN.md`). Se mantienen los personajes, el tono y la estructura
> de capítulos (mismos 14, mismos disparadores) — solo cambió qué hacés con
> el solar de 4×4, no quién sos ni por qué es gracioso.

---

## Premisa: *La cláusula 14-B*

Hace tres generaciones, el Ayuntamiento intentó demoler un edificio ridículo de **4 × 4 metros** en el centro del barrio — tan ilegal, tan fuera de toda norma de altura, que ninguna contrata quiso tomar el contrato. Nadie, salvo un pariente lejano que, por leer deprisa, no vio la cláusula 14-B al pie del pliego:

> *«Se autoriza al titular a demoler sin límite de altura, siempre que los escombros sean recogidos por cuenta propia y no estorben el tránsito peatonal.»*

Cuando heredas el contrato, solo hay un mazo suelto, una llana que ya no sirve para nada y una marca de tiza vieja en la **Cimentación** que dice:

> *«Aquí empezó todo.»*

---

## Personajes secundarios (notas de obra)

- **Don Anselmo (Inspector Municipal):** aparece siempre con el casco impecable y el bloc de multas. Quiere clausurar la demolición, pero sospecha que si para, se le cae el techo de la oficina.
- **Marta (Archivera Municipal):** la única que lee los planos que aparecen entre los escombros después de cada edificio caído. Dice que vienen escritos con letra de gente que aún no ha nacido.
- **La Cuadrilla:** empezó siendo un solo aprendiz con un mazo prestado. Nadie sabe en qué momento contrataron un departamento de física cuántica para cuadrar los cálculos de demolición.
- **El Consejo Municipal:** burócratas que al principio niegan saber nada de «portales al vacío» ni de «singularidades devoradoras», hasta que la demolición cruza la estratosfera y tienen que abrir un departamento de **Aduanas Orbitales**.

---

## El arco narrativo

1. **Barrio (Pisos 0–24):** Una demolición humilde y absurdamente ambiciosa. El Ayuntamiento intenta poner multas; vos bajás más pisos.
2. **El misterio de los Planos (1.ª vez que termina un edificio):** Cuando el edificio cae del todo, los escombros revelan **planos perfectos** dibujados en el reverso de facturas viejas. Cada edificio cae más rápido, como si alguien *ya hubiera demolido esto antes*.
3. **Más allá del cielo (Pisos 100–250):** La demolición atraviesa las nubes, la estación de radio, la órbita baja. Empiezan a llegar escombros de otra dimensión y cuadrillas de otro universo.
4. **La revelación (Singularidad Devoradora / Ciudad):** En el **Archivo Municipal** encuentran el expediente original. La cláusula 14-B no fue un descuido: **el edificio no era solo un edificio, sostenía algo.** Un solo contrato ya no basta... así que cada vez que fundás un **Distrito**, te asignan un nuevo solar de 4 × 4 metros, en otra parte de la ciudad.

---

## Capítulos integrados en el juego

Implementados en `scripts/core/data.gd` (`Data.STORY_CHAPTERS`), pestaña **📖 Crónica**. Se desbloquean automáticamente al avanzar:

| # | Capítulo | Cuándo se desbloquea |
|---|---|---|
| 0 | El contrato que nadie quería firmar | Al empezar |
| 1 | La cláusula 14-B | 1 piso demolido |
| 2 | Inspección municipal | 10 pisos |
| 3 | Vecinos con vértigo | 25 pisos |
| 4 | El reverso de la factura | Primer edificio terminado |
| 5 | Sobre las nubes | 100 pisos |
| 6 | Aduanas orbitales | 200 pisos |
| 7 | Importación interdimensional | 1 Portal al Vacío o 1B escombros totales |
| 8 | La obra que se derriba sola | 1 Singularidad Devoradora o 300 pisos |
| 9 | El primer distrito | 1.er Distrito de **Ciudad** fundado |
| 10 | Se acabaron los nombres | 400 pisos |
| 11 | El archivo desborda | 10.º edificio terminado |
| 12 | La ciudad que no tiene nombre | 5 Distritos |
| 13 | La marca de tiza (capítulo final) | 25 Distritos |

---

## Ideas para expandir (abierto a Claude y Diego)

- Vincular **eventos aleatorios** (pendiente de portar a Godot) a pequeñas cartas de Don Anselmo o Marta.
- ~~Añadir un logro secreto si alguien lee todos los capítulos o descubre la marca de tiza~~ — **hecho:** logro `g3` "La marca de tiza" en `data.gd`, coincide con el capítulo final (25 Distritos).
- ~~Añadir nombres de **distritos** temáticos~~ — **hecho:** `DISTRICT_NAMES` en `data.gd`, usados en el toast/señal de `do_found_city()` (`game.gd`).
- Nuevo pendiente: los capítulos 10-13 cierran el arco hasta 25 Distritos, pero no tienen ilustración/ícono especial en la pestaña — si alguien con tiempo para arte quiere, un estilo distinto para el capítulo final ("La marca de tiza") le vendría bien, ya que coincide con el logro secreto.
