**Tarea JKmate:** #6354 -- Consulta general de clientes: grilla de trazabilidad de cesiones de derechos (Tepic)
**Ticket JKmate:** #71796 -- Trazabilidad Cesión de derechos

## Why

`GRILLA_CESIONES` de `abm/consultageneralcliente` (change archivado
`2026-10-19-amo-consultageneralcliente-trazabilidad-cesiones`) identifica al cedente y al receptor de cada
cesión por la posición de la fila en `HIST_CONTRATOS_CLIENTES` (`ORDEN`). La titularidad la define el carácter
de la persona, no su posición: el pedido de mejora sobre la tarea #6354 es que el cliente analizado como
cedente o receptor sea el que en `HIST_CONTRATOS_CLIENTES` referencia un `CARACTER_TITULARES` con
`TIPO_CARACTER = 'Titular'`. Es el mismo criterio que ya usan `PROC_GRABAR_CAMBIO_TITULARES` (valida que haya un
Titular) y `PROC_CESIONES_DERECHO_SINFAC` (facturación de cesiones: Inserción con carácter Titular).

## What Changes

- **Cedente**: el cliente de la fila Eliminación o Modificación del trámite cuyo carácter es Titular. Esas filas
  guardan el carácter anterior al trámite, así que es quien era titular antes de la cesión.
- **Receptor**: el cliente de la fila Inserción del trámite cuyo carácter es Titular.
- **Receptor por ascenso de cotitular** (decisión del desarrollador, 2026-10-21): si no hay Inserción con carácter
  Titular, el receptor es el cliente modificado en el trámite que figura como Titular en el estado posterior
  (su próxima fila en un trámite posterior del contrato o, si no hay, `CONTRATOS_CLIENTES`). Se marca
  `RECEPTOR_INFERIDO = 1`.
- **Trámites sin cambio de titular** (decisión del desarrollador, 2026-10-21): un trámite con motivo de
  transferencia que no tiene fila de cedente con carácter Titular deja de considerarse cesión y no aparece en
  la grilla. **BREAKING** respecto del comportamiento actual, que lo mostraba con el cedente vacío.
- `ORDEN` deja de intervenir en la identificación de cedente y receptor.
- No cambian: qué trámite es cesión (motivo con `ES_TRANFERENCIA_CONTRATO = 1`), la fecha de cesión, el
  formulario, el JS, el webservice ni la firma o columnas de salida de los SP.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities
- `consultageneralcliente/trazabilidad-cesiones-derechos`: cambia el requirement "Cedente y receptor de cada
  cesión" (carácter Titular en lugar de `ORDEN`, receptor inferido por estado posterior, exclusión de trámites
  sin cedente Titular).

## Impact

- **Código/formulario afectado**: ninguno. `JK3-ADA/Forms/1002011519-consultageneralcliente`
  (`abm/consultageneralcliente`) no cambia: `GRILLA_CESIONES`, `cargarCesionesCliente()` y el webservice
  `PROC_GET_CESIONES_X_CLIENTE` siguen igual.
- **Tools MCP para el cambio estructural**: ninguna.
- **Cambios de BD**: `CREATE OR ALTER` de `PRV_GET_CESIONES_X_CONTRATO` (misma firma y salida, cambia la
  lógica), en `db-scripts/consultageneralcliente/pendientes/prv-get-cesiones-x-contrato-titular.sql`, con
  rollback previo en `db-scripts/consultageneralcliente/rollback/`. Pendiente de confirmación explícita del
  desarrollador antes de ejecutarse. Sin cambios de esquema.
- **Dependencias nuevas a declarar en dependencias.json**: ninguna.
- **Consumidores existentes afectados** (`JKMT_DONDE_SE_USA`):
  - `PRV_GET_CESIONES_X_CONTRATO`: sin consumidores directos en webservices/formularios; solo lo llama
    `PROC_GET_CESIONES_X_CLIENTE`.
  - `PROC_GET_CESIONES_X_CLIENTE` → webservice `PROC_GET_CESIONES_X_CLIENTE` → `abm/consultageneralcliente`
    (`FORM_SCRIPTS`) (riesgo MEDIO): misma firma, cambia qué filas devuelve y quién figura como cedente/receptor.
- **Datos**: DESARROLLO no tiene trámites de cesión; la verificación se hace en la base de testing de Tepic
  ("DESARROLLO URBANO DE TEPIC--TESTING"), donde además hay que replicar el script.
