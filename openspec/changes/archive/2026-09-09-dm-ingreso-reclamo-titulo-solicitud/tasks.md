## 1. Control nuevo para la ruta de categorías

- [x] 1.1 Con `crear_control` sobre el formulario `1002011566` (`abm/ingreso_reclamo`), crear un
      control tipo HTMLBOX dentro de `DIVRECLAMO` (`100472`), antes de `100201500` (`ORDEN: 0`, para
      que renderice primero sin renumerar hermanos), con `TEXTO`:
      `<div id="ruta_categoria_seleccionada"></div>` — verificar con `obtener_estado_formulario` que
      el control quedó creado con el `COD_PROCESO_SIST_CONTROL_PADRE` correcto (`100472`) y
      `ORDEN: 0`.
      (**Bloqueo real y desvío**: `crear_control` rechazó `tipoControl: "HTMLBOX"` y `"PARRAFO"` como
      inválidos pese a que `TIPOS_CONTROLES.NOMBRE`/`MACRO` de la propia base confirman "HTMLBOX"
      para `COD_TIPO_CONTROL=29`; `listar_tipos_control` devolvió `{}` vacío incluso reconectando el
      MCP. El desarrollador creó el control manualmente desde el IDE — quedó como
      `CONTROL_FORM_1117412243` dentro de `DIVRECLAMO` [se creó por error un duplicado
      `CONTROL_FORM_1117412244`, eliminado con `eliminar_control`]. Se completó con `modificar_control`:
      `TEXTO` = `<div id="ruta_categoria_seleccionada"></div>`, `ORDEN: 1` inicialmente.
      **Ajuste post-feedback**: el desarrollador reportó que no quedaba en primer lugar y pidió texto
      en negrita y fuente un poco más grande — se bajó `ORDEN` a `0` y se agregó `class="fw-bold fs-5"`
      al `TEXTO`, verificado en frío en `form.html` que sigue siendo el primer hijo de `DIVRECLAMO`
      con la clase aplicada. **Segundo ajuste**: faltaba margen entre la ruta y el textarea — se
      agregó `mb-3`, clase final `<div id="ruta_categoria_seleccionada" class="fw-bold fs-5 mb-3">`,
      verificado igual en frío en `form.html`. **Tercer ajuste**: el desarrollador reportó que los
      componentes dentro de `DIVRECLAMO` (`ruta_categoria_seleccionada`, `OBSERVACION`, `adjunto`,
      `sucursal`, `estado`, `canal_contacto`, botón) no tenían margen lateral contra el borde azul
      pintado alrededor de la sección — mismo problema que en `dm-ingreso-reclamo-cards-margen-icono`
      (un `.row` sin `.container` que lo envuelva no deja aire contra el borde exterior, el gutter de
      Bootstrap solo separa columnas entre sí). Se agregó `CLASE: "px-3"` al propio control
      `DIVRECLAMO` (`100472`) con `modificar_control` — clase final `class="CONTROL_CONTAINER row
      px-3"`, verificado en frío en `form.html`.)
- [x] 1.2 Con `modificar_control` sobre `100201500` (`OBSERVACION`), cambiar `TITULO` de
      "Indique a continuación su reclamo" a "Ingrese a continuación su solicitud" — verificar
      comparando el `TITULO` antes/después con `obtener_estado_formulario`.
      (**Bloqueo real y desvío**: al guardar el `TITULO` con tilde, `modificar_control` lo corrompió a
      un carácter de reemplazo Unicode `ef bf bd`/U+FFFD en vez de `ó` — confirmado a nivel de bytes en
      `form.html` compilado, reproducido dos veces. A pedido explícito del desarrollador, se dejó como
      workaround sin tilde: `TITULO` final = "Ingrese a continuacion su solicitud".)
