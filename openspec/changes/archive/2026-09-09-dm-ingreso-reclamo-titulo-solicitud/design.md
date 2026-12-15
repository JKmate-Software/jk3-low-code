## Context

El asistente de `abm/ingreso_reclamo` (`eventos/1002011566-FORM_SCRIPTS.js`) arma dinámicamente,
dentro de `#asistente`, cards de tipo → categoría → (cero o más niveles de) subcategoría, todas via
la misma función `obtenerSubCategorias(tipo, tipoCat, cod)` — el click en cualquier card de categoría
o subcategoría llama esa función, que decide si hay que pintar más cards (`crearListadoSubCategoriasReclamos`,
hay hijos) o mostrar el panel de carga de la solicitud (`mostrarOpcionesCatMensaje`, es hoja). No hay
ningún control de "volver un nivel" — la única forma de reiniciar es el botón `REINICIAR`
(`100201424`) o recargar el formulario. Ver proposal.md para el detalle completo del pedido.

Hoy no existe ninguna variable que trackee los NOMBRES de las categorías recorridas — solo se pasan
sus códigos entre funciones. `mostrarOpcionesCatMensaje` deja la categoría hoja en la variable
`categoria` (global implícita, ya existente) con `categoria.CATEGORIA` como su nombre.

## Goals / Non-Goals

**Goals:**
- Cambiar el `TITULO` del control `100201500` (`OBSERVACION`) a "Ingrese a continuación su
  solicitud".
- Mostrar la ruta completa de categorías recorrida (todos los niveles, no solo el primero y el
  último) por encima de ese título, cada vez que se llega a una categoría hoja.
- Cambiar el texto del botón `100201508` de "Registrar Reclamo" a "Registrar solicitud".
- Mostrar, debajo de la ruta de categorías, el texto de ayuda (`TEXTO_AYUDA`) de la categoría hoja
  seleccionada.

**Non-Goals:**
- No se corrige el bug preexistente de `var nom_cat_seleccionada = categoria.CATEGORIA;` (sombreo de
  variable dentro de `mostrarOpcionesCatMensaje`, no relacionado a este pedido) — se deja anotado
  como hallazgo, no se toca en este change.
- No se agrega ninguna forma de "volver un nivel" en el árbol de categorías — la ruta se resetea
  solo en los puntos donde el asistente ya se reinicia hoy (`REINICIAR`, recarga del formulario).
- No se cambia el comportamiento de qué categorías tienen hijos ni la lógica de `ES_AYUDA`/
  `LINK_AYUDA` — se agrega tracking de nombres en paralelo, sin tocar esas ramas.

## Decisions

### 1. Array global `rutaCategoriasSeleccionadas`, poblado en el click de cada card de categoría/subcategoría

Se agrega una variable global nueva en `FORM_SCRIPTS.js` (junto a las demás variables globales del
archivo, ej. `cat_seleccionada`): `var rutaCategoriasSeleccionadas = [];`.

Las cards que hoy generan `href="javascript: obtenerSubCategorias(tipo, tipoCat, cod);"` (en
`crearListadoCategoriasReclamos` y `crearListadoSubCategoriasReclamos` — mismo patrón en ambas) pasan
a llamar una función wrapper nueva, `seleccionarCategoriaYObtenerHijos(tipo, tipoCat, cod, nombre)`,
que hace `rutaCategoriasSeleccionadas.push(nombre); obtenerSubCategorias(tipo, tipoCat, cod);` —
`obtenerSubCategorias` en sí no se modifica, sigue recibiendo los mismos 3 argumentos que siempre.
Como el click ocurre en CUALQUIER card (sea que termine siendo hoja o no), el push pasa igual — para
cuando `mostrarOpcionesCatMensaje` se ejecuta (solo alcanzable para hojas), el array ya tiene todos
los niveles recorridos desde la primera categoría de 2do nivel hasta la hoja, en orden.

Las cards de **tipo de reclamo** (1er nivel, `crearListadoTiposReclamos`) NO llaman a esta función
nueva — llaman a `obtenerCategorias`, sin cambios — así que el array arranca vacío y solo empieza a
llenarse desde el click en una card de categoría (2do nivel) en adelante, consistente con que
"primera categoría" en el pedido se refiere al 2do nivel, no al tipo de reclamo.

**Alternativa descartada**: derivar la ruta completa del lado servidor (un nuevo webservice que
devuelva el path completo desde `COD_CAT_MENSAJE_PADRE` recursivamente). Se descarta por
sobre-ingeniería: la información ya está disponible en el cliente en el momento del click (el nombre
de cada card ya se renderizó), no hace falta ida y vuelta al servidor para reconstruir algo que el
usuario ya recorrió interactivamente.

