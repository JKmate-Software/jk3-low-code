## 1. Base de datos

- [x] 1.1 Extraer el DDL vigente de `PROC_GET_DATO_EMAIL_VALIDENT` con `extract_ddl` de `jk3-DESARROLLO` (envuelto en `SET TERM`) a `db-scripts/PROC_GET_DATO_EMAIL_VALIDENT/rollback/alter-proc-get-dato-email-valident-rollback.sql`. Verificar que el cuerpo filtra por `CL.EMAIL IS NOT NULL` y que la firma es `COD_CONFIGURACION` → `CODIGO_VALIDACION`, `CLIENTE`, `EMAIL`, `COD_CONFIG`.
- [x] 1.2 Aplicar `db-scripts/PROC_GET_DATO_EMAIL_VALIDENT/pendientes/alter-proc-get-dato-email-valident.sql` (`CREATE OR ALTER PROCEDURE PROC_GET_DATO_EMAIL_VALIDENT`, misma firma, email `COALESCE(NULLIF(TRIM(P.EMAIL), ''), NULLIF(TRIM(CL.EMAIL), ''))`). Verificar con `describe-procedure` que el fuente vigente contiene ese `COALESCE` y ya no `CL.EMAIL IS NOT NULL`.

## 2. Verificación

- [x] 2.1 En DESARROLLO, `SELECT * FROM PROC_GET_DATO_EMAIL_VALIDENT(-1)` devuelve una fila con `CODIGO_VALIDACION`, `CLIENTE` y `EMAIL` en `NULL` y `COD_CONFIG` = -1 (escenario "Configuración sin código de validación").
- [x] 2.2 Escenarios con email (spec `email-validacion-identidad`). En DESARROLLO no hay configuraciones con `CODIGO_VALIDACION`. Verificar en la base del cliente (`firebird-clientes`, solo `SELECT`, alias a confirmar con el desarrollador) corriendo el `SELECT` del cuerpo nuevo contra configuraciones reales con `CODIGO_VALIDACION`. Confirmar que una con `CLIENTES.EMAIL` nulo y `PRE_CONFIG_CLIENTE.EMAIL` cargado devuelve el email de la preconfiguración, y que una con preconfiguración sin email y cliente con email devuelve el del cliente. Reportar los `COD_CONFIGURACION` usados.

## 3. Testing

- **Testing automatizado (Playwright)**: no aplica. El change no toca ningún formulario JK3, y el consumidor del webservice `PROC_GET_DATO_EMAIL_VALIDENT` (111741611) es externo a JK3.
- **Verificación manual**: si el desarrollador identifica la app consumidora, confirmar en ella el envío del código de validación a un cliente sin email en `CLIENTES` (captura o descripción de lo visto).
