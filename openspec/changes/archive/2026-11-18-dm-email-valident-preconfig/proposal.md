## Why

`PROC_GET_DATO_EMAIL_VALIDENT` devuelve el email de `PRE_CONFIG_CLIENTE` (`P.EMAIL`), pero filtra con `CLIENTES.EMAIL IS NOT NULL`. Cuando el cliente no tiene email cargado en `CLIENTES`, el SP no encuentra fila y devuelve `CODIGO_VALIDACION`, `CLIENTE` y `EMAIL` en `NULL`, aunque la preconfiguración sí tenga un email. Eso impide enviar el código de validación de identidad.

## What Changes

- `PROC_GET_DATO_EMAIL_VALIDENT` pasa a devolver como `EMAIL` el de `PRE_CONFIG_CLIENTE` y, si ese está vacío (nulo o en blanco), el de `CLIENTES`.
- El filtro `CL.EMAIL IS NOT NULL` se reemplaza por "existe un email resultante no vacío".
- Misma firma: entrada `COD_CONFIGURACION`; salidas `CODIGO_VALIDACION`, `CLIENTE`, `EMAIL`, `COD_CONFIG`. No es un cambio incompatible.

## Capabilities

### New Capabilities
- `proc_get_dato_email_valident/email-validacion-identidad`: qué email y qué datos devuelve `PROC_GET_DATO_EMAIL_VALIDENT` para enviar el código de validación de identidad de una configuración de cuotas periódicas.

### Modified Capabilities
_(ninguna)_

## Impact

- **Código/formulario afectado**: ningún formulario JK3. Solo el SP `PROC_GET_DATO_EMAIL_VALIDENT` y, por arrastre, el webservice `PROC_GET_DATO_EMAIL_VALIDENT` (`COD_METODO_WEBSERVICE` 111741611, DATASET_SQL, categoría JKMTWEB3, `SELECT * FROM PROC_GET_DATO_EMAIL_VALIDENT(@COD_CONFIGURACION)`), que no cambia.
- **Consumidores** (`JKMT_DONDE_SE_USA`, por SP y por webservice): ninguno en formularios, browsers ni reportes JK3. `RDB$DEPENDENCIES` tampoco muestra SPs, triggers ni vistas dependientes. Se presume un consumidor externo a JK3 (app/web de validación de identidad), que no se puede verificar desde la base. Riesgo **MEDIO** (solo cambia la lógica interna; la firma es la misma).
- **Tools MCP**: ninguna (no hay cambio estructural de formulario ni de webservice).
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_GET_DATO_EMAIL_VALIDENT` (sin cambios de esquema). Script en `db-scripts/PROC_GET_DATO_EMAIL_VALIDENT/pendientes/alter-proc-get-dato-email-valident.sql`, con respaldo en `rollback/`.
- **Dependencias nuevas**: ninguna.