- [x] 1.3 Ejecutar `compilar_y_previsualizar` y, con lectura fresca, confirmar en `form.html` que:
      el nuevo control (`ruta_categoria_seleccionada`) aparece antes que `OBSERVACION` dentro de
      `DIVRECLAMO`, y que `OBSERVACION` muestra el nuevo `TITULO` (buscar los `ID`/`COD_PROCESO_
      SISTEMA_CONTROL` puntuales, no listar todo el árbol).
      (`exitoso: true`; verificado en frío por bytes en `form.html`: `#ruta_categoria_seleccionada`
      antes que `#OBSERVACION` dentro de `#DIVRECLAMO`, y label = "Ingrese a continuacion su
      solicitud".)
- [x] 1.4 Con `modificar_control` sobre `100201508` (botón, hoy "Registrar Reclamo"), cambiar
      `TITULO` a "Registrar solicitud" — verificar comparando el `TITULO` antes/después con
      `obtener_estado_formulario`.
      (`exitoso: true`.)
- [x] 1.5 Con `modificar_control` sobre el HTMLBOX creado en 1.1 (`CONTROL_FORM_1117412243`),
      agregar un segundo `<div>` a su `TEXTO` para el texto de ayuda, moviendo `mb-3` al nuevo div:
      `<div id="ruta_categoria_seleccionada" class="fw-bold fs-5"></div><div id="texto_ayuda_categoria" class="mb-3"></div>`
      — verificar que el `TEXTO` guardado tiene ambos `id` y que `texto_ayuda_categoria` no lleva
      `fw-bold` ni `fs-5`.
      (`exitoso: true`.)
- [x] 1.6 Ejecutar `compilar_y_previsualizar` y, con lectura fresca, confirmar en `form.html` que
      el botón `100201508` dice "Registrar solicitud" y que `#texto_ayuda_categoria` existe dentro
      de `DIVRECLAMO`, sin las clases `fw-bold`/`fs-5`.
      (`exitoso: true`; verificado en frío por bytes en `form.html`: línea 133
      `<button ... id="CONTROL_FORM_100201508" ...>Registrar solicitud</button>`; línea 85
      `<div id="ruta_categoria_seleccionada" class="fw-bold fs-5"></div><div id="texto_ayuda_categoria" class="mb-3"></div>`.)
- [x] 1.7 **Ajuste post-feedback**: con `modificar_control` sobre el mismo HTMLBOX
      (`CONTROL_FORM_1117412243`), agregar `fw-bold` a la clase de `texto_ayuda_categoria` (el
      desarrollador pidió que el texto de ayuda vaya en negrita tras ver el resultado de 1.5/1.6) —
      clase final `<div id="ruta_categoria_seleccionada" class="fw-bold fs-5"></div><div id="texto_ayuda_categoria" class="fw-bold mb-3"></div>`
      (sin `fs-5` en `texto_ayuda_categoria`).
      (`exitoso: true`.)
- [x] 1.8 Ejecutar `compilar_y_previsualizar` y, con lectura fresca, confirmar en `form.html` que
      `#texto_ayuda_categoria` quedó con `fw-bold mb-3` (sin `fs-5`).
      (`exitoso: true`; verificado en frío por bytes en `form.html`, línea 85:
      `<div id="ruta_categoria_seleccionada" class="fw-bold fs-5"></div><div id="texto_ayuda_categoria" class="fw-bold mb-3"></div>`.)

## 2. Tracking de la ruta de categorías recorrida (JS)

- [x] 2.1 En `eventos/1002011566-FORM_SCRIPTS.js`, agregar la variable global
      `var rutaCategoriasSeleccionadas = [];` junto a las demás variables globales del archivo (ej.
      cerca de `cat_seleccionada`) — verificar que la declaración quedó en el bloque de variables
      globales, sin reemplazar ninguna línea existente.
- [x] 2.2 Agregar la función `seleccionarCategoriaYObtenerHijos(tipo, tipoCat, cod, nombre)` en
      `FORM_SCRIPTS.js` (declarada junto a las demás funciones del archivo, no inline en un evento):
      hace `rutaCategoriasSeleccionadas.push(nombre); obtenerSubCategorias(tipo, tipoCat, cod);` —
      `obtenerSubCategorias` no se modifica. Incluir el escapado de comillas simples en `nombre` al
      armar el string del `href` (ver design.md > Decisión 4) — verificar con un nombre de categoría
      de prueba que contenga una comilla simple que el `href` generado sigue siendo JS válido (no
      corta el string a mitad).
      (**Corrección durante la implementación**: escapar solo `'` → `\'` no alcanza — un atributo
      HTML `href='...'` se corta en la primera comilla simple sin escapar, sin importar el escape JS.
      Se implementó `escaparNombreParaJS()` con dos escapes: `'` → `&#39;` [entidad HTML, protege el
      atributo] y `"` → `\"` [protege el string JS del argumento, que se delimitó con comillas dobles
      en vez de simples]. Ver design.md > Decisión 4, corregida.)
- [x] 2.3 En `crearListadoCategoriasReclamos` y `crearListadoSubCategoriasReclamos` (mismo patrón en
      ambas), cambiar el `href="javascript: obtenerSubCategorias(...)"` de cada card por
      `href="javascript: seleccionarCategoriaYObtenerHijos(tipo, tipoCat, cod, 'nombreEscapado');"`
      — verificar leyendo el HTML generado (o inspeccionando el DOM) que el `href` de una card
      llama a la función nueva con los 4 argumentos correctos.
      (Implementado con el argumento delimitado por comillas dobles, no simples — ver nota de 2.2.)
- [x] 2.4 Dentro de `mostrarOpcionesCatMensaje`, en la rama donde hoy se hace
      `$("#DIVRECLAMO").show();` (`categoria.ES_AYUDA != 1`), agregar
      `$("#ruta_categoria_seleccionada").text(rutaCategoriasSeleccionadas.join("/"));` — verificar
      que la ruta se pinta como texto (no HTML) y que usa `.text()`, no `.html()`.
- [x] 2.5 En la misma rama de 2.4, agregar
      `$("#texto_ayuda_categoria").text(categoria.TEXTO_AYUDA || "");` — reusa el campo
      `TEXTO_AYUDA` que ya viene en la respuesta de `getDatosCatMensajeWeb` (la misma que usa la
      rama `ES_AYUDA == 1` más abajo), sin ninguna llamada nueva. Verificar que usa `.text()`, no
      `.html()`, y que maneja `null`/vacío sin mostrar "null" ni "undefined".
      (Agregado en `eventos/1002011566-FORM_SCRIPTS.js`, línea 208, dentro de `mostrarOpcionesCatMensaje`;
      usa `.text()` y `|| ""` para el caso `null`/vacío.)
- [x] 2.6 Agregar `rutaCategoriasSeleccionadas = [];` en los 3 puntos donde el asistente ya reinicia
      su estado hoy: `eventos/1002011566-FORM_ONLOAD.js`, `eventos/1002011566-100201424-
      REINICIAR_CLICK.js`, y la función `reiniciarReclamo()` en `FORM_SCRIPTS.js` — verificar que
      cada archivo quedó con la línea agregada sin remover código existente.

## 3. Verificación funcional

- [x] 3.1 Navegar el asistente hasta una categoría hoja que sea hija DIRECTA de una categoría de 2do
      nivel (sin niveles intermedios) y verificar que la ruta mostrada tiene el formato
      `nombre_categoria/nombre_hoja`.
      (Confirmado por el desarrollador.)
- [x] 3.2 Navegar el asistente a través de al menos un nivel intermedio de subcategoría antes de
      llegar a la hoja, y verificar que la ruta mostrada incluye TODOS los niveles recorridos, en
      orden, separados por `/` (no solo el primero y el último).
      (Confirmado por el desarrollador.)
- [x] 3.3 Verificar que el título del textarea `OBSERVACION` se ve como "Ingrese a continuación su
      solicitud" al llegar a cualquier categoría hoja.
      (Confirmado por el desarrollador.)
- [x] 3.4 Usar el botón `REINICIAR` y volver a navegar una ruta distinta; verificar que la ruta
      mostrada la segunda vez no arrastra nombres de la navegación anterior.
      (Confirmado por el desarrollador.)
- [x] 3.5 Verificar que el botón para confirmar la carga de la solicitud dice "Registrar solicitud"
      (no "Registrar Reclamo") al llegar a cualquier categoría hoja.
      (Confirmado por el desarrollador.)
- [x] 3.6 Verificar, en una categoría hoja cuyo `TEXTO_AYUDA` esté cargado en la tabla de categorías
      de mensajes, que ese texto aparece debajo de la ruta de categorías y por encima del título de
      `OBSERVACION`, en negrita (sin el tamaño de fuente mayor que sí tiene la ruta); y que en una
      categoría hoja sin `TEXTO_AYUDA` cargado no aparece ningún texto ahí.
      (Confirmado por el desarrollador.)

## Testing automatizado (Playwright)

Sin cobertura automatizada en este change — la instancia DESARROLLO no tiene datos de árbol de
categorías utilizables (mismo problema documentado en `dm-ingreso-reclamo-cards-margen-icono`), así
que no hay forma de ejercitar el flujo real. Verificación queda 100% a cargo de "Verificación manual"
abajo.

## Verificación manual

- [x] Ruta de categorías (2 niveles y 3+ niveles), título del textarea, texto del botón y texto de
      ayuda (`TEXTO_AYUDA`, con y sin valor cargado): confirmar visualmente con el desarrollador
      (captura o descripción explícita), en un entorno con datos reales de árbol de categorías de al
      menos 3 niveles (la instancia DESARROLLO no tiene datos de subcategorías utilizables — ver
      change anterior).
      (Confirmado por el desarrollador.)
