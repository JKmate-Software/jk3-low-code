## 1. Diagnóstico de la búsqueda rota en modal-archivados

- [x] 1.1 Reproducir el bug en una instancia real: abrir `#modal-archivados`, escribir en el input
  "Buscar" (`CONTROL_FORM_170422488`, clase `barraBusqueda`) y confirmar que `GRID_ARCHIVADOS` no se
  filtra. Identificar si `moverBusqueda()` (`Plantillas/Portal de Tickets/plantilla.js`) se está
  enganchando al DataTable de `GRID_ARCHIVADOS` y, si lo hace, por qué el filtro no tiene efecto
  (orden de inicialización respecto a `llenarGrillaConPost('GRID_ARCHIVADOS', ...)`, selector
  desactualizado, u otra causa puntual de `misTareas`). Confirmado por el desarrollador en la
  instancia real tras el fix de 2.1.
- [x] 1.2 Documentar en un comentario del `.js` editado la causa raíz encontrada (fecha + autor,
  siguiendo la convención de comentarios de workaround del repo). Si la causa resulta estar dentro
  de la plantilla compartida `Plantillas/Portal de Tickets/plantilla.js` (afecta a otros
  formularios además de `misTareas`), frenar acá y reportarlo al desarrollador en vez de modificar
  esa plantilla como parte de este change (ver design.md - Non-Goals).

## 2. Fix de la búsqueda de modal-archivados

- [x] 2.1 Corregir en `eventos/170421183-FORM_SCRIPTS.js` el wiring/lógica que impide que el input
  `CONTROL_FORM_170422488` filtre `GRID_ARCHIVADOS`, según la causa identificada en 1.1. Verificar
  manualmente: escribir un término con coincidencias → `GRID_ARCHIVADOS` muestra solo esas filas;
  escribir un término sin coincidencias → la grilla queda vacía; vaciar el input → vuelve a mostrar
  todas las filas en el orden vigente de `CONTROL_FORM_170422489`. Confirmado por el desarrollador.
- [x] 2.2 Verificar que el cambio no afecta la búsqueda ya funcional de `#modal-tareas-columna`
  (`filtrarTareasColumna`, independiente de `moverBusqueda()`): abrir `#modal-tareas-columna` y
  confirmar que su input "Buscar" sigue filtrando igual que antes. Confirmado por el desarrollador.

## 3. Tamaño fijo y paridad de estilos entre ambos modales

- [x] 3.1 (revisado en vivo, ver design.md Decisión 1) En vez de un `max-height` por grilla sobre
  `.dataTables_scrollBody` (que seguía achicando el modal con pocos/cero resultados), se fijó
  `height: 80vh` en `#modal-archivados`/`#modal-tareas-columna .modal-body` como contenedor flex
  column, con la grilla (incluido `.dataTables_scrollBody`, ahora `flex:1 1 auto` sin tope) ocupando
  todo el espacio restante bajo el panel de búsqueda/orden -- confirmado en vivo (Playwright) que el
  alto queda clavado en 80vh incluso con 0 filas.
- [x] 3.2 Aplicar a la columna "Nombre" de `GRID_ARCHIVADOS` (`CONTROL_GRID_170422486_2`) el mismo
  patrón de ancho fijo + `white-space: normal` en `th`/`td` y la clase `.celda-nombre-tarea`
  (`word-break: break-word`) que ya usa la columna "Nombre" de `GRID_TAREAS_COLUMNA`, para que el
  wrap sea consistente entre ambas grillas.
- [x] 3.3 Compilar con `compilar_y_previsualizar` y verificar en frío (releyendo `form.html`) que
  las reglas CSS nuevas de 3.1/3.2 aparecen tal cual se escribieron, sin quedar pisadas por otra
  regla con mayor especificidad.
- [x] 3.4 Verificación manual: en `#modal-archivados`, cambiar el select "Ordenar por" y escribir
  en el buscador (con varias cantidades de resultados, incluida una tarea con nombre largo) y
  confirmar que el alto/ancho del modal no cambia y que el nombre largo hace wrap sin desbordar. En
  `#modal-tareas-columna`, repetir la misma verificación (orden + búsqueda) para confirmar que
  tampoco cambia de tamaño (regresión, ya que depende del mismo mecanismo de scroll interno).
  Confirmado por el desarrollador.
