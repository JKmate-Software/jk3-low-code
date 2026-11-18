# Design

## Context

Ver proposal.md (Why). Estado relevado en tepic-prod el 2026-11-18:

- `PROC_EXPORTAR_DIOT` vigente (7445 caracteres de `RDB$PROCEDURE_SOURCE`, encabezado "2026-11-17 -
  apt-tarea-6831-diot-comprobante-construccion (columnas 16 y 38)") es igual al cuerpo de
  `db-scripts/exportar_diot/aplicados/20261118-04-proc_exportar_diot_no_computable.sql`. El script de este
  change parte de ese archivo.
- Hoy el `SELECT ... GROUP BY` arma `V_VALOR_ACTOS` con `IMPORTE_IVA <> 0 AND ES_CONSTRUCCION_DIOT = 0` y
  aparte `V_BASE_CONSTRUCCION` (`ES_CONSTRUCCION_DIOT = 1`), que pisa `P_COL_16` después de
  `PRV_FORMATEAR_RENGLON_DIOT`.
- `PRV_FORMATEAR_RENGLON_DIOT` devuelve `P_COL_12 = TRUNC(P_VALOR_ACTOS)` y `P_COL_16` = 0.
- Las columnas 22/23/36 se calculan solo si `VALOR_TOTAL_ACTOS_16` > 0, y usan las sumas de IVA que ya
  excluyen construcción.
- DIOT de octubre de 2026 antes del change: 10352 con 12 = 377131 (377131.73), 16 = 1551132 (1551132.78),
  38 = 248181.26; 10436 con 12 = 0, 16 = 3644 (3644.30), 38 = 583.09. Son los únicos con construcción.

## Goals / Non-Goals

**Goals:**
- El neto con IVA de construcción suma en la columna 12, sin cambiar la firma del SP.

**Non-Goals:**
- Cambiar el destino del IVA de construcción (sigue en la 38) ni de los renglones sin IVA.
- Tocar `PRV_FORMATEAR_RENGLON_DIOT` o `PROC_EXPORTAR_DIOT_BORRADOR`.

## Decisions

### D1. Una sola suma de base con IVA
`V_VALOR_ACTOS` pasa a `SUM(IIF(B.IMPORTE_IVA <> 0, B.IMPORTE_BASE, 0))`, sin filtrar por
`ES_CONSTRUCCION_DIOT`. Se elimina `V_BASE_CONSTRUCCION` y la asignación a `P_COL_16`, que queda con el 0
de `PRV_FORMATEAR_RENGLON_DIOT`. Las sumas de IVA (identificado, no identificado y `V_IVA_CONSTRUCCION`)
no cambian.

Alternativa descartada: mantener las dos sumas y hacer `VALOR_TOTAL_ACTOS_16 = TRUNC(normal) +
TRUNC(construcción)`. Truncar por separado pierde hasta 1 peso (10352: 1928263 contra 1928264) y la
columna 12 es una sola base para el SAT.

### D2. Gate de 22/23/36 sin cambios
Con la construcción en la 12, un proveedor solo de construcción (10436) pasa el `IF (VALOR_TOTAL_ACTOS_16
> 0)`, pero sus sumas de IVA fuera de construcción son 0, así que 22/23/36 siguen en 0. No hace falta
cambiar la condición.

### D3. Base destino: tepic-prod
Igual que los changes anteriores de DIOT (excepción acordada hasta ~2026-12-01): el script va a
`db-scripts/exportar_diot/pendientes/` con "Base destino: tepic-prod", y lo aplica el agente por
`firebird-clientes` (base `tepic-prod`) con el ok puntual del desarrollador.

## Risks / Trade-offs

- **[Lectura de la columna 12]** El SAT puede esperar construcción en la 16 (actos de servicios de
  construcción). → Es pedido explícito del cliente; si lo revierten, alcanza con el rollback.
- **[Versión vigente distinta]** Si el SP cambió entre el relevamiento y la aplicación, el script pisaría
  ese cambio. → Task 1.1 compara el largo y el encabezado antes de aplicar.

## Migration Plan

1. Rollback del SP vigente (task 1.1).
2. Aplicar `pendientes/01-proc_exportar_diot_construccion_col12.sql` en tepic-prod (con ok).
3. Verificar con la DIOT de octubre de 2026.

Reversión: `rollback/tepic-prod-01-proc_exportar_diot_construccion_col12-rollback.sql`.
