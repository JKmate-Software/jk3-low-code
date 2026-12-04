## Context

Ver `proposal.md` - Why. Estado actual relevante en
`JK3-ADA/Forms/1125813958-observacionesRetiroExtinto/`:

- Grilla `INDUMENTARIAS` (SELGRID, `COD_PROCESO_SISTEMA_CONTROL` 11258300), llenada con
  `FuncionesGrillas.llenarGrilla` (via `llenarGrillaIndumentaria()`), columnas `DESCRIPCION`,
  `CANT_RECIBIDA`, `NOMBRE_PERSONA_RECIBIO`, `OBSERVACION`, mas `ELIMINAR`.
- `BTN_AGREGAR_INDUMENTARIA` (11258301) dispara `agregarFilaIndumentaria()`, que agrega una fila
  vacia editable con `FuncionesGrillas.agregarFilaInline('INDUMENTARIAS', row)`.
- La columna `DESCRIPCION` (`CONTROL_GRID_11258300_2`) tiene un evento `CLICKBUSCAR` que abre
  `BrowsersJKMT.Iniciar('BrowserIndumentariaFormIndumentaria', ...)` y, al elegir un articulo, fija
  `COD_INDUMENTARIA` + `DESCRIPCION` en la fila (ademas de preservar los otros campos ya tipeados).
- `BTN_GUARDAR_INDUMENTARIA` (11258302) dispara `guardarIndumentaria()`, que recorre
  `FuncionesGrillas.data('INDUMENTARIAS').filas` y llama a los webservices
  `getProximoCodGenerador`, `grabarDevolSemiFormIndum` y `grabarServSepIndumentaria` por cada fila
  con `COD_INDUMENTARIA` cargado. No cambia con este change.
- El framework JK3 tiene un control nativo `MODAL` (`COD_TIPO_CONTROL` 33, contenedor) -- ver
  `skills/esquema-controles.json` del formulario.

## Goals / Non-Goals

**Goals:**
- Reemplazar la edicion inline de fila por un flujo de modal para el alta de un item de
  indumentaria, usable con una sola columna visible por vez en mobile.
- Reutilizar sin cambios el browser de busqueda de articulo y los webservices de guardado.

**Non-Goals:**
- No se rediseña el guardado (`guardarIndumentaria()`) ni el modelo de datos
  (`SERVICIOS_SEPELIOS_INDUMENTA`).
- No se agrega edicion de una fila ya agregada desde la modal (solo alta nueva); la baja sigue
  siendo el icono "Eliminar" de la fila, igual que hoy.
- No se toca ningun otro panel/grilla del formulario.

## Decisions

### La modal es un control nativo `MODAL` (tipo 33), no un `PANEL`/`HTMLBOX` simulando un dialogo
El framework ya expone este tipo de control (ver Context). Usar el nativo evita reimplementar
apertura/cierre/overlay a mano y es consistente con el resto del sistema JK3.
Alternativa descartada: armar la modal con Bootstrap directo sobre un `PANEL`/`HTMLBOX` -- mas
codigo y se aparta del patron de control nativo que ya resuelve esto.

### Estructura de controles hijos de la modal
Dentro del `MODAL` (nombre propuesto `MODAL_AGREGAR_INDUMENTARIA`):
- Un `INPUT SEARCH` (tipo 34, el mismo tipo que ya usa la columna `DESCRIPCION` de la grilla) para
  el articulo, que al click abre `BrowsersJKMT.Iniciar('BrowserIndumentariaFormIndumentaria', ...)`
  y fija `COD_INDUMENTARIA`/`DESCRIPCION` en variables de la modal (no en una fila de grilla todavia).
