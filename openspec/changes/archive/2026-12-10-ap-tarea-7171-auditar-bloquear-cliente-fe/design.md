# Design

## Context

Ver proposal.md (Why). Estado actual relevante, verificado en DESARROLLO (Firebird 3.0.11):

- **Triggers de `COMPROBANTES`:**
  - `TR_COMPROBANTES_INS` (BEFORE INSERT).
  - `TR_COMPROBANTES_INS1` (AFTER INSERT): inserta una fila en `COMPROBANTES_FE_GEN_COL` con `XML_GENERADO = 0` para todo comprobante de talonario con `FACTURA_ELECTRONICA = 1`.
  - `TR_COMPROBANTES_INS2` (inactivo).
  - `TR_COMPROBANTES_UPD` (BEFORE UPDATE): solo completa `FECHA_HORA_CARGA`.
  - `CREDITOS` y `MEDIOS_COBROS` solo tienen el trigger de su generador.
- **Marcas de FE de Colombia:**
  - `PROC_GET_COMPROBAN_PEND_FE_COL` lista los comprobantes con `XML_GENERADO` 0 o nulo, y `PROC_SET_XML_GENERADO_COL` lo pasa a 1 cuando la FE se envía.
  - El change 74936 (`PRV_GET_CLIENTE_TIENE_FE`) usa solo la existencia de la fila, porque le alcanza con "tiene alguna FE".
  - Acá hace falta distinguir enviada de pendiente: el desarrollador confirmó `XML_GENERADO = 1`.
  - `COMPROBANTES_FE_ACEPTADOS` y `NRO_CAE` están vacíos en Plenitud (relevado en el change 74936).
  - No se pudo cruzar contra la factura M-0014-00006586 en Plenitud prod: el acceso fue denegado en esta sesión.
- **NIT del adquirente:** `PROC_GET_ADQ_FE_COLOMBIA` toma `COALESCE(CL.NRO_DOCUMENTO, CL.CUIT, '')` de `CLIENTES`, unido por `COMPROBANTES.COD_CLIENTE`. Por eso el cambio de `COD_CLIENTE` altera lo que se informa, y los datos copiados en el comprobante no.
- **Contexto de sesión:** ningún SP ni trigger de negocio publica hoy el usuario del sistema en `USER_SESSION`. JK3 y Delphi conectan con un usuario de base genérico. El único antecedente de captura de contexto es `DDL_AUDITAR_DB` (`CURRENT_USER`, `CLIENT_ADDRESS`, `CLIENT_HOST`, `CLIENT_PROCESS`).
- **Procesos que hoy cambian el cliente de un comprobante, crédito o medio de cobro** (solo se audita `COMPROBANTES`; relevados en la base; objetivo 3 de la tarea):

| Proceso | Qué toca | Con este change |
|---|---|---|
| `UNIR_CLIENTE_REPETIDO` | `COD_CLIENTE` de comprobantes, créditos, medios de cobro y más | Auditado solo en comprobantes. Con FE presentada pasa solo si el NIT coincide (D5). |
| `JKMT_CAMBIO_CLIENTES_PAGO` | `COD_CLIENTE` del recibo de un movimiento de fondos | Auditado. Los recibos no son FE: no se bloquea. |
| `PROC_UPD_DTS_CLIENTE_COMPRO` (`abm/imputyfacturacion`) | Datos copiados (`CLIENTE`, `NRO_DOCUMENTO`, `CUIT`, `DIRECCION`, ...), no `COD_CLIENTE` | Auditado. Con FE presentada falla si cambia el documento (D4). |
| `PROC_UPDATE_CLIENTE_CREDITOS` | `CREDITOS.COD_CLIENTE` | Sin cambios: créditos no se auditan. |
| Delphi / SQL manual | Sin `UPDATE` directo identificado | Cubierto por los triggers de `COMPROBANTES`. Sin precompilador, solo auditado. |

## Goals / Non-Goals

**Goals:**
- Que ningún camino de escritura pueda cambiar el cliente de un comprobante sin dejar rastro.
- Un solo criterio de "FE presentada" y un solo lugar donde se arma la fila de auditoría.
- Costo despreciable en las actualizaciones que no tocan datos del cliente, que son la gran mayoría en `COMPROBANTES`.

**Non-Goals:**
- Publicar el usuario del sistema desde JK3 o Delphi (`RDB$SET_CONTEXT`): la columna queda lista para cuando se haga.
- Auditar o bloquear cambios de cliente en `CREDITOS` o `MEDIOS_COBROS` (decisión del desarrollador, 2026-12-10).
- Una pantalla o un SP público de consulta del historial.

## Decisions

