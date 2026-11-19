**Tarea JKmate:** #6816 -- Agregar columna Observaciones al Excel de Cuentas por Cobrar Plenitud
**Ticket JKmate:** #75098 -- Ajuste en formulario CUENTAS X COBRAR PLENITUD

## Why

Plenitud necesita ver, en el Excel de Cuentas por Cobrar, el texto que describe cada factura (p. ej.
"Fallecida: ..."), como ya lo ve en Facturas Pendientes de Cobro. Hoy el Excel trae la columna
`CONCEPTO`, pero en sus facturas viene vacía: ese texto se carga en `COMPROBANTES.OBSERVACIONES`, que
`PROC_CUENTAS_X_COBRAR_PLENITUD` no devuelve. Verificado en PLENITUD_TEST el 2026-11-16 (ver
`docs/explorations/75098-cuentas-x-cobrar-observaciones-validacion.md`).

## What Changes

- `PROC_CUENTAS_X_COBRAR_PLENITUD` agrega el parámetro de salida `OBSERVACIONES VARCHAR(1000)`, con
  `COMPROBANTES.OBSERVACIONES` (truncado a 1000 caracteres) en las filas de comprobantes y NULL en las
  de movimientos de fondos, que no tienen ese campo.
- El script parte del **fuente vigente en Plenitud** (no del de DESARROLLO, que es una versión anterior
  y distinta). Al aplicarlo en DESARROLLO, el procedure queda alineado con Plenitud: suma la salida
  `COD_CONFIGURACION`, los bloques de saldos a favor y de facturas de cuotas periódicas, y comenta los
  bloques de movimientos sin imputar.
- El formulario no cambia: el botón Exportar ya vuelca al Excel todas las columnas que devuelve el
  procedure.
- No se modifica `CONCEPTO` ni ninguna otra columna existente; no se implementan los tildes
  "Resumido"/"Con edades" ni se corrige el uso de `FECHA_CORTE_1` (fuera de alcance, ver design.md).

## Capabilities

### New Capabilities
- `cuentas_por_cobrar_plenitud/exportacion-cuentas-por-cobrar`: contenido del Excel de Cuentas por
  Cobrar Plenitud, incluida la columna de observaciones de cada comprobante.

### Modified Capabilities
- (ninguna)

## Impact

- **Código / formulario afectado**: ninguno. El formulario `JK3-ADA/Forms/111741623-cuentas_por_cobrar_plenitud/`
  (Cuentas por Cobrar Plenitud, `abm/cuentas_por_cobrar_plenitud`) y su evento `BTNEXPORTAR_CLICK` no
  se tocan; la columna nueva aparece sola porque el evento usa `XLSX.utils.json_to_sheet` sobre el
  resultado completo.
- **Tools MCP para el cambio estructural**: ninguna (no hay cambios de controles ni eventos).
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_CUENTAS_X_COBRAR_PLENITUD` en
  `db-scripts/cuentas_por_cobrar_plenitud/pendientes/proc_cuentas_x_cobrar_plenitud_observaciones.sql`,
  con respaldo del DDL actual de DESARROLLO en `rollback/`. Cambio de firma: dos campos de resultado
  nuevos (`OBSERVACIONES` en ambas bases; `COD_CONFIGURACION` solo es nuevo en DESARROLLO).
- **Consumidores (`JKMT_DONDE_SE_USA`)**:
  - `abm/cuentas_por_cobrar_plenitud` (riesgo BAJO en Plenitud: solo agrega un campo de resultado;
    riesgo MEDIO en DESARROLLO: además cambia la lógica interna al alinearse con Plenitud): usa el
    webservice `PROC_CUENTAS_X_COBRAR_PLENITUD` (111741674) desde `BTNEXPORTAR_CLICK`.
  - Ningún otro procedure, trigger o vista depende del procedure (`RDB$DEPENDENCIES` vacío).
- **Dependencias nuevas a declarar en dependencias.json**: ninguna.
- **Pase a Plenitud**: por la migración que se sube al archivar el change (ClienteFlutterMigraciones),
  no desde `db-scripts/`.