### 2 (nota de implementación). Desvíos reales encontrados al aplicar 1 y 2

- **`crear_control` no aceptó `tipoControl: "HTMLBOX"`** (ni `"PARRAFO"`), pese a que
  `TIPOS_CONTROLES.NOMBRE`/`MACRO` de la propia base confirman "HTMLBOX" para `COD_TIPO_CONTROL=29`
  (el mismo tipo que ya usa `#asistente`, control `100201423`). `listar_tipos_control` devolvió `{}`
  vacío incluso reconectando el MCP — no hay forma de obtener el catálogo real que la tool acepta.
  El control se creó manualmente desde el IDE por el desarrollador en su lugar.
- **`modificar_control` corrompe caracteres acentuados** al guardar `TITULO`: la "ó" de
  "Ingrese a continuación su solicitud" se guardó como el carácter de reemplazo Unicode U+FFFD
  (confirmado a nivel de bytes en `form.html` compilado, reproducido dos veces). A pedido explícito
  del desarrollador, el `TITULO` final queda sin tilde: "Ingrese a continuacion su solicitud" — ver
  spec.md (actualizado para reflejar el texto real).

Ninguno de los dos es un problema de diseño de este change — son limitaciones puntuales de las tools
del VFS de ADA en esta instancia, documentadas acá para que no se pierdan si alguien retoma este
control o el `TITULO` más adelante.

### 2. Nuevo control HTMLBOX para mostrar la ruta, poblado por JS al mostrar `#DIVRECLAMO`

Se crea un control nuevo (tipo HTMLBOX, mismo tipo que usa `#asistente`) dentro de `DIVRECLAMO`
(`100472`), ubicado antes de `100201500` (`OBSERVACION`, hoy `ORDEN: 1`) — se le da `ORDEN: 0` para
que renderice primero sin necesidad de renumerar los demás hermanos. Contenido inicial:
`<div id="ruta_categoria_seleccionada"></div>`.

Dentro de `mostrarOpcionesCatMensaje`, en la rama donde hoy se hace `$("#DIVRECLAMO").show();`
(cuando `categoria.ES_AYUDA != 1`), se agrega:
`$("#ruta_categoria_seleccionada").text(rutaCategoriasSeleccionadas.join("/"));` — usar `.text()`
(no `.html()`) porque los nombres de categoría son datos, no markup, y `.text()` escapa
automáticamente cualquier carácter especial que tengan.

### 3. Reset de la ruta en los mismos 3 puntos donde el asistente ya se reinicia hoy

`rutaCategoriasSeleccionadas = [];` se agrega en los 3 lugares donde el código ya limpia/reinicia el
estado del asistente (mismo criterio, no se inventa un 4to punto):
- `FORM_ONLOAD.js` (carga inicial del formulario).
- `eventos/1002011566-100201424-REINICIAR_CLICK.js` (botón "Iniciar de nuevo").
- `reiniciarReclamo()` en `FORM_SCRIPTS.js`.

### 4. Escapado del nombre de categoría al embeberlo en el `href="javascript: ..."`

Los nombres de categoría (`CATEGORIA`, texto libre cargado en `CAT_MENSAJE`) se interpolan hoy
directamente en varios lugares del HTML generado (ej. `<h5>` del título de la card) sin escapar
comillas — no es un problema ahí porque van dentro de contenido HTML, no dentro de un string JS. Pero
al pasar el nombre como argumento de `seleccionarCategoriaYObtenerHijos(...)` dentro de un atributo
`href='javascript: ...(...)'` (delimitado por comillas simples), hay dos delimitadores distintos que
proteger, no uno solo:

- El propio atributo HTML `href='...'` — una comilla simple sin escapar en el nombre corta el
  atributo ahí mismo, ANTES de que el navegador llegue a interpretar nada como JS (el parser de HTML
  no entiende de escapes `\'` de JS; solo un escape a nivel HTML, la entidad `&#39;`, sobrevive).
- El string JS del argumento en sí (se eligió delimitarlo con comillas dobles `"..."`, precisamente
  para no introducir más comillas simples propias dentro del atributo) — ahí sí corresponde el
  escape JS estándar `\"` para una comilla doble que venga en el nombre.