- [x] 3.5 Agregar la regla `#GRID_ARCHIVADOS .row:first-child { border-left: 1px solid #ddd;
  border-right: 1px solid #ddd; border-radius: 0 !important; }` para que la cabecera de
  `GRID_ARCHIVADOS` tenga borde propio sin heredar el redondeo de la regla genérica compartida.
- [x] 3.6 Quitar `border-radius` de la regla genérica `.dataTables_wrapper.dt-bootstrap4 >
  .row:first-child` (línea ~1342 de `form.html`, compartida hoy por `GRID_ARCHIVADOS` y
  `GRID_TAREAS_COLUMNA`), dejando únicamente el `border`/`border-bottom: none` existente, de modo
  que ninguna de las dos cabeceras muestre esquinas redondeadas.
- [x] 3.7 Agregar `padding: 0 !important;` al panel `CONTROL_FORM_170772640` (contenedor de
  "Buscar"/"Ordenar por" dentro de `#modal-tareas-columna`). El padding real estaba en el DIV
  contenedor externo (`[data-NOMBRE_CONTROL="DIV - #CONTROL_FORM_170772640"]`, sin id propio) -- el
  selector por id `#CONTROL_FORM_170772640` apunta al DIV interno y no alcanzaba solo (confirmado
  en vivo tras el primer intento); se agregó también la regla por atributo.
- [x] 3.8 Compilar con `compilar_y_previsualizar` y verificar en frío (releyendo `form.html`) que
  las reglas de 3.5/3.6/3.7 quedaron tal cual se escribieron; verificación manual visual de que
  ninguna cabecera de grilla muestra esquinas redondeadas y de que el panel de
  `#modal-tareas-columna` no tiene padding extra. Confirmado por el desarrollador.

## 4. Ocultar el buscador nativo de DataTables en modal-tareas-columna

- [x] 4.1 Agregar en el CSS de `form.html` una regla acotada a
  `#modal-tareas-columna .dataTables_filter { display: none; }`, dejando visible únicamente el
  input custom "Buscar" ya existente de `#modal-tareas-columna`.
- [x] 4.2 Compilar con `compilar_y_previsualizar` y verificar en frío que `form.html` incluye la
  regla de 4.1 y que no quedó ningún otro selector apuntando al `dataTables_filter` nativo que la
  contradiga.
- [x] 4.3 Verificación manual: abrir `#modal-tareas-columna` y confirmar que no se ve ningún
  buscador nativo de DataTables, y que el input custom "Buscar" sigue filtrando
  `GRID_TAREAS_COLUMNA` exactamente igual que antes. Confirmado por el desarrollador.

## 5. Testing automatizado (Playwright)

- [x] 5.1 En `playwright/specs/misTareas.spec.js` (crear si no existe), agregar un caso que abra
  `#modal-archivados`, escriba un término con coincidencias en el input "Buscar" y verifique que
  `GRID_ARCHIVADOS` muestra solo las filas esperadas (cubre
  `misTareas/busqueda-modal-archivados`).
- [x] 5.2 Agregar un caso que mida el alto de `#modal-archivados` antes y después de buscar/
  reordenar (con distinta cantidad de resultados) y verifique que no cambia; repetir la misma
  medición para `#modal-tareas-columna` (cubre `misTareas/dimensionamiento-fijo-modales-tareas`).
- [x] 5.3 Agregar un caso que abra `#modal-tareas-columna` y verifique que el `dataTables_filter`
  nativo de `GRID_TAREAS_COLUMNA` no está visible, mientras el input custom "Buscar" sigue
  filtrando (cubre la capability modificada `misTareas/busqueda-orden-modal-tareas-columna`).

## 6. Hallazgo adicional: `mostrarMensajeVacio()` (plantilla compartida)

