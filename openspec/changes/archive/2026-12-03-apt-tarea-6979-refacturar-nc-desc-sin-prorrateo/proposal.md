**Tarea JKmate:** #6979 -- Ubicar y refacturar NC por descuento sin prorrateo proporcional y comparar asientos para ajuste (Tepic)
**Ticket JKmate:** #72215 -- Reportes Fiscales - ISR

# Proposal

## Why

Hasta el 12-13/11/2026 (changes de las tareas #6768 y #6788), `PROC_PROCESAR_PAGOS_YF_GENNC` armaba la NC por
descuento con una sola línea por factura de origen, con el primer artículo que encontraba (`FIRST 1` sin
`ORDER BY`), sin repartir el descuento entre los conceptos. Ejemplo: F-0001-90003103 (ATAU-4200 14.725,00 +
SERV-0007 16.340,00) → N-0001-00006499 (timbrada el 11/11/2026, asiento contable 787222) con una sola línea
ATAU-4200 por 125,27.

El detalle por concepto de esas NC está mal y, cuando la factura mezcla conceptos gravados y exentos, también
el IVA. Los changes de #6768/#6788 corrigieron el circuito hacia adelante y dejaron afuera las NC ya
emitidas. El análisis de #6768 estimó 1.176 facturas de origen con más de un concepto desde 2025, 4 de ellas
con conceptos gravados y exentos. La contadora necesita, además, saber cuánto cambia la contabilidad para
cargar los asientos de ajuste.

## What Changes

Corrección de datos en tepic-prod y análisis en una copia. No cambia formularios ni SPs productivos.

- **Relevamiento (tepic-prod, solo escribe en tablas `TMP_`):** lista las NC por descuento cuyo detalle no
  coincide con el reparto de `PRV_INS_DET_NC_DESC_PRORR` sobre su factura de origen, y las clasifica.
  - **Factura de origen:** la que tiene la cuota pagada en el mismo crédito, cuota y movimiento de fondo que
    la fila de descuento de `CUOTAS`. Es el mismo criterio que el circuito vigente.
  - **Exclusiones:** las NC del universo de la #6957 (`TEPIC_NCDOBLES_REHACER`), las anuladas y las ya
    canceladas.
  - **Se marcan aparte y no se refacturan:** las NC con doble descuento de ene–sep/2025 (descuento también
    en la factura), las NC sin factura de origen identificable y aquellas cuyo total no coincide con los
    descuentos de sus cuotas.
  - El desarrollador valida el listado antes de corregir nada.
- **Ensayo en una copia de tepic-prod:**
  - se refacturan las NC validadas;
  - se regeneran sus asientos con `GENERAR_ASIENTO_COMPROBANTE`;
  - se comparan, neto por cuenta, contra el asiento contable vigente.

  El resultado es el Excel para la contadora, y además prueba la refacturación antes de correrla en prod.
- **Refacturación en tepic-prod**, por sustitución (mismo patrón que la reemisión del 19/10/2026):
  - NC nueva con el detalle prorrateado y el mismo total;
  - la original se cancela con motivo 01 apuntando a la nueva;
  - el asiento de módulo pasa a la NC nueva sin modificarse;
  - `CUOTAS` y `CONTRATOS` se vuelven a vincular a la nueva.

  El reparto lo hace `PRV_INS_DET_NC_DESC_PRORR`, que redondea a 2 decimales. No se usa
  `JKMT_ARREGLAR_DETCOMP_NC`, que dejó alícuotas con 3 decimales y provocó rechazos del PAC en la #6957.
- **Timbrado y cancelación:** siguen el circuito habitual (cola de timbrado y `COMPROBANTES_CANCELADOS`
  sin procesar). El change controla el resultado: rechazos del PAC y cancelaciones pendientes.

## Capabilities

### New Capabilities

Ninguna: es una corrección de datos puntual (`skip_specs: true`).

### Modified Capabilities

Ninguna. El comportamiento del circuito de NC por descuento ya quedó especificado por #6768/#6788.

## Impact

- **Formulario afectado:** ninguno se modifica. Los datos corregidos son los de `abm/imputyfacturacion`
  (proceso 1111111704).
- **Tools MCP:** ninguna de estructura. `firebird-clientes`:
  - `base: "tepic-prod"` para el relevamiento, la refacturación y los controles;
  - el alias de la copia (`tepic-isr` u otro que informe el desarrollador) para el ensayo.
- **Cambios de BD:** objetos de trabajo en tepic-prod, anotados en
  `openspec/changes/apt-limpieza-fin-excepcion-tepic-prod/objetos-a-borrar.md`:
  - tablas `TMP_NCP_UNIVERSO`, `TMP_NCP_ORIGEN`, `TMP_NCP_ESPERADO` y `TEPIC_NCDESC_REHACER` (esta última es
    la traza de la refacturación);
  - SPs `TMP_NCP_RELEVAR`, `TMP_NCP_REFACTURAR` y `TMP_NCP_REVERTIR`;
  - excepción `TMP_EX_NCP_CONTROL`.

  En la copia se suman `TMP_NCP_ASI_*`, `TMP_NCP_CARGAR` y `TMP_NCP_REGENERAR`. Scripts en
  `db-scripts/TEPIC_NCDESC_REHACER/otras-bases/`.
- **Datos productivos que cambian en tepic-prod:** `COMPROBANTES` (NC nuevas; las originales con
  `ANULADO = 1`), `DET_COMPROBANTES*` de las NC nuevas, `COMPROBANTES_CANCELADOS`, `ASIENTOS_MODULOS`
  (cambia la NC a la que apunta), `CUOTAS`, `CONTRATOS` y `SERVICIO_SEPELIO_ENTIDADES`.
  `ASIENTOS`/`DET_ASIENTOS` no se tocan.
- **SPs existentes que se usan sin modificarse:** `PRV_INS_DET_NC_DESC_PRORR`,
  `PROC_COPIAR_COMPROBANTE_COEF`, `PROC_GET_PROX_NRO_COMPROB_GEN`, `PROC_ACT_TOTAL_COMPRO_DE_DET` y
  `GENERAR_ASIENTO_COMPROBANTE` (este último solo en la copia).
- **Externo:** cerca de 1.176 CFDI nuevos para timbrar y la misma cantidad de cancelaciones ante el SAT,
  por el circuito habitual.
- **Dependencias nuevas en `dependencias.json`:** ninguna.
- **Fuera de alcance:**
  - cargar los asientos de ajuste (los carga la contadora);
  - modificar asientos en prod;
  - el universo de la #6957;
  - el circuito de generación de NC (#6768/#6788);
  - refacturar las NC con doble descuento de 2025 (se relevan y se deciden en otra tarea).