Implementado en `escaparNombreParaJS(texto)` (`FORM_SCRIPTS.js`): `'` → `&#39;` (protege el atributo
HTML) y `"` → `\"` (protege el string JS). La redacción original de esta decisión ("reemplazar `'`
por `\'`") quedó corregida durante la implementación — un escape `\'` no protege un atributo HTML,
solo protege un string JS delimitado por comillas simples, que ya no es el caso acá.

### 5. Reuso de `categoria.TEXTO_AYUDA` (ya disponible) para el texto de ayuda bajo la ruta

`mostrarOpcionesCatMensaje` ya llama a `getDatosCatMensajeWeb` y guarda la respuesta completa en la
variable `categoria` (global implícita). La rama `categoria.ES_AYUDA == 1` ya usa
`categoria.TEXTO_AYUDA` hoy (para el HTML de ayuda mostrado en `#infocategoriaobs`) — es el mismo
campo, mismo webservice, misma respuesta. No hace falta ninguna llamada nueva: en la rama `else`
(`ES_AYUDA != 1`, la que muestra `#DIVRECLAMO`) alcanza con leer ese mismo campo y pintarlo con
`.text()` (no `.html()`, mismo criterio que la ruta de categorías — es texto libre cargado por un
operador, no markup de confianza).

Si `TEXTO_AYUDA` viene `null` o vacío, no se muestra ningún texto adicional (el control extendido
queda con ese `<div>` vacío, sin agregar espacio en blanco perceptible más allá del margen ya
existente).

**Control usado**: en vez de `crear_control` para un control nuevo (que en este mismo change ya
falló con `HTMLBOX`/`PARRAFO` como tipos inválidos — ver nota de implementación en la sección 2 de
más arriba), se extiende el mismo HTMLBOX ya creado para la ruta de categorías
(`CONTROL_FORM_1117412243`) agregando un segundo `<div>` a su `TEXTO`:
`<div id="ruta_categoria_seleccionada" class="fw-bold fs-5"></div><div id="texto_ayuda_categoria" class="fw-bold mb-3"></div>`.
Nótese que `mb-3` (el margen inferior) se mueve del primer `div` al segundo, para mantener la
separación visual contra `OBSERVACION` que sigue inmediatamente debajo; el texto de ayuda va en
negrita pero sin el tamaño de fuente mayor (`fw-bold` en ambos divs, `fs-5` solo en la ruta de
categorías — a pedido explícito del desarrollador tras ver el resultado en negrita únicamente en la
ruta).

### 6. Texto del botón "Registrar Reclamo" → "Registrar solicitud"

Mismo criterio que el resto de los textos de este change (título del textarea, ruta de categorías):
todo lo que el usuario ve en el panel de carga habla de "solicitud", no de "reclamo". Cambio simple
de `TITULO` sobre el control `100201508` con `modificar_control`, sin tocar su evento
`CONTROL_FORM_100201508_CLICK` ni ninguna otra propiedad.

## Risks / Trade-offs

- [Un nombre de categoría con comillas simples podría romper el `onclick` si el escapado (Decisión 4)
  tiene algún caso borde no cubierto] → Mitigación: escapado simple y acotado a este único punto
  nuevo; si aparece un caso real que lo rompe, es un fix puntual de una línea, no un rediseño.
- [Agregar `rutaCategoriasSeleccionadas.push(...)` en el click de CADA card, incluso las que no
  terminan siendo hoja, podría dejar el array con entradas de niveles no relevantes si en el futuro
  se agrega una forma de "volver"] → Mitigación: hoy no existe ese control (confirmado), así que no
  es un riesgo actual; si se agrega en el futuro, ese change deberá también hacer `pop()` al volver un
  nivel — queda anotado como algo a tener en cuenta, no a resolver ahora (fuera de alcance).

## Migration Plan

1. `crear_control` para el nuevo HTMLBOX dentro de `DIVRECLAMO` (`ORDEN: 0`).
2. `modificar_control` sobre `100201500` para el nuevo `TITULO`.
3. `modificar_control` sobre `100201508` para el nuevo `TITULO` del botón.
4. `modificar_control` sobre el HTMLBOX del punto 1 para agregar el `<div id="texto_ayuda_categoria">`
   a su `TEXTO`.
5. `compilar_y_previsualizar` y verificar `form.json`/`form.html` con lectura fresca.
6. Editar `FORM_SCRIPTS.js` (variable global, función wrapper, población del control de ruta y del
   texto de ayuda) y los 3 puntos de reset (`FORM_ONLOAD.js`, `REINICIAR_CLICK.js`,
   `reiniciarReclamo()`) — son eventos ya existentes, se editan directamente los `.js` en `eventos/`.
7. Rollback: los controles se revierten con `modificar_control`/`eliminar_control`; los cambios
   de JS se revierten editando los mismos archivos de vuelta (son eventos existentes, no requieren
   ninguna tool de estructura para deshacer el texto).