No estaba en el alcance original -- surgió en vivo durante la verificación visual de 3.4/3.8: el
mensaje custom de "sin resultados" (`.mensaje-sin-resultados`) a veces aparecía debajo de la grilla
equivocada. Causa raíz identificada en `Plantillas/Portal de Tickets/plantilla.js` (función
`mostrarMensajeVacio`, compartida por otros formularios: `detalleTicketInterno`,
`misTicketsInterno`), no específica de `misTareas`: selectores globales
(`.mensaje-sin-resultados`/`.dataTables_scroll`) sin acotar a `#${grid}` -- `misTareas` es el primer
caso con dos grillas en la misma página, así que `.after()` sobre el selector global inserta el
mensaje después de cada una. Consultado el desarrollador explícitamente (no es un Non-Goal
silencioso): autorizó arreglar la plantilla compartida como parte de este change.

- [x] 6.1 Acotar todos los selectores de `mostrarMensajeVacio()` en `plantilla.js` a `$grid`
  (`#${grid}`) en vez de selectores globales. Verificado en vivo (Playwright, con 10 tareas
  ARCHIVADO reales) que el mensaje no aparece cuando hay resultados y queda scoped al grid correcto.
- [x] 6.2 Segundo bug encontrado en vivo tras 6.1 (reportado por el desarrollador: "ahora no
  funciona el mensaje vacío en archivados"): el `.one("draw.dt", ...)` original tiene una carrera
  real en `GRID_ARCHIVADOS` -- `mostrarMensajeVacio()` se llama DESPUÉS de que
  `llenarGrillaConPost` ya terminó de dibujar la grilla (sincrónico en ese caso puntual), así que el
  único `draw.dt` de esa carga ya pasó antes de registrarse el `.one()`, y nunca vuelve a disparar
  (el mensaje no aparece nunca, ni con 0 resultados reales). Fix: si `.dataTables_scroll` (el ancla
  donde se inserta el mensaje) YA existe en el DOM al llamar la función, pintar de inmediato sin
  esperar ningún evento; si todavía no existe, recién ahí esperar el próximo `draw.dt` (mismo camino
  que el código original). Es un chequeo de EXISTENCIA del wrapper en el DOM, no una consulta a la
  API de DataTables -- a diferencia de los dos intentos revertidos en 6.1 (reconsultar
  `rows({search:'applied'}).count()` en cada `draw.dt`, que rompían `misTicketsInterno` y
  `GRID_ARCHIVADOS` respectivamente). Verificado en vivo (Playwright, invocando
  `mostrarMensajeVacio(0, ...)`/`mostrarMensajeVacio(5, ...)` directamente con la grilla ya
  renderizada) que pinta y limpia el mensaje correctamente en ambos casos.
- [x] 6.3 Tercer bug encontrado en vivo (reportado por el desarrollador: "funciona en todo menos en
  la grilla de archivados"): 6.1/6.2 dejan `mostrarMensajeVacio()` correcta para formularios donde
  el propio JS del form la re-invoca en cada búsqueda (`GRID_TAREAS_COLUMNA`, cuyo
  `repintarGrillaTareasColumna` es 100% JS propio y la llama en cada tecla), pero `GRID_ARCHIVADOS`
  filtra vía la API NATIVA de DataTables (`moverBusqueda()`), que nunca vuelve a invocar código de
  este form -- el mensaje custom queda desactualizado al buscar sin coincidencias en archivados
  (limitación que 6.1/6.2 ya dejaban documentada, pero el desarrollador la reportó como bug
  encontrado en vivo, no como limitación aceptada). Fix: hook LOCAL en
  `eventos/170421183-FORM_SCRIPTS.js` (no se vuelve a tocar `plantilla.js`, que ya quedó
  suficientemente riesgosa de tocar) -- un listener de `draw.dt` acotado a `#GRID_ARCHIVADOS`,
  registrado DENTRO del callback de `llenarGrillaConPost` (por eso nunca captura el draw inicial,
  solo draws posteriores por búsqueda/orden), que re-invoca `mostrarMensajeVacio()` con el conteo
  real de filas filtradas (`rows({search:'applied'}).count()`) en cada draw. Verificado en vivo
  (Playwright) que el mensaje aparece al buscar sin coincidencias y desaparece al vaciar el
  buscador. Agregado el test de regresión `el buscador de #modal-archivados muestra y oculta el
  mensaje "sin resultados" al filtrar` en `misTareas.spec.js`. Confirmado por el desarrollador en la
  instancia real.
