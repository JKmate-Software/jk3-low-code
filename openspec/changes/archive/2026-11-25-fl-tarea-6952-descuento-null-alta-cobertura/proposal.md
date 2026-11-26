**Tarea JKmate:** #6952 -- Corregir error V_DESCUENTO null en PROC_INS_COB_LLAMADA_COMPL al agregar cobertura

## Why

Al agregar una cobertura de entidad que no tiene artículos cargados en
`COBERTURAS_ARTICULOS_FACTURAR` (o cuyos artículos tienen `DESCUENTO` nulo), el alta falla con
`validation error for variable V_DESCUENTO, value *** null ***`. Así lo reportó la base de un
cliente desde `abm/llamada_cob_paq` (`PROC_INS_COB_LLAMADA_COMPL`, línea 48). El
`SUM(A.DESCUENTO)` devuelve `NULL` sin filas y la variable `V_DESCUENTO` usa el dominio `T_MONEDA`
(`NOT NULL DEFAULT 0`). `PROC_INSERT_COBERTURA_X_CODIGO` (alta de cobertura en servicio de
sepelio) tiene exactamente el mismo patrón y falla igual.

## What Changes

- `PROC_INS_COB_LLAMADA_COMPL`: en la rama de entidad (`COD_ENTIDAD IS NOT NULL`), los subselects
  `SUM(A.MONTO)` y `SUM(A.DESCUENTO)` sobre `COBERTURAS_ARTICULOS_FACTURAR` pasan a
  `COALESCE(SUM(...), 0)`. Una cobertura sin artículos a facturar se inserta en
  `CALL_CENTER_COBERTURAS` con `MONTO_CUBRE = 0` y `DESCUENTO = 0`, sin error.
- `PROC_INSERT_COBERTURA_X_CODIGO`: el mismo cambio en sus subselects `SUM(A.MONTO)` y
  `SUM(A.DESCUENTO)`. La fila de `SERVICIO_SEPELIO_ENTIDADES` queda con `MONTO_CUBRE = 0` y
  `DESCUENTO = 0`.
- Sin cambios de firma (parámetros de entrada ni campos de salida) en ninguno de los dos SPs. El
  resto de la lógica no cambia: pesificación, redondeo por precompilador y rama sin entidad.

## Capabilities

### New Capabilities

_(ninguna)_

### Modified Capabilities

- `llamada_cob_paq/alta-cobertura-descuento-configurado`: se agrega el comportamiento ante una
  cobertura de entidad sin artículos a facturar (alta sin error, monto y descuento en 0).
- `funeraria_cob_paq/alta-cobertura-descuento-configurado`: ídem para el alta de cobertura en
  servicio de sepelio.

## Impact

- **Código/formularios afectados**: ninguno se modifica. Consumen los SPs (según `JKMT_DONDE_SE_USA`):
  - `abm/llamada_cob_paq` (riesgo MEDIO): webservice `PROC_INS_COB_LLAMADA_COMPL` (cód. 112538),
    que llama a `PROC_INS_COB_LLAMADA_COMPL`. Solo cambia la lógica interna, con la misma firma.
  - `abm/funeraria_cob_paq` (riesgo MEDIO): webservice `Insertar_Cob_Sep`, que llama a
    `PROC_INSERT_COBERTURA_X_CODIGO`. Misma firma.
  - `abm/facturacion_serv_sepelio` (riesgo MEDIO): webservice `Insertar_Cob_Sep` (también en
    `FORM_SCRIPTS`). Misma firma.
  - `abm/funeraria_art` (riesgo MEDIO): webservice `Insertar_Cob_Sep`. Misma firma.
- **Tools MCP de estructura**: no aplica (sin controles, columnas ni eventos nuevos).
- **Base de datos**: sin cambios de esquema. Solo `CREATE OR ALTER PROCEDURE` de los dos SPs:
  - `db-scripts/llamada_cob_paq/pendientes/proc-ins-cob-llamada-compl-descuento-null.sql`
  - `db-scripts/funeraria_cob_paq/pendientes/proc-insert-cobertura-x-codigo-descuento-null.sql`
  - Cada uno con su respaldo en `rollback/`.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Bases de cliente**: el error se reportó en un cliente. Los scripts se aplican en DESARROLLO y
  después llegan al cliente por migraciones (fuera de este change).
