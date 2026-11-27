# Design

## Context

Ver proposal.md (Why) y `docs/explorations/tarea-6958-diferencias-cruce-recupero-iva.md` (causas A y B).

- `PROC_LIST_RECUPERO_IVA` agrupa las cuotas cobradas por crédito, factura hija, movimiento y traslado. Con
  traslado, lee `MOVIMIENTOS_FONDOS.TOTAL` del traslado (menos el punitorio en CREDITOS) en
  `IMPORTE_TRASLADO` y lo usa como `IMPORTE_PRORRATEAR` de cada grupo.
- `PROC_LIST_CRUCE_RECUPERO_IVA` materializa reporte y mayor en `TMP_CRUCES_RECUPERO_IVA` (GTT, `CUENTA` `C`
  o `I`) y agrupa por clave. Las NC N-0001 de contado no tienen comprobante asociado
  (`COD_TALONARIO_ASOCIADO_1`, `_REFERENCIA` nulos), pero sí el mismo `COD_CLIENTE` que la factura S que
  compensan. El reporte trae la factura S por lo cobrado (la NC redujo la deuda de la cuenta corriente).
- Ambos SPs viven solo en tepic-prod (excepción hasta ~2026-12-01). Versiones vigentes:
  `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` 24.559 y 9.348.

## Goals / Non-Goals

**Goals:**
- Que la suma de las filas de un traslado sea el total del traslado, aunque salde varios grupos.
- Que la contadora pueda separar en el listado las NC que se anulan con su factura.

**Non-Goals:**
- Cambiar la firma de los SPs, la GTT o los paneles.
- Emparejar NC con facturas de otro cliente, o NC que compensan varias facturas (no hay casos).

## Decisions

### D1. Parte del traslado = total del traslado x imputado al grupo / imputado al traslado
`IMPUTADO_TRASLADO` es la suma de `MONTO - DESCUENTO` de las cuotas no anuladas del traslado (índice
`FK_CUOTAS4TRAS`), sin filtrar por fecha ni sección: el traslado se reparte entre todas las cuotas que
salda. Se conserva el total del traslado como escala (en lugar de usar directamente lo imputado al grupo)
para que con un solo grupo el resultado sea idéntico al actual, incluido el descuento del punitorio en
CREDITOS. Si la suma es cero o nula, se usa el total (comportamiento actual).
Alternativa descartada: prorratear siempre `TOTAL_IMPUTADO`. Cambia las filas de un solo grupo cuando lo
imputado difiere del total del traslado, y eso no está pedido.

### D2. `NC_COMPENSADA` como clasificación, no como fusión de filas
Las dos filas se siguen listando con su diferencia (el listado sigue conciliando con los totales del mes) y
cambia solo `CLASIFICACION`. Alternativa descartada: fusionar NC y factura en una fila de diferencia cero.
Rompe la clave por comprobante y la contadora pierde el rastro de la NC.

### D3. Emparejamiento por cliente e importe, marcado con `CUENTA = 'P'` en la GTT
Antes de listar, por cada NC solo en el mayor con diferencia positiva (`TIPOS_COMPROBANTES.TIPO_COMPROBANTE
STARTING WITH 'Nota de cr'`), se busca la primera factura del mismo `COD_CLIENTE`, presente en ambos lados,
con `ABS(dif_factura + dif_nc) <= 0,05` y todavía sin par. El par se guarda como dos filas `CUENTA = 'P'`
en `TMP_CRUCES_RECUPERO_IVA` (`CHAR(1)` admite el valor; no hay DDL). La agrupación final filtra
`CUENTA IN ('C', 'I')`. La tolerancia de 0,05 es la misma de `REDONDEO`.

## Risks / Trade-offs

- [Un cliente con dos facturas que podrían compensar la misma NC] -> Se toma la primera; las dos filas
  siguen visibles y la suma del mes no cambia.
- [El total del traslado difiere de lo imputado (p. ej., anticipo con saldo)] -> Con varios grupos, cada uno
  toma su proporción del total del traslado; con uno solo, nada cambia (D1).
- [Rendimiento] -> Una consulta indexada por traslado en cada fila con traslado (unas 350 por mes). El
  emparejamiento recorre la GTT una vez por NC solo en el mayor (8 en septiembre). Se mide en la verificación.

## Migration Plan

Aplicar los dos scripts en tepic-prod con ok puntual (rollback extraído antes). Al cerrar la excepción, el
desarrollador los sube al repositorio de migraciones junto con los del #5963. Rollback: volver a aplicar
el respaldo de `rollback/`.
