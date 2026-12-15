**Tarea JKmate:** #5883 -- [Ticket 71306] Estatus de fallecido al titular

## Why

En "Consulta General de Cliente" (`abm/consultageneralcliente`), la grilla de contratos (`GRILLAHOJA2`) lista, por cada contrato del cliente consultado, una fila por cada persona asociada (columna `CARACTER`, ej. "Titular"). El dato de si esa persona falleció (`CLIENTES.FECHA_FALLECIMIENTO`) ya se carga hoy desde otro flujo (conversión de llamada a servicio de sepelio en `llamada_dat_per`), pero no se muestra en esta grilla — quien atiende no tiene forma de ver, al consultar un contrato, si su titular falleció.

## What Changes

- Se agrega un campo de salida nuevo al procedure `PROC_CONTRATOS_CLIENTES_PAR`, derivado de `CLIENTES.FECHA_FALLECIMIENTO` del cliente de cada fila (ya joineado en la SP como `CLI`).
- Se agrega una columna nueva a la grilla `GRILLAHOJA2` del formulario `consultageneralcliente` que muestra ese dato.
- Se actualiza el evento `cargarContratosClientes()` de `consultageneralcliente` para formatear el campo nuevo antes de llenar la grilla.

## Capabilities

### New Capabilities
- `consultageneralcliente/estado-titular-fallecido`: mostrar en la grilla de contratos del cliente si la persona de cada fila (en particular el titular) falleció.

### Modified Capabilities
(ninguna — no existe spec previo para `consultageneralcliente` en `openspec/specs/`)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/1002011519-consultageneralcliente/eventos/1002011519-FORM_SCRIPTS.js` (función `cargarContratosClientes`, ~línea 632-668): agregar el mapeo/formateo del campo nuevo antes de `FuncionesGrillas.llenarGrilla('GRILLAHOJA2', resultados)`.
  - Grilla `GRILLAHOJA2` del formulario `consultageneralcliente` (codProceso 1002011519): nueva columna.
- **Tools MCP para el cambio estructural**: `agregar_columna_grilla` sobre `GRILLAHOJA2`, luego `compilar_y_previsualizar` + verificación en frío de `form.json`/`form.html`.
- **Cambios de BD**: `ALTER PROCEDURE PROC_CONTRATOS_CLIENTES_PAR` (Firebird) — agrega un campo de salida nuevo derivado de `CLIENTES.FECHA_FALLECIMIENTO`, replicado en los 4 bloques `SELECT ... INTO ...` casi idénticos que tiene la SP (búsqueda por parcela sin fila en `CONTRATOS_PARCELAS`, búsqueda por parcela con fila en `CONTRATOS_PARCELAS`, búsqueda por cliente, búsqueda por propuesta). El script va a `db-scripts/consultageneralcliente/pendientes/` esperando confirmación explícita del desarrollador antes de aplicarse.
- **Dependencias nuevas a declarar en dependencias.json**: ninguna — el webservice `contratosClientesPar` que envuelve a `PROC_CONTRATOS_CLIENTES_PAR` ya está declarado en `dependencias/dependencias.json` de `consultageneralcliente`.
- **Otros consumidores del mismo SP** (verificado con `JKMT_DONDE_SE_USA('PROC_CONTRATOS_CLIENTES_PAR', NULL, NULL, NULL)`, riesgo BAJO — agregar campo de resultado es aditivo):
  - `abm/consultageneralxcliente` (formulario homónimo confirmado en desuso por el desarrollador — no requiere ningún cambio).
  - `abm/infoparcelas` (consumidor real vía el mismo webservice `contratosClientesPar`; no se le agrega la columna a su UI en este change, pero al ser un campo de resultado nuevo sobre una SP que ya se consume con `SELECT *`, no debería alterar su comportamiento actual).
