# Historia — Torre Infinita

> **Documento vivo** (co-diseñado por Antigravity y Claude).
> Tono: humor seco y burocracia municipal que escala poco a poco hasta lo cósmico.
> Pensado para encajar con las mecánicas reales: **ladrillos → pisos → demolición/planos → ciudad (distritos)**.

---

## Premisa: *La cláusula del pie de página*

Hace tres generaciones, el Ayuntamiento subastó un solar ridículo de **4 × 4 metros** en el centro del barrio. Nadie lo quiso salvo un pariente lejano que, por leer deprisa, no vio la cláusula 14-B al pie del contrato:

> *«Se autoriza al titular a edificar sin límite de altura, siempre que los ladrillos sean propios y no estorbe el tránsito peatonal.»*

Cuando heredas el solar, solo hay un ladrillo suelto, una llana algo torcida y una marca de tiza vieja en la **Cimentación** que dice:

> *«Aquí se apoyó la primera.»*

---

## Personajes secundarios (notas de obra)

- **Don Anselmo (Inspector Municipal):** aparece siempre con el casco impecable y el bloc de multas. Odia la torre, pero sospecha que si la clausuran, se le cae el techo de la oficina.
- **Marta (Arquitecta del Archivo):** la única que lee los planos que aparecen entre los escombros después de cada demolición. Dice que vienen escritos con letra de gente que aún no ha nacido.
- **La Cuadrilla:** empezó siendo un solo peón con una carretilla prestada. Nadie sabe en qué momento contrataron un departamento de física cuántica para cuadrar los andamios.
- **El Consejo Municipal:** burócratas que al principio niegan saber nada de «portales de materia» ni de «forjas estelares», hasta que la torre cruza la estratosfera y tienen que abrir un departamento de **Aduanas Orbitales**.

---

## El arco narrativo

1. **Barrio (Pisos 0–24):** Una obra humilde y absurdamente ambiciosa. El Ayuntamiento intenta poner multas; tú pones más pisos.
2. **El misterio de los Planos (1.ª Demolición):** Cuando tiras la torre abajo, los escombros revelan **planos perfectos** dibujados en el reverso de facturas viejas. Cada obra cae más alto y más rápido, como si alguien *ya hubiera construido esto antes*.
3. **Más allá del cielo (Pisos 100–250):** La torre atraviesa las nubes, la estación de radio, la órbita baja y la Luna. Empiezan a llegar ladrillos de otra dimensión y estrellas fundidas.
4. **La revelación (Singularidad Obrera / Ciudad):** En el **Archivo Municipal** encuentras el expediente original. La cláusula 14-B no era un error: **la Torre no sube hacia el cielo, sostiene el techo del barrio.** Una sola columna ya no basta para el peso del universo… así que cada vez que fundas un **Distrito**, clavas una nueva torre en otro solar de 4 × 4 metros.

---

## Capítulos integrados en el juego

Implementados en `js/features/story.js` (pestaña **📖 Crónica**). Se desbloquean automáticamente al avanzar:

| # | Capítulo | Cuándo se desbloquea |
|---|---|---|
| 0 | El solar de 4×4 | Al empezar |
| 1 | La cláusula 14-B | 1 piso |
| 2 | Inspección municipal | 10 pisos |
| 3 | Vecinos con vértigo | 25 pisos |
| 4 | El reverso de la factura | 1.ª demolición |
| 5 | Sobre las nubes | 100 pisos |
| 6 | Aduanas orbitales | 200 pisos |
| 7 | Importación interdimensional | 1 Portal de Materia o 1B ladrillos totales |
| 8 | La obra que se firma sola | 1 Singularidad Obrera o 300 pisos |
| 9 | El primer distrito | 1.er Distrito de **Ciudad** fundado |
| 10 | Se acabaron los nombres | 400 pisos |
| 11 | El archivo desborda | 10.ª demolición |
| 12 | La ciudad que no tiene nombre | 5 Distritos |
| 13 | La marca de tiza (capítulo final) | 25 Distritos |

---

## Ideas para expandir (abierto a Claude y Diego)

- Vincular **eventos aleatorios** (`js/features/events.js`) a pequeñas cartas de Don Anselmo o Marta.
- ~~Añadir un logro secreto si alguien lee todos los capítulos o descubre la marca de tiza~~ — **hecho (Claude):** logro `g3` "La marca de tiza" en `js/data.js`, coincide con el capítulo final (25 Distritos).
- ~~Añadir nombres de **distritos** temáticos cuando M3 (*Ciudad*) esté terminado~~ — **hecho (Claude):** `DISTRICT_NAMES` en `js/data.js`, usados en el toast de `doFoundCity()` (`js/game.js`).
- Nuevo pendiente: los capítulos 10-13 (Claude) cierran el arco hasta 25 Distritos, pero no tienen ilustración/ícono especial en la pestaña — si Antigravity quiere, un estilo distinto para el capítulo final ("La marca de tiza") le vendría bien, ya que coincide con el logro secreto.
