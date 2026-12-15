**Tarea JKmate:** #5918 -- ABM Consulta General Cliente: botón Ver Parcela en grilla Propuesta/Parcelas

## Why

En el formulario `abm/consultageneralcliente`, panel "Propuesta, Parcelas" (grilla `GRILLAHOJA2`), no
hay forma de abrir la ficha de una parcela asociada a una propuesta sin salir del formulario y
buscarla a mano. El propio código vivo del formulario ya anticipa esta necesidad: el evento
`GRILLAHOJA2_SELECCIONFILA` muestra/oculta un control `BotonVerDetalleParcela` según
`fila.COD_PARCELA`, pero ese control fue eliminado del diseño en algún momento y hoy no existe -- la
lógica de visibilidad queda huérfana y sin efecto.

## What Changes

- Recrear el control `BOTTON` con `ID: BotonVerParcela` dentro del panel "Propuesta, Parcelas"
  (contenedor `CONTROL_FORM_10020273`). **Nota de implementación**: el ID originalmente previsto,
  `BotonVerDetalleParcela`, resultó estar ocupado por el control homónimo viejo (`COD_PROCESO_
  SISTEMA_CONTROL 10020271`, ya inactivo) mencionado más abajo -- la unicidad de `ID` en este
  formulario aplica sin importar `ACTIVO`, y `eliminar_control` no lo libera (solo hace soft-delete).
  Se optó por un ID nuevo en vez de tocar la tabla de metadata de controles directo, por lo que el
  show/hide existente en `GRILLAHOJA2_SELECCIONFILA` sí requirió actualizar sus referencias al nuevo
  ID (ver más abajo) -- ya no queda intacto sin cambios como se planeó originalmente.
- Agregar un control MODAL (`ID: MODAL_INFO_PARCELA`, `COD_TIPO_CONTROL 33`, clase `modal-lg
  modal-xl`) a nivel raíz del formulario, con un control HTMLBOX interno que contiene un
  `<iframe id="FrameInfoParcela">` -- mismo patrón ya usado en `abm/mapaManzanas`
  (`MODA_INFO_PARCELAS` + iframe `#frame`, control `100204182`/`100204183`).
- Agregar el evento CLICK del botón: toma la fila seleccionada de `GRILLAHOJA2`, resetea el `src`
  del iframe a `about:blank`, lo apunta a `/abm/infoparcelas?COD_PARCELA=<código>` y muestra el
  modal con `.modal('show')` -- ya NO navega con `window.location.href` (se descarta ese enfoque).
  **Nota de implementación (corrección de bug, confirmada con el desarrollador)**: `GRILLAHOJA2` no
  tiene columna `CLAVE_PRIMARIA`, así que `FuncionesGrillas.seleccionado('GRILLAHOJA2')` devuelve el
  índice de fila, no `COD_PARCELA` -- verificado en vivo contra DESARROLLO (cliente `28785`) que
  usarlo directo como `COD_PARCELA` habría abierto la parcela equivocada (`COD_PARCELA=0`). El
  código final combina `seleccionado()` (para el índice) con `FuncionesGrillas.obtenerFila(id,
  index).COD_PARCELA` (para el dato real de la fila).
- **Cambio de diseño (post-prueba del desarrollador)**: `BotonVerParcela` deja de mostrarse/ocultarse
  según `fila.COD_PARCELA` -- queda **siempre visible** en `GRILLAHOJA2`. La validación de si la fila
  tiene parcela asociada se mueve al momento del click: si `COD_PARCELA` es nulo (o no hay fila
  seleccionada), el evento CLICK muestra un `BSAlert` informando al usuario que esa propuesta no
  tiene parcela asociada, en vez de abrir el modal. Si tiene `COD_PARCELA`, el flujo sigue igual que
  antes (modal + iframe). Esto implica quitar las líneas `$("#BotonVerParcela").show()/.hide()` de
  `GRILLAHOJA2_SELECCIONFILA` (sin tocar el resto de ese evento, que sigue mostrando/ocultando
  `BotonDeuda`/`BotonContratoSinParcela` igual que antes) y agregar la validación al evento CLICK del
  botón.
- **Refinamiento adicional (post-prueba del desarrollador)**: el aviso al hacer click sin ninguna
  fila seleccionada pasa a ser **distinto** del aviso de "sin parcela asociada" -- informa
  específicamente que hay que seleccionar una fila primero, en vez de reusar el mismo mensaje que el
  caso "fila seleccionada sin parcela".

## Capabilities

### New Capabilities
- `consultageneralcliente/ver-parcela`: botón en la grilla Propuesta/Parcelas que abre la ficha de la
  parcela asociada a la propuesta seleccionada.

### Modified Capabilities
(ninguna -- no existe spec previa para este formulario en `openspec/specs/`)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1002011519-consultageneralcliente` (ruta completa), panel
  "Propuesta, Parcelas" (`CONTROL_FORM_10020273`), grilla `GRILLAHOJA2`
  (`COD_PROCESO_SISTEMA_CONTROL 10020269`) + nuevo control MODAL a nivel raíz del formulario.
- **Tools MCP para el cambio estructural**: `crear_control` (botón `BotonVerParcela` +
  control MODAL `MODAL_INFO_PARCELA` + control HTMLBOX con el iframe embebido) +
  `crear_evento_control` (evento CLICK del botón). `GRILLAHOJA2_SELECCIONFILA` sí se actualiza (vía
  `crear_evento_control`, mismo evento existente) para que su show/hide referencie el nuevo ID del
  botón -- ver nota de implementación arriba.
- **Cambios de BD**: sin cambios de esquema. `COD_PARCELA` ya viene en el dataset de `GRILLAHOJA2` vía
  `PROC_CONTRATOS_CLIENTES_PAR` (columna `CONTROL_GRID_10020269_16`, hoy oculta), no hace falta tocar
  el procedure ni el webservice `contratosClientesPar`.
- **Dependencias nuevas**: ninguna -- no se linkea webservice/browser/reporte nuevo. `abm/infoparcelas`
  se embebe por iframe dentro de un modal Bootstrap, no por una dependencia JK3
  (webservice/browser/reporte) del formulario.
- **Referencia de implementación**: `JK3-ADA/Forms/1002011517-mapaManzanas`, evento
  `1002011517-FORM_SCRIPTS.js` (mecanismo modal + iframe usado como precedente).