**D1. Tabla genérica por campo (`HIST_CAMBIOS_CLI_REGISTROS`) en lugar de extender las `HIST_*` existentes.**
- `HIST_CAMBIOS_COMPROBANTES` modela cambios de estado, con `ESTADO`/`MOTIVO_CAMBIO` obligatorios y `COD_USUARIO` NOT NULL que el trigger no conoce.
- `HIST_CAMBIOS_MEDIOS_COBROS` modela cambios de zona y de medio.
- Una fila por campo (`CAMPO`, `VALOR_ANTERIOR`, `VALOR_NUEVO` como `VARCHAR(100)`) cubre los 11 campos de `COMPROBANTES` sin columnas espejo.
- La clave va en columnas tipadas (`COD_TALONARIO` + `NRO_COMPROBANTE`), indexadas para consultar por comprobante.
- `NOMBRE_TABLA` se conserva aunque hoy solo se audite `COMPROBANTES`, para poder extender el historial a otras tablas sin cambiar su estructura.
- PK `COD_HIST_CAMBIOS_CLI_REGISTROS` (BIGINT) con `GEN_HIST_CAMBIOS_CLI_REGISTROS`.
- Alternativa descartada: una fila por actualización con columnas viejo/nuevo por campo. Duplica 22 columnas.

**D2. Inserción centralizada en `PRV_INS_HIST_CAMBIO_CLI_REG`.**
- El trigger compara en memoria (`OLD.x IS DISTINCT FROM NEW.x`) y solo llaman al privado cuando cambió algo.
- El privado captura el contexto con `CURRENT_USER`, `RDB$GET_CONTEXT('SYSTEM', ...)`, `RDB$GET_CONTEXT('USER_SESSION', 'COD_USUARIO')`, `CURRENT_TRANSACTION` y `CURRENT_CONNECTION`, y hace el `INSERT`.
- Las columnas de contexto son `VARCHAR(255)` y se truncan con `SUBSTRING`. `USUARIO_SISTEMA` es `VARCHAR(30)` y no se castea a entero, para que un valor no numérico no haga fallar el `UPDATE` auditado. Así no hace falta `WHEN ... DO` (prohibido por convención).
- Los valores numéricos se convierten con `CAST(... AS VARCHAR(100))`.
- Alternativa descartada: repetir el `INSERT` en los 11 `IF` del trigger, porque las copias del contexto terminarían divergiendo.

**D3. Trigger AFTER UPDATE para auditar (`TR_COMPROBANTES_AU_HIST_CLI`, POSITION 10).**
- AFTER garantiza que se registra lo que efectivamente quedó, después de todos los BEFORE (incluido el bloqueo).
- Comparten la transacción del cambio: si se revierte, la auditoría también.
- Se instala sin precompilador: auditar no cambia comportamiento.

**D4. Bloqueo en un trigger BEFORE UPDATE (`TR_COMPROBANTES_BU_CLI_FE`, POSITION 10), en este orden de costo:**
1. En memoria: `cambio_cliente = OLD.COD_CLIENTE IS DISTINCT FROM NEW.COD_CLIENTE`. Para el documento, la comparación normalizada `NULLIF(TRIM(x), '') IS DISTINCT FROM NULLIF(TRIM(y), '')` sobre `NRO_DOCUMENTO` y `CUIT`, igual que D4 del change 74936. Si no cambió nada, `EXIT`.
2. `SELECT EXISTE FROM PROC_EXISTE_PRECOMPILADOR('PRJ_PLENITUD')`. Si es 0, `EXIT`.
3. `EXECUTE PROCEDURE PRV_GET_COMP_FE_PRESENTADA (OLD.COD_TALONARIO, OLD.NRO_COMPROBANTE)`. Si no está presentada, `EXIT`. El `EXISTS` usa el índice por `COD_TALONARIO` + `NRO_COMPROBANTE` de `COMPROBANTES_FE_GEN_COL`.
4. Si cambió el documento, `EXCEPTION`.
5. Si cambió `COD_CLIENTE`, comparar el NIT normalizado de los dos clientes (D5). Si difiere, `EXCEPTION`.

- BEFORE corta antes de escribir, y Firebird deshace todo lo que hizo la sentencia, o el SP que la llamó si no captura la excepción (`UNIR_CLIENTE_REPETIDO` no la captura).
- Alternativa descartada: validar en los formularios. No cubre Delphi ni SQL manual, que es justamente el caso origen.

