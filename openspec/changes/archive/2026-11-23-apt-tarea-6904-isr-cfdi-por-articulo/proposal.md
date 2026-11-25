**Tarea JKmate:** #6904 -- Comparar nueva versión del ISR de Intelisis al 31/12/2025 contra JakeMate (PROC_COBROS_ACT)
**Ticket JKmate:** #72215 -- Reportes Fiscales

# Proposal

## Why

Intelisis entregó una versión nueva del Excel ISR al 31/12/2025: "2026 Analisis Contratos al 31 de DIC
Inicial (Depurado)". Al cruzarla contra `PROC_CONSULTA_ISR_TEPIC`, el folio fiscal (`FACTURA_CFDI`)
coincide en solo 14.072 de las 21.363 filas. El SP toma el CFDI de la **primera** venta
'Financiamiento' de la propuesta, sin mirar el artículo. Por eso, en las propuestas con varios
productos repite el mismo folio en todos los contratos, y en 512 propuestas informa el folio de la
venta de contado de $1. El Excel informa un folio por producto.

Simulamos el folio tomado por artículo del contrato en `TMP_ISR_V2_JK.CFDI_ART`. Con esa regla
coincide con el Excel en las **21.363 filas**: contrato, artículo y folio. Para eso hay que tomar el
artículo ATAU-5000 de JK como el ATAU-4820 de Intelisis (815 filas). El desarrollador confirmó esa
equivalencia el 2026-11-23.

## What Changes

- `PROC_CONSULTA_ISR_TEPIC` (tepic-prod) pasa a filtrar la venta del folio por el artículo del
  contrato (`ARTICULO_CONTRATO`, que el SP ya calcula para cancelaciones y devoluciones), con la
  equivalencia ATAU-5000 → ATAU-4820. Es el "cambio m".
- El cambio m solo cambia el valor de `FACTURA_CFDI` en las ventas migradas (anteriores al
  01/01/2026). La firma, las columnas, la cantidad de filas y los importes no cambian.
- **Cambio n** (agregado el 2026-11-23, a pedido del desarrollador): el SP incluye 4 contratos de
  contado de $1 sin crédito, que Intelisis informa como el segundo producto de una propuesta
  financiada, con su propio folio:
  - MA8796 → 129644 (ATAU-5000)
  - MA8824 → 129819 (ATAU-5000)
  - BR4273 → 134083 (SERV-0030)
  - BR4737 → 137194 (SERV-0030)

  Hasta ahora quedaban afuera porque el SP solo informa contratos con crédito. La excepción se
  limita a esos 4 `COD_CONTRATO` e informa el saldo en 0, como el Excel. El reporte pasa de 21.363 a
  21.367 filas.
- Diferencia que queda en el Excel y se informa a Intelisis y Contabilidad, sin cambio en JK: sigue
  la copia CXC de CEN6267 (folio 127CC5D5-AE1E-4A90-AFBD-51051A1C1561), que había que quitar. Sin esa
  fila, el Excel y JK tienen las mismas 21.367 filas.
- **Fuera de alcance:**
  - El resto de las columnas del Excel nuevo: importe a acumular, bonificación por pronto pago, saldo
    para impuestos diferidos y el bloque al 31/12/2024.
  - Corregir datos en Intelisis.
  - Subir el SP al repositorio de migraciones, que impide la excepción de tepic-prod vigente hasta
    ≈ 2026-12-01.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `proc_consulta_isr_tepic/consulta-isr`: se agrega el requisito del folio fiscal por artículo del
  contrato. La capability todavía vive en el change sin archivar `apt-proc-consulta-isr-tepic`: hay
  que archivarlo antes que este.

## Impact

- **Código/formulario afectado:** ninguno. No se toca ningún formulario de `JK3-ADA/Forms/`.
- **Tools MCP de estructura:** no aplica.
- **Cambios de BD (tepic-prod, excepción de la memoria `trabajo-en-tepic-prod`):**
  - `CREATE OR ALTER PROCEDURE PROC_CONSULTA_ISR_TEPIC`:
    `db-scripts/PROC_CONSULTA_ISR_TEPIC/aplicados/20261123-01-proc-consulta-isr-tepic-cfdi-articulo.sql`.
  - Rollback, extraído antes de aplicar:
    `db-scripts/PROC_CONSULTA_ISR_TEPIC/rollback/20261123-01-proc-consulta-isr-tepic-cfdi-articulo-rollback.sql`.
  - Tablas de trabajo `TMP_ISR_V2_EXCEL` y `TMP_ISR_V2_JK`, ya creadas por el desarrollador. Se borran
    con `workspace/ISR/carga-v2/99-drop.sql` después de validar.
- **Consumidores de `PROC_CONSULTA_ISR_TEPIC`** (tepic-prod, 2026-11-23):
  - `JKMT_DONDE_SE_USA('PROC_CONSULTA_ISR_TEPIC', NULL, NULL, NULL)` no devuelve nada. Esa función no
    ve los paneles: los consumidores salen de la búsqueda directa en `PANELES` y del change
    `apt-proc-consulta-isr-tepic`.
  - Panel 913 "ISR" (`PANELES.CONSULTA_SQL`), **riesgo MEDIO**: solo cambia la lógica interna, la
    firma es la misma. Va a ver otro folio en los contratos con varios productos.
  - Webservice 111741876 `PROC_CONSULTA_ISR_TEPIC`, **riesgo MEDIO**, por el mismo motivo.
- **Dependencias nuevas en `dependencias.json`:** ninguna.
