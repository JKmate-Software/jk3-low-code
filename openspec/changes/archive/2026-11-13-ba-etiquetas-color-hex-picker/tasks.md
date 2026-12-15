## 1. Función compartida de derivación de color de texto

- [x] 1.1 Declarar en `SCRIPT` de `eventos/170421183-FORM_SCRIPTS.js` la función
  `derivarColorTextoEtiqueta(hexFondo)` (conversión hex→HSL, cálculo de luminancia relativa,
  desplazamiento de L ±35pp según umbral claro/oscuro, hex de vuelta) y verificar manualmente con
  3-4 hex de prueba en consola (uno muy claro, uno muy oscuro, dos de L media ej. `#808080`,
  `#6b6b6b`) que el resultado da un color del mismo matiz y contraste legible.
- [x] 1.2 Agregar validación `esHexValido(valor)` (acepta `#rgb` y `#rrggbb`) reutilizable desde el
  alta de etiqueta y desde cualquier otro punto que guarde un hex, y verificar con casos positivos
  (`#fff`, `#2196f3`) y negativos (`amarillo`, `#12`, `rojo123`) en consola.

## 2. Selector de color en `#modal-etiquetas`

- [x] 2.1 Con `modificar_control` (o `crear_control` si corresponde un control nuevo), quitar del
  `#SELECTOR_COLOR_ETIQUETA` los 7 círculos `.circulo-color-etiqueta` predefinidos, dejando solo el
  círculo `.circulo-sin-color` y agregando el ícono de paleta nuevo.
- [x] 2.2 Implementar el popover de Bootstrap del ícono de paleta: `<canvas>` de
  saturación/luminosidad + barra de hue (gradiente CSS), manejo de `mousedown`/`mousemove` con
  jQuery para posicionar el selector, sin control de opacidad — construido sin librerías externas
  (prohibido CDN), reutilizando Bootstrap/jQuery ya cargados por la plantilla.
- [x] 2.3 Al confirmar un color en el popover, actualizar el preview del ícono de paleta
  (`background-color` + `color` vía `derivarColorTextoEtiqueta`) y guardar el hex elegido en
  `#INPUT_COLOR_ETIQUETA`, reemplazando el código de `limpiarFormularioEtiqueta()` que hoy maneja
  los círculos predefinidos.
- [x] 2.4 En `crearEtiquetaPersonal()`, validar el hex con `esHexValido` antes de invocar
  `PROC_INS_ETIQUETA_TAREAS` (mostrando `BSNotify` de error y abortando si no es válido) y confirmar
  que `P_COLOR` se envía como el hexadecimal de fondo.
- [x] 2.5 Ejecutar `compilar_y_previsualizar` y releer en frío (buscando el `ID` puntual del
  `#SELECTOR_COLOR_ETIQUETA` en `form.json`/`form.html`, no listar el árbol completo) para confirmar
  que la estructura del modal quedó como se espera.

## 3. Render con estilo inline en todos los puntos de etiqueta

- [x] 3.1 Actualizar `renderizarEtiquetasPersonales()` (listado del modal "Etiquetas") para armar
  `style="background-color: <hex>; color: <hex-derivado>"` en vez de `badge-<color>`, usando
  `derivarColorTextoEtiqueta`.
- [x] 3.2 Actualizar `renderizarEtiquetasDetalleTarea()` (badge en `#etiqueta-ticket` del detalle de
  tarea) con el mismo criterio.
- [x] 3.3 Actualizar `cargarGrillaSelEtiqueta()` (columna `NOMBRE` de `grillaSelEtiqueta`, picker de
  asignación) con el mismo criterio.
- [x] 3.4 Actualizar `cargarGrillaSelEtiquetasFiltro()` (picker de etiquetas del panel de filtros)
  con el mismo criterio.
- [x] 3.5 Relevar y actualizar el/los `ONPINTARCELDA`/`FuncionesGrillas` de la columna de etiquetas
  del Kanban (buscar comentarios `ba-mistareas-etiquetas-kanban`) para pintar el texto con
  `style="color: <hex-derivado>"` (sin fondo) en vez de `text-<color>`, manteniendo `<div
  class="icon-tag"></div>` a la izquierda con el mismo color.
- [x] 3.6 Buscar en todo `eventos/170421183-FORM_SCRIPTS.js` cualquier otra ocurrencia de
  `badge-' + etiqueta.COLOR` / `text-' + e.COLOR` (o variantes) no cubierta por 3.1-3.5 y
  actualizarla con el mismo criterio, verificando que no quede ningún punto de render armando esas
  clases a partir de `COLOR`/`ETIQUETA_COLOR`.
- [x] 3.7 Ejecutar `compilar_y_previsualizar` tras esta tanda de cambios de eventos y releer en frío
  los archivos afectados para confirmar que se guardó correctamente.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar `playwright/specs/mistareas.spec.js` (o crear uno nuevo si no cubre etiquetas
  todavía) agregando casos: el selector de color del modal "Etiquetas" ya no muestra los círculos
  predefinidos; el ícono de paleta abre el popover con cuadro sat/luz + barra de hue; crear una
  etiqueta con un color hex personalizado y verificar que el badge resultante tiene
  `background-color`/`color` inline coincidentes con el hex elegido y su derivado; intentar guardar
  un hex inválido y verificar el `BSNotify` de error.
- [x] 4.2 Agregar un caso que verifique que la etiqueta con color se ve consistente (mismo fondo,
  texto derivado) en al menos dos de los puntos de render listados en la sección 3 (ej. listado del
  modal "Etiquetas" y columna de etiquetas del Kanban).
