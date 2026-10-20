**Tarea JKmate:** #6324 -- Agregar recuadros de recaudacion (mes/dia/pendiente) en calendario de cierre

## Why

El formulario `abm/funeraria_calendario_cierre` no expone ningún indicador de recaudación de
servicios de sepelio: quien lo usa para gestionar el cierre del día no tiene, a simple vista, cuánto
se cobró en el mes, cuánto se cobró hoy, ni cuánto queda pendiente de cobro. Hoy esa información solo
se puede reconstruir consultando comprobantes y movimientos de fondos manualmente, servicio por
servicio.

## What Changes

- Se agregan 3 controles `HTMLBOX` al formulario `abm/funeraria_calendario_cierre` (codProceso
  `1125813940`), con estilo visual diferenciado (colores) y responsive (`RESPONSIVE`/clases
  Bootstrap, sin anchos fijos):
  - Recaudación total del mes (lo efectivamente **cobrado** en el mes en curso).
  - Recaudación del día (lo efectivamente **cobrado** hoy).
  - Pendiente de cobro (lo **facturado** a servicios de sepelio que todavía no fue cobrado).
- Se crea un procedure nuevo que calcula los 3 totales distinguiendo explícitamente **facturado**
  (`COMPROBANTES.TOTAL` con `COD_SERVICIO_SEPELIO` no nulo) de **cobrado** (comprobantes con
  `COD_MOVIMIENTO_FONDO` asociado o, si están financiados, con cuotas pagas), en vez de devolver un
  único total ya neteado — pedido explícito del desarrollador para poder auditar la diferencia entre
  ambos conceptos.
- Se crea el webservice correspondiente y se linkea al formulario (no existe ninguna dependencia de
  recaudación/cobranza linkeada hoy).
- Se agrega un evento de formulario (`onLoad` o equivalente) que ejecuta el webservice y carga los 3
  valores en los recuadros.

## Capabilities

### New Capabilities
- `funeraria_calendario_cierre/recaudacion-servicios-sepelio`: indicadores de recaudación (cobrado
  mes/día, pendiente de cobro) de servicios de sepelio en el calendario de cierre, con el
  procedure/webservice que los calcula distinguiendo facturado de cobrado.

### Modified Capabilities
(ninguna — no hay specs existentes de este formulario que cambien de comportamiento)

## Impact

- **Formulario afectado**: `abm/funeraria_calendario_cierre` (codProceso `1125813940`),
  `JK3-ADA/Forms/1125813940-funeraria_calendario_cierre/`.
- **Tools MCP para el cambio estructural**: `crear_control` (3 controles HTMLBOX),
  `crear_evento_formulario` (evento que ejecuta el webservice), `crear_webservice_desde_procedure` +
  `linkear_webservice_formulario` (nuevo webservice sobre el procedure creado), seguido de
  `compilar_y_previsualizar`.
- **Cambios de BD**: sí — nuevo stored procedure de solo lectura (sin alterar tablas existentes).
  Se escribe como script en `db-scripts/funeraria_calendario_cierre/pendientes/` a la espera de
  confirmación del desarrollador (ver tasks.md).
- **Dependencias nuevas a declarar en `dependencias.json`**: el nuevo webservice sobre el procedure
  de recaudación (nombre final a definir en design.md).
- No se modifica ningún SP/webservice/browser/reporte existente — `JKMT_DONDE_SE_USA` no aplica
  (el paso 5 de `jkmate-propose` solo corre ante modificaciones de objetos existentes).
