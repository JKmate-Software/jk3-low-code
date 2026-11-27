**Tarea JKmate:** #6957 -- Analizar impacto en Recupero de IVA de NC dobles o mal prorrateadas refacturadas el 19/10/2026 y proponer solución

# Proposal

## Why

Entre enero y agosto de 2026 se emitieron NC por descuento con el importe duplicado (o más). El
19/10/2026 se cancelaron y se reemitieron con el importe correcto, y en 167 casos hubo una segunda
reemisión. Al reemitir se corrigió CUOTAS, pero no la contabilidad: los 1.787 asientos de esas NC
siguen con los importes de la NC doble. La contadora necesita, comprobante por comprobante y cuenta
por cuenta, cómo está cada asiento y cómo debió ser, para cargar asientos de ajuste mensuales.

### Diagnóstico ya hecho: Recupero de IVA no está afectado

Consultado en tepic-prod (solo lectura) el 2026-11-25:

- Las filas de descuento de CUOTAS (`MONTO = 0`, `DESCUENTO > 0`) ya apuntan a la NC corregida, con el
  importe correcto y la `FECHA_RENDICION` del cobro original. Ejemplo: N-0000-00000286 (504,93) →
  N-0000-00001190 (62,83 + 54,32 + 51,16 = 168,31), cobro de febrero.
- `PROC_LIST_RECUPERO_IVA` agrupa por `CU.FECHA_RENDICION`, así que toma la NC correcta en el mes del
  cobro. Ninguna de las 1.798 NC originales sigue vinculada a CUOTAS.
- Los reportes generados antes del 21/11/2026 no descontaban NC (sumaban solo `MONTO`). Las NC dobles
  nunca entraron al reporte. Si los períodos declarados tienen diferencias, vienen del cambio del 21/11,
  no de las NC dobles.
- Queda un caso ajeno a la lista: N-0002-00002967 (talonario 10281, anulada) sigue vinculada en 2
  filas de CUOTAS (cobro 628924, junio, 102,64). Queda fuera de este change; se decide aparte si
  `PROC_LIST_RECUPERO_IVA` filtra las NC anuladas o si se corrige el dato.

### Lo que sí quedó mal: los asientos

- A `ASIENTOS_MODULOS` se le cambió la NC a la que apunta (ahora la corregida), pero conservó la fecha
  y el detalle de la original. `ASIENTOS`/`DET_ASIENTOS` siguen igual. Ejemplo: N-0000-00001190
  (168,31) → módulo 252828 / contable 487435 (código 179366), con fecha 03/02/2026 y 504,93 al haber
  de 4104 CLIENTES CONTADO.
- No hay reverso en octubre: el mayor de enero a agosto tiene las NC con el importe doble.

### Agregado el 2026-11-25: NC del lote rechazadas al timbrar

Las NC del lote reemitido tienen fecha 25/11/2026 y se timbran ese día. El PAC rechaza algunas con
CFDI40119 (el total no cuadra) y CFDI40221 (el traslado no es el redondeo de la suma de los conceptos).
Ejemplo: N-0002-00005602.

- **Causa:** `DET_COMPROBANTES_ALICUOTAS.IMPORTE` quedó con 3 decimales (8,85 / 7,902 / 5,924), mientras
  `DET_COMPROBANTES.IVA_DISCRIMINADO` y `COMPROBANTES.IVA` tienen 2. La suma da 22,676, que redondea a
  22,68, y el IVA es 22,67.
- **Alcance:** 1.764 NC con alícuotas de 3 decimales. De las 1.743 sin timbrar, en 464 la suma
  redondeada no daba el IVA de la cabecera; las otras pasaban de casualidad.

## What Changes

- **Corrección de datos en tepic-prod (aplicada el 2026-11-25 con ok del desarrollador):** en las 1.743
  NC sin timbrar, cada alícuota de IVA toma el `IVA_DISCRIMINADO` de su renglón.
  - Son 3.695 filas, con un máximo de 0,005 por fila.
  - Respaldo en `TMP_NCD_ALI_3DEC_BKP`.
  - Script:
    `db-scripts/TEPIC_NCDOBLES_REHACER/otras-bases/tepic-prod-corregir-iva-alicuotas-3dec.sql`
  - Las 21 NC ya timbradas quedan como están.
