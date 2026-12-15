**Tarea JKmate:** #6791 -- misTareas - Modal seleccion de etiqueta: paginacion de grilla y scroll contenido

## Why

En el modal de selección de etiqueta (`#modal-select-etiqueta`) del formulario `abm/misTareas`, la
grilla del picker de etiquetas (capability `asignacion-etiquetas-tarea`) no tiene paginación
activada. Con un catálogo global de etiquetas que puede crecer, el scroll termina expandiendo el
modal completo en vez de quedar contenido dentro de la grilla, degradando la usabilidad del picker.

La paginación no está apagada por una propiedad de control: `cFuncionesGrillas.js` pagina por
default (`paginado=="0"` → `paging:true`), y `grillaSelEtiqueta` ya nace así. Lo que la apaga es
`cargarGrillaSelEtiqueta()` en `eventos/170421183-FORM_SCRIPTS.js`, que fuerza
`$('#grillaSelEtiqueta').data('paginado','1')` en cada carga -- workaround a propósito para un bug
conocido y pendiente (JKmate #6773/#6781): con paginación + `deferRender:true`, el plugin Select de
DataTables no puede marcar como seleccionada una fila que cae fuera de la página visible (su nodo
DOM todavía no existe), y `marcarFilasSeleccionadasGrilla` tira una excepción (atrapada con
try/catch, pero la fila queda sin marcar).

**Este change ya NO intenta resolver ese bug.** Se confirmó en vivo (consola del navegador, con
paginación real activada vía `$('#grillaSelEtiqueta').data('paginado','0')` + recarga) que tanto el
wrapper `FuncionesGrillas.seleccion` como la API nativa de DataTables (`dt.row(idx).select()`) siguen
sin poder marcar una fila fuera de la página visible -- no hay forma de resolverlo sin tocar
`cFuncionesGrillas.js`, que es de solo lectura en este checkout (no está montado). El desarrollador
decidió mantener el workaround actual (`paginado='1'`, sin paginación real) y acotar el alcance de
este change únicamente al problema de scroll.

## What Changes

- Fijar `.dataTables_scrollBody` de esa grilla con `height: 50vh !important`, para que el scroll
  quede contenido ahí y no en el modal completo.
- La paginación de `grillaSelEtiqueta` queda fuera de alcance (se mantiene el workaround
  `paginado='1'` existente) -- JKmate #6773/#6781 sigue pendiente, sin resolución en este change.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/asignacion-etiquetas-tarea`: el picker de selección múltiple de etiquetas (grilla
  dentro de `#modal-select-etiqueta`) contiene su scroll verticalmente a una altura fija (`50vh`),
  en vez de crecer el modal completo. La grilla sigue sin paginación real (workaround existente).

## Impact

- Código/formulario afectado: `JK3-ADA/Forms/170421183-misTareas/` — control de grilla dentro de
  `#modal-select-etiqueta` (DataTables) y su estilo asociado.
- Tools MCP: el estilo de `.dataTables_scrollBody` se fija vía `modificar_control` sobre el HTMLBOX
  de CSS del formulario. Protocolo de compilación obligatorio (`compilar_y_previsualizar`) después
  del cambio estructural.
- Cambios de BD: sin cambios de esquema (no toca `PROC_LIST_ETIQUETAS_TAREAS` ni la tabla puente).
- Dependencias nuevas: ninguna.
