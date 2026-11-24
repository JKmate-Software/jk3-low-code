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

- `PROC_LIST_RECUPERO_IVA`, secciones `CREDITOS` y `PUNITORIOS`: `PLAZO_MESES` se toma de la condición
  de venta del crédito (`CREDITOS.COD_CONDICION_VENTA`). Se usa la de la factura origen solo si el
  crédito no tiene condición o tiene 1 "MIGRACION". Mismos parámetros y mismas columnas de salida. No
  cambia ningún importe ni ninguna otra columna. Las demás secciones (`COMPROBANTES CONTADO`,
  `CTA CTE CONTADO`, `MANTENIMIENTO`) no cargan `PLAZO_MESES` y quedan igual.
- Nueva consulta de control (un único `SELECT`, de solo lectura) que lista los créditos cuya factura y
  cuyo crédito tienen la condición 1 "MIGRACION". Con ella el personal de IT del cliente puede
  configurarles la condición de venta real. Se documenta en
  `docs/auditorias/creditos-migrados-sin-condicion-venta.md`. No se infiere ningún plazo: la consulta
  solo muestra datos de referencia (cuotas y vencimientos).
- Contado: no se toca. Que `PLAZO_MESES` sea 0 es lo correcto, y se le explica al usuario.

Fuera de alcance:
- `CONDICION_VENTA` vacía (contrato 134064): la trata `apt-tarea-5963-control-condiciones-venta-sin-condicional`.
- Filas de crédito con "COND VTA CORTO PLAZO" y vencimientos a 4 años: `CONDICION_VENTA` sale de los
  condicionales contables de la factura, no del plazo.
- Corregir datos: este change no modifica ningún crédito ni ninguna factura. Lo configura IT con la consulta.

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
- **Consumidores (`JKMT_DONDE_SE_USA('PROC_LIST_RECUPERO_IVA')` en tepic-prod)**: sin resultados. Ningún
  webservice, formulario, browser ni reporte lo referencia por código. Se usa desde el panel 914 del
  exportador. El cambio es de lógica interna y mantiene la firma: riesgo **MEDIO** solo para el panel
  914, donde únicamente cambia el valor de `PLAZO_MESES`.
- **dependencias.json**: sin cambios.
- **Documentación**: nuevo `docs/auditorias/creditos-migrados-sin-condicion-venta.md`.