- **El resto es análisis:** no cambia formularios ni SPs de tepic-prod.

- Sobre una **copia** de tepic-prod (el backup del 25/11/2026 restaurado en tepic-test), regenerar el
  asiento de cada NC corregida con el generador del sistema (`GENERAR_ASIENTO_COMPROBANTE`, modelo de
  `TIPOS_COMPROBANTES.COD_ASIENTO_ASOCIADO`, `MOD_VENTAS`). La comparación es contra el asiento
  contable vigente, neto por cuenta, que es lo que hoy está en el mayor.
- Para eso se usan tablas y SPs descartables `TMP_NCD_*`, ya escritos en
  `db-scripts/TEPIC_NCDOBLES_REHACER/otras-bases/`.
- Entregar un Excel a la contadora con tres hojas:
  - detalle por comprobante y cuenta: actual, debió ser y ajuste al debe o al haber;
  - resumen por período y cuenta, base de un asiento de ajuste por mes;
  - controles: NC con error, sin cuenta o desbalanceadas; total de la NC modificado al regenerar; 4104
    que no cuadra.
- Dejar el diagnóstico de Recupero de IVA documentado en la tarea.

## Capabilities

### New Capabilities

Ninguna. Es un análisis puntual: no cambia el comportamiento del sistema. El change lleva
`skip_specs: true` (mismo criterio que `apt-tarea-6937-isr-cruce-saldo-otorgamiento`).

### Modified Capabilities

Ninguna.

## Impact

- **Formularios:** ninguno. No hay tools MCP de estructura.
- **BD tepic-prod:**
  - Esquema: se creó la tabla descartable `TMP_NCD_ALI_3DEC_BKP`, que se borra cuando las NC estén
    timbradas.
  - Datos: `DET_COMPROBANTES_ALICUOTAS.IMPORTE` de 3.695 filas (1.743 NC fechadas el 25/11/2026), ver
    What Changes.
  - El resto solo fue lectura.
- **Causa de origen (fuera de alcance):** está en `JKMT_ARREGLAR_DETCOMP_NC`, que se llama desde
  `JKMT_REGENERAR_NC_DOBLES_MALAS` en los PASO 1 y 2.
  - En la rama `ELSE` (factura con 2 o más artículos), la línea 71 del cuerpo
    (`NUEVO_DETALLE= cast(...)`) prorratea en `DOUBLE PRECISION` sin redondear y le pasa ese valor a
    `PROC_INSERT_DETALLE_COMPROBANTE`. El renglón queda a 2 decimales, pero la alícuota
    (`NUMERIC(18,3)`) conserva el tercero.
  - Se le informó al responsable de las NC. Arreglo sugerido: reparto por acumulado, como en
    `PRV_INS_DET_NC_DESC_PRORR` (change 6788), o llamar directamente a ese SP. Un `ROUND` suelto puede
    descuadrar 1 centavo contra `TOTAL_DESCUENTO`.
- **BD copia (tepic-test, restaurada del backup del 25/11/2026):**
  - se crean `TMP_NCD_UNIVERSO`, `TMP_NCD_ASI_ACTUAL`, `TMP_NCD_ASI_NUEVO`, `TMP_NCD_CARGAR` y
    `TMP_NCD_REGENERAR`;
  - se borran y regeneran los asientos de módulo de las 1.787 NC;
  - el generador reescribe condicionales y variables de la NC y de su factura asociada, y puede
    redondear los renglones de la NC (`PROC_AJUSTAR_COMPROBANTES_COMP`). Por eso nunca se corre en
    prod.
- **Universo:** `TEPIC_NCDOBLES_REHACER`, con
  `COALESCE(NRO_REEMPLAZO_REEMPLAZO, NULLIF(NRO_COMPROBANTE_NUEVO, ''))`. Son 1.787 NC: 1.620 con una
  reemisión y 167 con segunda. Las 15 originales sin NC nueva están anuladas y sin asiento, y quedan
  afuera.
- **Dependencias JK3:** ninguna. No se toca `dependencias.json`.
- **Fuera de alcance:**
  - cargar los asientos de ajuste (los carga la contadora);
  - reimportar a contabilidad o corregir los asientos en prod;
  - centros de costo;
  - el circuito que generó las NC dobles (tareas #6768 y #6788);
  - el caso N-0002-00002967 de Recupero de IVA.
