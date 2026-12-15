## Context

Ver proposal.md (Why). El SP actual:

```sql
SELECT FIRST 1 C.CODIGO_VALIDACION, P.NOMBRE || ' ' || P.APELLIDO AS CLIENTE, P.EMAIL
FROM CONFIG_CUOTAS_PERIODICAS C
JOIN CLIENTES CL ON CL.COD_CLIENTE = C.COD_CLIENTE
JOIN PRE_CONFIG_CLIENTE P ON P.COD_CONFIGURACION = C.COD_CONFIGURACION AND P.COD_CLIENTE_EXISTENTE = C.COD_CLIENTE
WHERE C.COD_CONFIGURACION = :COD_CONFIGURACION
AND C.CODIGO_VALIDACION IS NOT NULL
AND CL.EMAIL IS NOT NULL
```

Longitudes: `PRE_CONFIG_CLIENTE.EMAIL` VARCHAR(100), `CLIENTES.EMAIL` VARCHAR(50), salida `EMAIL` VARCHAR(100). El resultado del `COALESCE` entra en la salida sin truncar.

## Goals / Non-Goals

**Goals:**
- Usar el email de la preconfiguración aunque `CLIENTES.EMAIL` sea nulo, con el de `CLIENTES` como respaldo.

**Non-Goals:**
- Validar el formato del email.
- Cambiar la firma, el webservice 111741611 o el contrato de retorno (no se agrega `RESULTADO`/`MENSAJE_ERROR`: lo consume un DATASET_SQL que espera las cuatro columnas actuales).
- Cambiar cómo se arma `CLIENTE` (sigue saliendo de `PRE_CONFIG_CLIENTE`).

## Decisions

- **Email resultante**: `COALESCE(NULLIF(TRIM(P.EMAIL), ''), NULLIF(TRIM(CL.EMAIL), ''))`. El `NULLIF(TRIM(...), '')` hace que un email en blanco en la preconfiguración no bloquee el respaldo del cliente. Si no, un `P.EMAIL = ''` ganaría el `COALESCE` y se devolvería un email vacío. Alternativa descartada: `COALESCE(P.EMAIL, CL.EMAIL)` a secas (no cubre blancos).
- **Filtro**: `AND COALESCE(NULLIF(TRIM(P.EMAIL), ''), NULLIF(TRIM(CL.EMAIL), '')) IS NOT NULL`, en lugar de `CL.EMAIL IS NOT NULL`. Mantiene el comportamiento de "sin email, sin datos".
- **Se mantienen los JOIN internos** a `CLIENTES` y `PRE_CONFIG_CLIENTE`. Sin preconfiguración del cliente sigue sin haber fila, igual que hoy. Pasar `CLIENTES` a `LEFT JOIN` no aporta nada: ahora se lo usa como respaldo.
- **Encabezado de comentario** (`Nombre` / `Descripción` / `Última modificación`), según las convenciones Firebird. El SP actual no lo tiene. Solo caracteres ISO8859_1 (trigger `DDL_AUDITAR_DB`).

## Risks / Trade-offs

- [El consumidor no se pudo identificar: es externo a JK3] → La firma no cambia. El único cambio observable es que ahora llegan filas con email donde antes llegaba todo en `NULL`, y que el email puede ser el de `CLIENTES` cuando la preconfiguración no lo tiene. Antes, ese caso devolvía `P.EMAIL` nulo junto con `CODIGO_VALIDACION`; ahora devuelve el email del cliente.
- [Antes un `P.EMAIL` nulo con `CL.EMAIL` cargado devolvía `CODIGO_VALIDACION` con `EMAIL` nulo; ahora devuelve el email del cliente] → Es el comportamiento pedido. Queda documentado en la spec.
- [En DESARROLLO no hay configuraciones con `CODIGO_VALIDACION`] → La verificación de la task 2 arma el caso con un `EXECUTE BLOCK` en una transacción que no se confirma, o prueba en la base del cliente con su `COD_CONFIGURACION` real (solo lectura).

## Migration Plan

`CREATE OR ALTER` idempotente en DESARROLLO vía `jkmate-apply`. Rollback: `db-scripts/PROC_GET_DATO_EMAIL_VALIDENT/rollback/alter-proc-get-dato-email-valident-rollback.sql` (DDL actual). Al cliente llega por ClienteFlutterMigraciones al archivar.