- Un `INPUT TEXT` para Cant. Recibida (sin `CLASE: jk_Numero` -- ver "Cant. Recibida sin CLASE
  jk_Numero" mas abajo, excepcion a CTRL-02 por un bug de plataforma encontrado en el testing).
- Dos `INPUT TEXT` para Entregado por y Observacion.
- Un boton "Agregar" (tipo BUTTON) que valida que haya articulo elegido y cantidad cargada, arma el
  `row` con la misma forma que usa hoy `agregarFilaIndumentaria()` y llama a
  `FuncionesGrillas.agregarFilaInline('INDUMENTARIAS', row)`, despues limpia los campos de la modal
  y la cierra.

### `BTN_AGREGAR_INDUMENTARIA` se reutiliza como disparador de la modal (no se crea un control nuevo)
En vez de dejar el boton viejo y agregar uno nuevo, se cambia el evento de
`BTN_AGREGAR_INDUMENTARIA` (`BTN_AGREGAR_INDUMENTARIA_CLICK`, hoy `agregarFilaIndumentaria();`) para
que abra la modal (`$('#MODAL_AGREGAR_INDUMENTARIA').modal('show')`) en vez de agregar la fila
inline directo. Mantiene el mismo `ID`/`COD_PROCESO_SISTEMA_CONTROL` (11258301) y titulo "Agregar",
evita un control huerfano, y respeta la decision de reemplazo (no convivencia) ya confirmada con el
desarrollador.
Alternativa descartada: crear un boton nuevo y eliminar/desactivar el viejo -- mas pasos MCP para el
mismo resultado observable, y arriesga el orden show/ocultarSeleccion del modal si se crea sin
cuidado (ver nota de riesgo mas abajo).

### Las columnas de la grilla dejan de ser editables
`CANT_RECIBIDA`, `NOMBRE_PERSONA_RECIBIO`, `OBSERVACION` (y el `CLICKBUSCAR` de `DESCRIPCION`) pasan
a `EDITABLE: 0` via `modificar_columna_grilla`: la grilla queda como listado de lo ya cargado mas la
columna `ELIMINAR`. El evento `CONTROL_GRID_11258300_2_CLICKBUSCAR` dejar de usarse sobre la grilla
(la busqueda de articulo pasa a vivir dentro de la modal) -- no hace falta borrarlo (no existe tool
para eso) pero deja de tener disparador una vez que la columna no sea clickeable.

### Cant. Recibida sin CLASE jk_Numero (excepcion a CTRL-02)

Durante el testing (ver tasks.md 4.1) se encontro un bug de plataforma: un script global de la
plantilla JK3 (`$(document).on('blur', "input[type=text]", ...)`, mayusculiza texto via
`.val(callback)`) no es compatible con el override de `$.fn.val` que usan las clases
`jk_Moneda`/`jk_Numero` en `apiJKMT.js` -- al perder el foco, el valor del campo se corrompe a la
representacion en texto de la funcion callback. Reproducido de forma aislada (un `<input
class="jk_Numero">` ad-hoc sin relacion con este control), confirmando que es un defecto de la
plataforma (nunca antes disparado en este formulario porque el unico `jk_Numero` previo era una
columna de grilla, no un `INPUT TEXT` suelto).

Con el ok del desarrollador, se saco `CLASE: jk_Numero` del campo `MODAL_INDUM_CANT_RECIBIDA`
(controlId 11258319): queda como `INPUT TEXT` plano, sin separador de miles/decimales. Es una
excepcion puntual a CTRL-02 (`docs/convenciones/preferencias-formularios.md`), documentada aca y en
proposal.md, no una resolucion del bug de fondo -- el bug de plataforma sigue latente para
cualquier otro `jk_Numero` fuera de grilla en cualquier formulario del sistema, y queda a criterio
del desarrollador si se arregla en `apiJKMT.js`/la plantilla o se reporta aparte.

### Listado HTML en vez de la grilla nativa (feedback post-implementacion)

Tras ver el resultado, el desarrollador pidio reemplazar tambien la visualizacion de la grilla
`INDUMENTARIAS` (aun de solo lectura, con el chrome de DataTables -- buscador/paginacion/tabla con
scroll horizontal) por un listado mas simple y legible en mobile. Se agrego un control `HTMLBOX`
(`LISTA_INDUMENTARIA`) con un `<div id="LISTA_INDUMENTARIA_CARDS">`, y la grilla nativa se oculta
por completo con CSS (`display: none !important` sobre su wrapper, via
`[data-COD_PROCESO_SISTEMA_CONTROL="11258300"]`). `INDUMENTARIAS` sigue existiendo como fuente de
datos (headless): `guardarIndumentaria()` y `llenarGrillaIndumentaria()` no cambian, siguen leyendo/
escribiendo `FuncionesGrillas.data('INDUMENTARIAS')`. Una funcion nueva `renderListaIndumentaria()`
arma una tarjeta Bootstrap por fila (articulo, cantidad, entregado por, observacion, boton
eliminar), llamada despues de cualquier alta/baja/carga de filas.

Alternativa descartada: dejar la grilla visible solo-lectura (lo implementado en el grupo 1-4) --
mejor que antes, pero el chrome de DataTables (buscador, paginacion, columnas) no aporta nada para
1-2 items y sigue generando scroll horizontal en mobile.

## Risks / Trade-offs

- [Riesgo] Abrir la modal con `.modal('show')` despues de tocar columnas de la grilla rompe
  DataTables si el orden es al reves (ver memoria del proyecto sobre este patron) -> Mitigacion:
  mostrar la modal primero, y solo despues (al confirmar "Agregar") tocar
  `FuncionesGrillas.agregarFilaInline`.
- [Riesgo] Dejar `BTN_AGREGAR_INDUMENTARIA_CLICK` con el mismo `ID` pero logica nueva puede confundir
  si alguien busca "donde se agrega la fila" por el nombre del control -> Mitigacion: dejar un
  comentario corto en el evento nuevo indicando que ahora abre la modal (no agrega fila directo).
- [Riesgo] Filas ya cargadas en una sesion previa (reapertura del formulario) se renderizan con
  `llenarGrillaIndumentaria()`, que no cambia -- hay que confirmar visualmente que las columnas ya
  no editables no rompen el pintado de filas existentes.

## Migration Plan

Sin datos a migrar (cambio de UI/JS, sin impacto de esquema). Pasos de implementacion, en orden:
1. Crear el control `MODAL` y sus hijos (tasks de estructura, MCP).
2. Ajustar `modificar_columna_grilla` sobre las columnas editables de `INDUMENTARIAS`.
3. Reescribir el evento `BTN_AGREGAR_INDUMENTARIA_CLICK` y agregar las funciones nuevas en
   `eventos/1125813958-FORM_SCRIPTS.js`.
4. `compilar_y_previsualizar` y verificar `form.json`/`form.html` (protocolo obligatorio del
   `AGENTS.md` del formulario).
5. Probar en vista mobile (herramientas de dev tools o dispositivo real) antes de cerrar la tarea.

Rollback: si algo falla, `eliminar_control` del `MODAL` creado y revertir
`BTN_AGREGAR_INDUMENTARIA_CLICK`/columnas con otra llamada a `crear_evento_control`/
`modificar_columna_grilla` a los valores originales (documentados en este `design.md`).
