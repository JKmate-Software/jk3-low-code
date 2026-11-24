# Design

## Context

`PROC_LIST_RECUPERO_IVA` (tepic-prod, panel 914 del exportador) arma el reporte de recupero de IVA en
cinco secciones (`TIPO`): `CREDITOS`, `PUNITORIOS`, `COMPROBANTES CONTADO`, `CTA CTE CONTADO` y
`MANTENIMIENTO`. Solo `CREDITOS` y `PUNITORIOS` cargan `PLAZO_MESES`. Las otras lo dejan en `NULL`.

Hoy las dos secciones toman `CONDICIONES_VENTAS.CANT_PERIODOS_EN_MESES` según
`COMPROBANTES.COD_CONDICION_VENTA` de la factura origen:
- `CREDITOS`: en el `SELECT FIRST 1 ... FROM CREDITOS CR INNER JOIN COMPROBANTES C ...` por `COD_CREDITO`.
- `PUNITORIOS`: en el `SELECT C.TOTAL, CV.CANT_PERIODOS_EN_MESES FROM COMPROBANTES C ...` por factura
  origen. Después hay un segundo `SELECT FIRST 1 ... FROM CREDITOS CR` que carga los datos del contrato.

Datos en tepic-prod (créditos fuera de las condiciones 295-299 y 68): 63.532 con la misma condición en
factura y crédito, 88 con la factura en 1 y el crédito con condición real, 1.581 con ambos en 1, 14 con
el crédito en `NULL`. Ninguno tiene condiciones reales distintas en factura y crédito.

La versión vigente del SP es `aplicados/20261121-02-proc-list-recupero-iva-prorrateo-detalle.sql`, que
coincide con tepic-prod (`CHAR_LENGTH(RDB$PROCEDURE_SOURCE) = 24298`).

## Goals / Non-Goals

**Goals:**
- `PLAZO_MESES` toma el plazo del crédito cuando el crédito tiene una condición real.
- Una consulta de control con la que IT configure los 1.581 créditos que no tienen condición real.

**Non-Goals:**
- Inferir un plazo a partir de las cuotas o los vencimientos: no hay criterio confirmado, y en muchos
  créditos las cuotas son semanales.
- Tocar `CONDICION_VENTA`: sale de los condicionales contables de la factura, y su caso vacío lo cubre
  `apt-tarea-5963-control-condiciones-venta-sin-condicional`.
- Modificar datos de créditos o facturas.

## Decisions

**D1. Prioridad crédito → factura, con 1 tratado como "sin condición".**
`IIF(COALESCE(CR.COD_CONDICION_VENTA, 1) = 1, <plazo factura>, <plazo crédito>)`. La condición del crédito
es la del plan de financiación real. Como no hay casos con condiciones reales distintas, el resultado
solo cambia para los 88 créditos con factura en 1. Alternativa descartada: `COALESCE` de los dos
plazos. Con contado (0) o MIGRACION (0) no distingue "sin dato" de "0 meses", y el 0 de MIGRACION
taparía el plazo real.

**D2. Mismo patrón en las dos secciones, sin consultas nuevas.**
- `CREDITOS`: se agrega `LEFT OUTER JOIN CONDICIONES_VENTAS CVCR ON CVCR.COD_CONDICION_VENTA =
  CR.COD_CONDICION_VENTA` al `SELECT FIRST 1` que ya existe, y el `IIF` reemplaza a
  `CV.CANT_PERIODOS_EN_MESES`.
- `PUNITORIOS`: el `SELECT` por factura sigue cargando `PLAZO_MESES` con el plazo de la factura. El
  `SELECT FIRST 1 ... FROM CREDITOS` que ya existe suma el mismo `LEFT JOIN` y devuelve en `PLAZO_MESES`
  `IIF(COALESCE(CR.COD_CONDICION_VENTA, 1) = 1, :PLAZO_MESES, CVCR.CANT_PERIODOS_EN_MESES)`.
  No se agregan `EXISTS` ni subconsultas por fila. El SP ya tarda más de 2 minutos por mes en tepic-prod.

**D3. Firma intacta.** `CREATE OR ALTER` con los mismos 2 parámetros y 38 salidas. Sin parámetros
`DEFAULT`, sin `WHEN ... DO` (convenciones Firebird). Es un SP de listado sin contrato
`RESULTADO`/`MENSAJE_ERROR`, como hasta ahora.

**D4. La consulta de control va en `docs/auditorias/`, no en `db-scripts/`.**
Es un `SELECT` de solo lectura que corre IT, igual que la consulta de
`apt-tarea-5963-control-condiciones-venta-sin-condicional`. No va a `pendientes/`, porque ese flujo es
para DDL o `INSERT` que aplica el agente. Usa joins y `GROUP BY` (sin `EXISTS` correlacionados) y cuenta
`COUNT(DISTINCT CU.CUOTA)`, porque `CUOTAS` tiene varias filas por cuota (pagos parciales). Se probó en
tepic-prod: 1.581 filas, una por crédito.

## Risks / Trade-offs

- [El reporte cambia `PLAZO_MESES` en filas que contabilidad ya exportó] → Es informativo y no altera
  importes. Se avisa al usuario qué contratos cambian (los 88).
- [IT cambia la condición del crédito y eso afecta otros procesos] → El change no cambia datos. El
  documento de la consulta le pide a IT que confirme con contabilidad antes de cambiar condiciones.
- [El SP de tepic-prod cambió desde el 2026-11-21] → El script exige verificar
  `CHAR_LENGTH(RDB$PROCEDURE_SOURCE) = 24298` antes de aplicarlo, y el rollback se extrae de la base.

## Migration Plan

1. Extraer el rollback de tepic-prod.
2. Aplicar `pendientes/03-...sql` con el ok del desarrollador.
3. Verificar los créditos 142301 y 148007 y los totales por `TIPO` de septiembre de 2026.
Rollback: aplicar `rollback/20261123-tepic-prod-03-...-rollback.sql`. El desarrollador sube el SP al
repositorio de migraciones al cerrar la excepción.
