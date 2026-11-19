## Why

En el formulario de facturación masiva (`1002011664-facturacion_masiva`), el botón de generar
factura (`BTNGENERAR`) no le da ningún tipo de feedback visual al usuario mientras procesa, y varios
puntos de falla del circuito (datos del comprobante no encontrados al armar el reporte, falta de
configuración de impresión) no muestran ningún mensaje — el usuario ve que "no pasa nada" y no sabe
si la factura se generó o no. Esto ya generó reclamos del cliente **VALLES UNIDOS**. Además, el
procedimiento que arma el comprobante (`PROC_FAC_SEMI_FAC_SER_SEP_X_ENT`) hoy pisa
`COMPROBANTES.OBSERVACIONES` con un texto legal fijo hardcodeado cuando el comprobante arranca con
"B" (leyenda de IVA Art.23 AFIP), sin que el talonario pueda configurar ni desactivar ese texto —
mezclando una decisión de configuración de cliente con lógica de código. Tampoco existe hoy una forma
de que el usuario que factura agregue una observación puntual a un comprobante en particular — solo
hay texto fijo por talonario.

## What Changes

- Agregar un indicador de procesamiento (spinner) durante la ejecución de `BTNGENERAR_CLICK`, visible
  mientras dura el circuito de generación + impresión, y que se oculte tanto en éxito como en
  cualquier punto de error.
- Mostrar mensajes claros de éxito/error en cada paso del circuito de generación e impresión de la
  factura (hoy varios casos de falla no muestran ningún mensaje, en particular al armar los datos
  para la impresión del reporte). El frontend no interpreta ni reformula: los mensajes de error que
  tiene disponibles el `PROCEDURE` (`MENSAJE_ERROR`) se muestran tal cual se reciben.
- **BREAKING**: eliminar de `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` la generación automática del texto legal
  fijo de IVA (Art.23 inc.B R.G.830 AFIP) cuando `NRO_COMPROBANTE STARTING WITH 'B'`. Los clientes que
  necesiten esa leyenda deberán configurarla en `TALONARIOS.OBSERVACIONES` de su talonario.
- Agregar un campo de texto nuevo "Observaciones" al formulario (opcional, en blanco por defecto),
  para que el usuario cargue una observación puntual al momento de facturar.
- `COMPROBANTES.OBSERVACIONES` pasa a tomar siempre la concatenación de `TALONARIOS.OBSERVACIONES`
  del talonario usado para facturar (para cualquier tipo de comprobante, no solo los que arrancan con
  "B") con lo que el usuario cargó en el campo "Observaciones" del formulario, separados por salto de
  línea — en vez de quedar vacío, con solo el texto del talonario, o con el texto fijo.

## Capabilities

### New Capabilities
- `facturacion_masiva/feedback-progreso-y-resultado-generacion`: spinner durante el procesamiento y
  mensajes claros de éxito/error en todo el circuito de generación e impresión de la factura masiva.
- `facturacion_masiva/observaciones-comprobante-desde-talonario`: el texto de
  `COMPROBANTES.OBSERVACIONES` se origina en la combinación de `TALONARIOS.OBSERVACIONES` y una
  observación opcional cargada por el usuario en el formulario, reemplazando el texto legal fijo
  hardcodeado condicionado al comprobante tipo "B".

### Modified Capabilities
(ninguna — no hay specs previos para `facturacion_masiva` sobre estos dos temas)

## Impact

- **Formulario/código afectado**:
  - `JK3-ADA/Forms/1002011664-facturacion_masiva/eventos/1002011664-100202859-BTNGENERAR_CLICK.js`
    (evento ya existente — se edita el `.js` directo; se agrega la lectura del nuevo campo
    "Observaciones" y su envío como parámetro de `generarFacturaSemiXEnt`).
  - `JK3-ADA/Forms/1002011664-facturacion_masiva/eventos/1002011664-FORM_SCRIPTS.js` (funciones
    compartidas, si se necesita una función de spinner/mensajes reutilizable).
- **Tools MCP para cambio estructural**: sí — `crear_control` para el nuevo campo "Observaciones"
  (texto libre, opcional) en `1002011664-facturacion_masiva`, y `agregar_parametro_webservice` para
  sumar el parámetro nuevo (observación del usuario) al webservice `generarFacturaSemiXEnt`.
- **Cambios de BD**: sí — modificación del procedure `PROC_FAC_SEMI_FAC_SER_SEP_X_ENT` (quita el bloque
  `IF NRO_COMPROBANTE STARTING WITH 'B'`, suma un parámetro nuevo para la observación del usuario y
  arma `OBS` concatenando `TALONARIOS.OBSERVACIONES` con ese parámetro). Script en
  `db-scripts/facturacion_masiva/pendientes/`, con su rollback (fuente actual del procedure) en
  `db-scripts/facturacion_masiva/rollback/`.
- **Dependencias**: los webservices usados en `BTNGENERAR_CLICK.js`
  (`generarFacturaSemiXEnt`, `getRepFacturacion`, `getCodFormatoImpWEB3Xtalonario`,
  `getFormatoImpresion`, `seleccionarSemiFac`) no están declarados en
  `dependencias/dependencias.json` (vacío) pese a usarse. Queda señalado para el humano — no se
  linkea en este change salvo pedido explícito.
