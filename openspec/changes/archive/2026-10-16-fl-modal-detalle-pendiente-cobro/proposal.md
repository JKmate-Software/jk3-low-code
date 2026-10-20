**Tarea JKmate:** #6370 -- Modal con detalle de servicios en deuda desde el recuadro "Pendiente de cobro"

## Why

El recuadro "PENDIENTE DE COBRO" de `abm/funeraria_calendario_cierre` muestra un monto agregado
(`TOTAL_PENDIENTE_COBRO`, calculado por `PROC_GET_RECAUDACION_SERV_SEP`) pero no hay ninguna forma
de ver qué servicios concretos componen esa deuda. El usuario necesita poder hacer clic en el
recuadro y ver el detalle fila por fila para poder gestionar el cobro.

## What Changes

- Al hacer clic en el recuadro "PENDIENTE DE COBRO" (control `11258265`, HTMLBOX `id="pendienteCobroBox"`,
  con un `<button id="pendienteCobroBtn">` HTML plano generado por JS adentro) se abre una modal
  nueva con una grilla de detalle. **Corrección respecto a la tarea JKmate #6370**: la tarea
  identificaba el control origen como `1125848`/`CONTROL_FORM_1125848_CLICK`, pero ese ID en
  realidad corresponde al botón "Consultar" (que solo ejecuta `cargarGridServicios()` y no se toca
  en este change) — confirmado releyendo `form.json` durante la implementación. El HTMLBOX real,
  originalmente `11258237` (`id="pendienteCobro"`), no tenía ningún evento `CLICK` propio ni forma
  de recibirlo (ver design.md — este motor no dispara `CLICK` sobre un `HTMLBOX`); se recreó como
  `11258265` y el click se resuelve con un `<button>` propio + binding jQuery, sin usar el
  mecanismo nativo de eventos de control.
- La grilla lista los servicios que componen el pendiente de cobro histórico, con columnas CODIGO,
  FECHA_INICIO, FALLECIDO y MONTO, replicando la misma lógica de "pendiente" que ya usa
  `PROC_GET_RECAUDACION_SERV_SEP` (comprobantes directos con `PENDIENTE = 1` + cuotas de créditos
  vinculados sin `FECHA_PAGO` ni `FECHA_RENDICION`).
- Nuevo procedure/webservice que devuelve ese detalle fila por fila (el procedure existente solo
  devuelve el agregado).

## Capabilities

### New Capabilities
- `funeraria_calendario_cierre/detalle-pendiente-cobro`: modal con grilla de detalle de los
  servicios que componen el monto de "pendiente de cobro" mostrado en el calendario de cierre.

### Modified Capabilities
(ninguna — no se modifica el cálculo ni el contrato de `PROC_GET_RECAUDACION_SERV_SEP`, que es un
procedure existente cuyo requirement ya está cubierto por `funeraria_calendario_cierre/recaudacion-servicios-sepelio`)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1125813940-funeraria_calendario_cierre/` — control
  `11258237` ("PENDIENTE DE COBRO" original) eliminado y recreado como `11258265` (mismo HTMLBOX,
  `id="pendienteCobroBox"`, `ORDEN=8` para conservar la posición visual); `eventos/FORM_SCRIPTS.js`
  editado (función existente) para renderizar un `<button>` clickeable adentro y manejar el click
  por jQuery. El botón "Consultar" (`1125848`) no se modifica.
- **Controles nuevos**: un control `MODAL` (cod_tipo_control 33, `11258262`) con una grilla
  (`DATAGRID`, `11258263`, 5 columnas — las 4 de negocio + una oculta `COD_SERVICIO_SEPELIO` como
  `CLAVE_PRIMARIA`, ver design.md) para el detalle, más el webservice que la alimenta.
- **Tools MCP**: `crear_control`/`eliminar_control` (recreación del HTMLBOX origen, modal, grilla),
  `agregar_columna_grilla`/`modificar_columna_grilla`, edición directa de `FORM_SCRIPTS.js` (evento
  ya existente) para el render del botón y el handler de click, `crear_webservice_desde_procedure`
  para el nuevo procedure de detalle, `compilar_y_previsualizar` tras cada tanda de cambios de
  estructura.
- **Cambios de BD**: nuevo stored procedure (ej. `PROC_GET_DETALLE_PENDIENTE_COBRO_SERV_SEP`) que
  expone fila por fila lo que hoy `PROC_GET_RECAUDACION_SERV_SEP` solo agrega en
  `TOTAL_PENDIENTE_COBRO` — sin alterar ese procedure existente. Script a escribir en
  `db-scripts/funeraria_calendario_cierre/pendientes/` (ver tasks.md).
- **Dependencias nuevas a declarar**: el nuevo webservice en
  `dependencias/dependencias.json` del formulario (hoy no tiene ningún browser linkeado).
