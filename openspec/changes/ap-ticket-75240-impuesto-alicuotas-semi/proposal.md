**Tarea JKmate:** #7133 -- Analizar cálculo de impuesto en boletas de honorarios (Factura Proveedor) que no impacta en el asiento - Valles Unidos
**Ticket JKmate:** #75240 -- INGRESO DE BOLETAS DE HONORARIOS VU y PF

# Proposal

## Why

En Valles Unidos, al cargar una boleta de honorarios en Factura de Proveedores (web, `abm/ordenescompra`,
modalidad `FACTURACIONPROVEEDORES`), el impuesto se ve en la grilla pero no llega al asiento: el usuario
tiene que entrar a "Editar alícuotas" y reeditar la línea para que se tome. La causa es que
`PROC_INSERT_SEMI_DET_PROV_ALI`, al generar las alícuotas del comprobante temporal en `btnCerrar`, graba
en `MONTO_IVA` de **todas** las alícuotas de la línea el IVA de la línea (`SEMI_DET_COMPROBANTES_PROV.IVA`),
también en las de impuesto. Ese monto es el que después suma `PROC_SET_SEMI_PROV_ACT_TOTALES`, el que
pasa a `DET_COMPROBANTES_PROV_ALICUOTAS` y a `COMPROBANTES_PROVEEDORES.IMPUESTO`, y el que usa
`GENERAR_ASIENTO_PROV` (`C.IVA + C.IMPUESTO`).

## What Changes

- `PROC_INSERT_SEMI_DET_PROV_ALI` toma el `MONTO_IVA` de cada alícuota según su tipo:
  - IVA (no percepción) → `IVA` de la línea, como hoy.
  - Impuesto (no percepción) → `IMPUESTO` de la línea (lo que el usuario ve en la grilla).
  - Percepciones de IVA / de impuesto → `PERCEP_IVA` / `PERCEP_IMPUESTO` que calcula la función de
    alícuotas (`JKMT_TOTAL_IMP_ART_PROV_NU` para artículos, `PROC_TOTAL_IMP_CONCEPTO_PROV` para
    conceptos), porque la grilla no las graba en el detalle.
- Misma firma (entradas `PCOD_COMPROBANTE_PROV`, `ES_NETO`; salidas `ERROR`, `RESULTADO`); sin cambios en
  el formulario ni en "Editar alícuotas".
- Consulta de diagnóstico de solo lectura para ubicar comprobantes ya grabados con el impuesto mal.

## Capabilities

### New Capabilities
- `ordenescompra/alicuotas-factura-proveedor`: cómo se generan los montos de las alícuotas del
  comprobante de proveedor al cerrar la carga, y su consistencia con lo mostrado en la grilla y con el
  asiento.

### Modified Capabilities

## Impact

- **Código/formulario afectado**: ninguno. `JK3-ADA/Forms/1002011537-ordenescompra/` (tomado) no cambia;
  el webservice `insSemiDetAlicuotas` sigue llamando al mismo SP desde
  `eventos/1002011537-100201020-BTNCERRAR_CLICK.js` (vía `grabarSemiDetCompProvAlicuota` de
  `FORM_SCRIPTS.js`).
- **Tools MCP para cambio estructural**: ninguna.
- **Base de datos**: `CREATE OR ALTER PROCEDURE PROC_INSERT_SEMI_DET_PROV_ALI` (lógica interna, misma
  firma): `db-scripts/ordenescompra/pendientes/01-PROC_INSERT_SEMI_DET_PROV_ALI.sql`, con respaldo en
  `rollback/01-PROC_INSERT_SEMI_DET_PROV_ALI-rollback.sql`. Diagnóstico de solo lectura en
  `db-scripts/ordenescompra/datos-prueba/ap-ticket-75240-diagnostico-impuesto-alicuotas.sql`. Sin
  cambios de esquema.
- **Consumidores** (`JKMT_DONDE_SE_USA`, cambio de lógica interna con misma firma → riesgo MEDIO):
  - `abm/ordenescompra` (riesgo MEDIO): webservice `insSemiDetAlicuotas` desde `BTNCERRAR_CLICK`
    (`btnCerrar`) y `FORM_SCRIPTS`. Es el flujo que se corrige; afecta también a NC/ND de proveedor que
    pasan por `btnCerrar`.
  - Consumidores Delphi: ninguno (no figura en `sp-usos.json` ni en la búsqueda directa sobre
    `.pas`/`.dfm` de `DELPHI_SRC_PATH`).
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Fuera de alcance**: corrección de comprobantes y asientos ya grabados (solo diagnóstico), cambios en
  el sistema Delphi (`TFormComprobanteContFacturaProveedor`).
