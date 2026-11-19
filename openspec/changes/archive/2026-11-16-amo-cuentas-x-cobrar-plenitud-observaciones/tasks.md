## 1. Base de datos (DESARROLLO)

- [x] 1.1 Extraer el DDL actual de `PROC_CUENTAS_X_COBRAR_PLENITUD` en DESARROLLO con `extract_ddl` de `jk3-DESARROLLO`, envuelto en `SET TERM` y como `CREATE OR ALTER`, a `db-scripts/cuentas_por_cobrar_plenitud/rollback/proc_cuentas_x_cobrar_plenitud_observaciones-rollback.sql`. Verificar que `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` siga siendo 4577 y el `HASH` 297155723202140260 (si cambió, revisar antes de seguir).
- [x] 1.2 Revalidar el fuente de Plenitud antes de aplicar: en PLENITUD_TEST, `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` = 9879 y `HASH` = 171472975070649188 para `PROC_CUENTAS_X_COBRAR_PLENITUD` (con `firebird-clientes` o a mano por el desarrollador). Si difieren, rearmar `pendientes/proc_cuentas_x_cobrar_plenitud_observaciones.sql` sobre el fuente nuevo.
- [x] 1.3 Aplicar `db-scripts/cuentas_por_cobrar_plenitud/pendientes/proc_cuentas_x_cobrar_plenitud_observaciones.sql` en DESARROLLO (con la confirmación de `jkmate-apply`) y verificar con `RDB$PROCEDURE_PARAMETERS` que `PROC_CUENTAS_X_COBRAR_PLENITUD` tiene como salidas `COD_CONFIGURACION` y `OBSERVACIONES` (VARCHAR(1000)) al final.

## 2. Verificación funcional

- [x] 2.1 En DESARROLLO, ejecutar `SELECT * FROM PROC_CUENTAS_X_COBRAR_PLENITUD(<fecha de corte>, NULL, 0, 0)` y verificar contra `COMPROBANTES.OBSERVACIONES` (por `COD_TALONARIO` + `NRO_COMPROBANTE`) que: las filas de comprobantes traen su observación, las de movimientos de fondos (`COD_MOVIMIENTO_FONDO` de `MOVIMIENTOS_FONDOS` con saldo a favor) traen NULL y ninguna fila sin observación repite la de la anterior.
- [x] 2.2 Verificar "El resto del Excel no cambia": en DESARROLLO, comparar cantidad de filas y columnas (excepto `OBSERVACIONES`) del procedure contra el mismo `SELECT` corrido sobre la versión de Plenitud en PLENITUD_TEST con iguales parámetros (cliente 5296921, corte 03/10/2026), o en su defecto contra la ejecución en DESARROLLO previa a 1.3 con un cliente con datos.
  - Nota (2026-11-16): sin ejecución previa a 1.3 y sin acceso a PLENITUD_TEST desde el agente, se verificó por diff del script aplicado contra `docs/explorations/75098-PROC_CUENTAS_X_COBRAR_PLENITUD-plenitud.sql`: las únicas diferencias son los agregados de OBSERVACIONES (RETURNS, lookups por PK en el DO, NULL en movimientos, columna en saldo a favor), el encabezado y los terminadores; condiciones, joins, GROUP BY y PLAN idénticos. En DESARROLLO: 264 filas al CURRENT_DATE, 30 con observaciones, 0 diferencias contra `COMPROBANTES.OBSERVACIONES` y 0 arrastres.
- [x] 2.3 Abrir Cuentas por Cobrar Plenitud (111741623) en DESARROLLO, exportar con una fecha de corte con datos y verificar que el Excel `ctas_x_cobrar_plenitud.xlsx` trae la columna `OBSERVACIONES` como última columna. El formulario no se modifica: no hay tools MCP de estructura ni `compilar_y_previsualizar` en este change.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Cuentas por Cobrar Plenitud ya está en `playwright/formularios.json` (`cuentas_por_cobrar_plenitud`): el smoke genérico lo cubre, sin spec nuevo. Correr `npm test -- -g "cuentas_por_cobrar_plenitud"` y verificar que pasa (smoke: el formulario abre y sus controles responden, no valida el contenido del Excel).

## 4. Verificación manual

- [x] 4.1 Contenido del Excel descargado (no automatizable por el smoke): el desarrollador confirma, con captura del Excel de 2.3, que la columna `OBSERVACIONES` muestra el texto esperado en al menos una factura con observaciones cargadas.