**D5. Con `COD_CLIENTE` cambiado, el criterio es el NIT y no el código.**
- Lo que la DIAN recibió es el NIT del cliente (D-Contexto). Reasignar a otro `COD_CLIENTE` con el mismo NIT no altera lo informado, y es lo que hace `UNIR_CLIENTE_REPETIDO` con duplicados.
- NIT = `NULLIF(TRIM(COALESCE(NRO_DOCUMENTO, CUIT)), '')` de `CLIENTES`, la misma expresión que `PROC_GET_ADQ_FE_COLOMBIA`. Se lee con un `SELECT` por cada cliente, dentro del trigger.
- Si alguno de los dos NIT es nulo, se considera distinto y se bloquea: no se puede asegurar que coincidan.
- Alternativas descartadas: bloquear siempre, porque rompe la unión de duplicados legítima; y un bypass por variable de sesión desde `UNIR_CLIENTE_REPETIDO`, porque obliga a modificar un SP largo y de riesgo alto.

**D6. Excepción `EX_COMP_CLIENTE_FE_PRESENTADA` con mensaje dinámico.**
- Se crea con `CREATE OR ALTER EXCEPTION` y un texto base.
- El trigger la lanza con `EXCEPTION EX_COMP_CLIENTE_FE_PRESENTADA '<texto con NRO_COMPROBANTE>'` (Firebird 3), para que el usuario vea qué comprobante.
- Texto sin caracteres por encima de U+00FF (restricción de `DDL_AUDITAR_DB`).

**D7. Solo con `PRJ_PLENITUD`, igual que `TR_CLIENTES_BU_NIT_FE`.**
- El mismo script sirve para todas las bases. El privado `PRV_GET_COMP_FE_PRESENTADA` queda sin condición, para reutilizarlo.
- DESARROLLO tiene `PRJ_PLENITUD` activo, así que el bloqueo se puede probar ahí.

**D8. Carpeta `db-scripts/comprobantes/`.**
- No hay formulario: los objetos son de la tabla `COMPROBANTES` y coinciden con el primer tramo de los capability-path (`comprobantes/...`).
- Orden de aplicación: 01 (tabla y privado), 02 (trigger de auditoría), 03 (bloqueo).
- Todo es `CREATE` nuevo, así que no hay respaldo en `rollback/`: el `DROP` inverso va en el encabezado de cada script.

## Risks / Trade-offs

- [Volumen del historial con `UNIR_CLIENTE_REPETIDO` o procesos masivos] → Una fila por campo cambiado, solo cuando cambia. Una unión de duplicados con cientos de comprobantes genera cientos de filas. Es aceptable y es justamente el rastro buscado. Sin depuración automática por ahora.
- [Costo en cada `UPDATE` de `COMPROBANTES`] → Comparaciones en memoria. El precompilador y el `EXISTS` corren solo si cambió el cliente o el documento.
- [`XML_GENERADO = 1` puede significar "enviado" y no "aprobado"] → Para el bloqueo es más seguro: una FE enviada y después rechazada también queda bloqueada, y se corrige con nota crédito. Confirmado por el desarrollador sin verificar contra Plenitud prod; conviene revisar la factura del caso cuando haya acceso.
- [Falla de `UNIR_CLIENTE_REPETIDO` entre clientes con distinto NIT y FE presentada] → Es el comportamiento buscado: esa unión cambiaría el adquirente informado. El mensaje lo explica.
- [`USUARIO_SISTEMA` va a quedar nulo hasta que JK3 o Delphi publiquen el usuario] → El resto del contexto (IP, máquina, proceso) permite acotar el origen. Publicarlo es otro change.
- [Bases con un trigger propio de cliente en `COMPROBANTES`] → Los nombres nuevos no chocan con los existentes. Se instalan con POSITION 10 para no alterar el orden de los actuales (POSITION 0).

## Migration Plan

1. Aplicar en DESARROLLO, con confirmación (flujo de `jkmate-apply`): `01-hist-cambios-cli-registros.sql`, `02-triggers-auditoria-cliente.sql`, `03-bloqueo-cliente-fe-presentada.sql`.
2. Verificar con `datos-prueba/fe-presentada-prueba.sql`, que marca la única fila de `COMPROBANTES_FE_GEN_COL` de DESARROLLO como presentada, y los `UPDATE` de prueba de tasks.md.
3. Llevarlo a Plenitud con la migración al repositorio central (`jkmate-archive`). En el resto de las bases solo audita.
4. Rollback, en orden inverso:
   - `DROP TRIGGER TR_COMPROBANTES_BU_CLI_FE; DROP PROCEDURE PRV_GET_COMP_FE_PRESENTADA; DROP EXCEPTION EX_COMP_CLIENTE_FE_PRESENTADA;`
   - `DROP TRIGGER TR_COMPROBANTES_AU_HIST_CLI;`
   - `DROP PROCEDURE PRV_INS_HIST_CAMBIO_CLI_REG; DROP TABLE HIST_CAMBIOS_CLI_REGISTROS; DROP SEQUENCE GEN_HIST_CAMBIOS_CLI_REGISTROS;`
   - Para quitar solo el bloqueo alcanza con el primer paso.
