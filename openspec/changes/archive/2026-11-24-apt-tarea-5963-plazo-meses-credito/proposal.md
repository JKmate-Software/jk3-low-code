**Tarea JKmate:** #5963 -- Ajustar reporte de recupero de IVA - corregir cálculo de montos

# Proposal

## Why

En el reporte de recupero de IVA (`PROC_LIST_RECUPERO_IVA`, panel 914 del exportador), que contabilidad
usa para la consulta de ISR, la columna `PLAZO_MESES` sale en 0 en muchas filas. El usuario lo reportó
con una captura (`workspace/ISR/imagen (11).png`). El SP toma `PLAZO_MESES` de
`CONDICIONES_VENTAS.CANT_PERIODOS_EN_MESES` según la condición de venta de la **factura origen**
(`COMPROBANTES.COD_CONDICION_VENTA`). En tepic-prod hay tres casos:

| Caso | Créditos (excluidas las condiciones 295-299 y 68) | Qué pasa con `PLAZO_MESES` |
|---|---|---|
| Factura y crédito con la misma condición | 63.532 | Correcto. Contado (77) da 0, y eso está bien. |
| Factura con 1 "MIGRACION" y crédito con una condición real | 88 | Sale 0, pero el plazo está en el crédito (ej. contratos 124848 y 129132: 69 "12 Meses"). |
| Factura y crédito con 1 "MIGRACION" | 1.581 | Sale 0: el plazo no está guardado en ningún lado (ej. 124983, 124686, 129140, 129314, 124227). |

No hay créditos cuya condición real difiera de la de su factura, y 14 créditos tienen la condición en `NULL`.

## What Changes

- `PROC_LIST_RECUPERO_IVA`, sección `CREDITOS`: `PLAZO_MESES` se toma de la condición de venta del
  crédito (`CREDITOS.COD_CONDICION_VENTA`). Se usa la de la factura origen solo si el crédito no tiene
  condición o tiene 1 "MIGRACION".
- `PROC_LIST_RECUPERO_IVA`, sección `PUNITORIOS`: `PLAZO_MESES = 0` fijo. Hoy sale vacío porque toma
  la nota de débito de punitorios, que no tiene condición. Contabilidad definió el 0 el 2026-11-23,
  porque el punitorio no tiene plazo propio.
- Mismos parámetros y mismas columnas de salida. No cambia ningún importe ni ninguna otra columna. Las demás secciones (`COMPROBANTES CONTADO`,
  `CTA CTE CONTADO`, `MANTENIMIENTO`) no cargan `PLAZO_MESES` y quedan igual.
- Nueva consulta de control (un único `SELECT`, de solo lectura) que lista los créditos cuya factura y
  cuyo crédito tienen la condición 1 "MIGRACION". Con ella el personal de IT del cliente puede
  configurarles la condición de venta real. Se documenta en
  `docs/auditorias/creditos-migrados-sin-condicion-venta.md`. No se infiere ningún plazo: la consulta
  solo muestra datos de referencia (cuotas y vencimientos).
- Contado: no se toca. Que `PLAZO_MESES` sea 0 es lo correcto, y se le explica al usuario.
- Corrección de datos en tepic-prod (agregada el 2026-11-24): de los 1.581 créditos con condición 1 en
  crédito y factura, 427 están en la tabla de migración de Intelisis `MIG_VICSFCONTRATOD` (dato indicado
  por IT). A esos créditos se les asigna en `CREDITOS.COD_CONDICION_VENTA` la condición de Intelisis
  (`VICSFCONDICIONSALDO`), buscada por descripción en `CONDICIONES_VENTAS`. Decisiones del desarrollador:
  "Contado" va a 68 "CONTADO CTTO" (349 créditos), "1 Mes" a 166 (hay dos condiciones con ese nombre: 166
  y 170), y la 293 se usa aunque esté deshabilitada. El resto: 24 a 189, 5 a 294, 2 a 293, 1 a 292. Los
  349 créditos en 68 pasan de las secciones `CREDITOS`/`PUNITORIOS` a `CTA CTE CONTADO` del reporte,
  porque el SP ya trata así a la condición 68 (confirmado por el desarrollador).

Fuera de alcance:
- `CONDICION_VENTA` vacía (contrato 134064): la trata `apt-tarea-5963-control-condiciones-venta-sin-condicional`.
- Filas de crédito con "COND VTA CORTO PLAZO" y vencimientos a 4 años: `CONDICION_VENTA` sale de los
  condicionales contables de la factura, no del plazo.
- Modificar facturas: la condición de `COMPROBANTES` no se toca (define los condicionales contables).
- Los 1.154 créditos que no están en la migración (`COD_CREDITO` 143578 a 144783, casi todos del
  talonario 10406; 884 con una sola cuota): los configura IT con la consulta de control.

## Capabilities

### New Capabilities

- `proc_list_recupero_iva/plazo-meses-recupero-iva`: de dónde sale la columna `PLAZO_MESES` del reporte
  de recupero de IVA en las secciones de créditos y punitorios.
- `proc_list_recupero_iva/control-creditos-migrados-sin-condicion`: consulta de control que lista los
  créditos migrados sin condición de venta real, para que IT los configure.

### Modified Capabilities

(ninguna)

## Impact

- **Formulario / reporte**: ninguno en JK3-ADA. El reporte se consume desde el panel 914 del
  exportador (`PROC_LIST_RECUPERO_IVA`).
- **Tools MCP**: ninguna (sin cambios de estructura de formularios).
- **BD**: sin cambios de esquema. `CREATE OR ALTER` de `PROC_LIST_RECUPERO_IVA` en tepic-prod, con la
  misma firma (2 entradas, 38 salidas). El script queda en
  `db-scripts/PROC_LIST_RECUPERO_IVA/pendientes/03-proc-list-recupero-iva-plazo-meses-credito.sql`, con
  su rollback. La excepción acordada hasta ~2026-12-01 permite trabajar este SP directo en tepic-prod,
  con ok puntual del desarrollador.
- **Datos (tepic-prod)**: `MERGE` sobre `CREDITOS.COD_CONDICION_VENTA` (427 créditos), en
  `db-scripts/PROC_LIST_RECUPERO_IVA/pendientes/04-creditos-migrados-condicion-desde-intelisis.sql`, con la
  lista de créditos afectados en `rollback/` (se vuelven a 1). `CREDITOS` no tiene triggers de UPDATE.
- **Consumidores (`JKMT_DONDE_SE_USA('PROC_LIST_RECUPERO_IVA')` en tepic-prod)**: sin resultados. Ningún
  webservice, formulario, browser ni reporte lo referencia por código. Se usa desde el panel 914 del
  exportador. El cambio es de lógica interna y mantiene la firma: riesgo **MEDIO** solo para el panel
  914, donde únicamente cambia el valor de `PLAZO_MESES`.
- **dependencias.json**: sin cambios.
- **Documentación**: nuevo `docs/auditorias/creditos-migrados-sin-condicion-venta.md`.
