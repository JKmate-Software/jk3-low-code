# Design

## Context

`PRV_INS_DET_NC_DESC_PRORR` es privado: lo llama solo `PROC_PROCESAR_PAGOS_YF_GENNC`, una vez por factura de
origen, dentro de la misma transacción. La versión vigente (script aplicado
`db-scripts/imputyfacturacion/aplicados/20261112-14-PRV_INS_DET_NC_DESC_PRORR.sql`, igual en tepic-prod) redondea
cada línea por separado y la última absorbe la diferencia (ver proposal.md, "Why").
`DET_COMPROBANTES` tiene PK (`COD_TALONARIO`, `NRO_COMPROBANTE`, `ORDEN`), así que la "última línea" (`MAX(ORDEN)`)
es siempre una sola.

## Goals / Non-Goals

**Goals:**
- Ninguna línea de la NC negativa, con la suma igual a `ROUND(P_DESCUENTO, 2)`.
- Mismo resultado que hoy en los casos sin desvío acumulado (p. ej. el de dos conceptos del spec).

**Non-Goals:**
- Cambiar la firma, agregar `RETURNS` o el contrato `RESULTADO`/`MENSAJE_ERROR`: es un `PRV_` y señaliza errores
  con excepciones (`EX_NC_DESC_SIN_CONCEPTOS`), que se propagan a `PROC_PROCESAR_PAGOS_YF_GENNC`.
- Tocar `PROC_INSERT_DETALLE_COMPROBANTE` ni el cálculo de impuestos por línea.
- Corregir NC ya emitidas.

## Decisions

### Reparto por acumulado ideal redondeado

```
ACUM_IDEAL += P_DESCUENTO * TOTAL_LINEA / BASE_TOTAL        (exacto)
IMPORTE_LINEA = ROUND(ROUND(ACUM_IDEAL, 2) - ACUMULADO, 2)
ACUMULADO = ROUND(ACUM_IDEAL, 2)
última línea: IMPORTE_LINEA = ROUND(ROUND(P_DESCUENTO, 2) - ACUMULADO, 2)
```

`ACUM_IDEAL` solo crece y `ROUND` es monótono, así que cada diferencia es ≥ 0. Antes de la última línea,
`ACUM_IDEAL` es como mucho `P_DESCUENTO`, así que la última tampoco puede ser negativa. El `ROUND` exterior evita
residuos de `DOUBLE PRECISION` (un −0,0000001 cuando dos acumulados redondeados son iguales).

Alternativas descartadas:
- **Mantener el redondeo por línea y solo filtrar `> 0`**: la NC dejaría de sumar el descuento (en el ejemplo,
  0,18 en lugar de 0,17).
- **Diferencia a la línea de mayor importe** en lugar de la última: reduce el caso pero no lo elimina cuando hay
  muchos conceptos, y exige otra pasada o un orden distinto.
- **Mayor resto (Hamilton)**: también cierra sin negativos, pero necesita dos pasadas y una tabla temporal o un
  segundo cursor. El acumulado da el mismo efecto en una sola pasada.

### Filtro `IMPORTE_LINEA > 0`

Reemplaza a `<> 0`. Con el acumulado ya no hay negativos, así que el filtro queda solo como resguardo: si algún
día entrara un negativo, la línea no se inserta en lugar de grabar importe/IVA/neto negativos. Las líneas en 0 se
siguen omitiendo, como hoy.

### Tipos

Se mantiene `DOUBLE PRECISION`, igual que `P_DESCUENTO` y las variables existentes del SP y los parámetros de
`PROC_INSERT_DETALLE_COMPROBANTE`. La convención prefiere `DECIMAL(18,3)` para montos, pero `ACUM_IDEAL` es un
valor intermedio que conviene exacto (sin truncar a 3 decimales), y mezclar tipos solo en este SP no aporta.

## Risks / Trade-offs

- [Un concepto chico puede quedar sin línea en la NC (su parte redondeada da 0)] → La NC suma igual el descuento
  exacto. Pasa también hoy con conceptos cuya parte es menor a 0,005.
- [Cambia el reparto respecto de la versión vigente en algunas NC (el centavo se mueve de línea)] → No afecta el
  total de la NC ni el de la cuota; las NC ya emitidas no se tocan.
- [El SP ya está en tepic-prod con el error] → Subirlo al repositorio central de migraciones al archivar, con
  prioridad.

## Migration Plan

1. Respaldar la versión actual en `db-scripts/imputyfacturacion/rollback/`.
2. Aplicar `db-scripts/imputyfacturacion/pendientes/prorrateo-acumulado-PRV_INS_DET_NC_DESC_PRORR.sql` en
   DESARROLLO (`jkmate-apply`, con confirmación).
3. Probar y, al archivar, subir la migración al repositorio central para tepic-prod y Plenitud.

Rollback: aplicar el script de `rollback/` (misma firma, `CREATE OR ALTER`).
