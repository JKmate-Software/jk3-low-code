**Tarea JKmate:** #7106 -- Corregir observaciones del Recupero de IVA oct-2026: facturas hijas, punitorios, condición de venta y traslados de anticipos
**Ticket JKmate:** #75545 -- Recupero de IVA

# Proposal

## Why

En el Recupero de IVA de octubre 2026 la contadora marcó (hoja PUNITORIOS) que las filas de punitorios
muestran una factura hija y su UUID (`H-0009-...`). Es incorrecto: los intereses se facturan de contado
(nota de débito, PUE) y no generan factura hija. La causa está en el origen:
`PROC_GENERAR_FACTURAS_HIJAS_MOV` estampa el número de la hija del capital también en la cuota de
punitorio del mismo recibo, aunque la hija solo incluye el capital (ej. H-0009-00079044 = 2.367,46 de
capital; el punitorio de 227,28 de la cuota 24 del crédito 133576 no está adentro). El reporte lo lee
tal cual.

Orden acordado con el desarrollador: primero el reporte, después el proceso de facturas hijas y sus datos.

## What Changes

- `PROC_LIST_RECUPERO_IVA`, sección PUNITORIOS: `FECHA_FACTURA_HIJA`, `NRO_COMPROBANTE_FACTURA_HIJA`,
  `COD_TALONARIO_FACTURA_HIJA`, `UUID` y `FECHA_TIMBRADO` salen siempre vacíos. La hija deja de agrupar:
  las filas de punitorio del mismo recibo y crédito pueden juntarse, sin cambio de importes.
- `PROC_GENERAR_FACTURAS_HIJAS_MOV`: las cuotas de punitorio (`MONTO = 0`, `PUNITORIO > 0`, sin
  `DESCUENTO`) dejan de recibir el número de la hija y no forman un grupo propio (un recibo que solo
  cobra punitorios no genera una hija en 0).
- Limpieza de datos: se quita la hija de las cuotas de punitorio ya marcadas (tepic-prod 4.899,
  DESARROLLO 4.709), en DESARROLLO y en tepic-prod.

Fuera de alcance (tarea 7106, puntos 1, 3 y 4): hijas faltantes de octubre (olvido del operador; ticket de
alerta aparte), contrato de la cesión de derechos (change `apt-tarea-7106-contrato-por-propuesta-recupero-iva`)
y traslados de anticipos (pendiente del documento acordado con Seydi).

## Capabilities

### New Capabilities
- `proc_list_recupero_iva/punitorios-sin-factura-hija-recupero-iva`: las filas de punitorios del reporte
  de recupero de IVA no informan factura hija ni UUID.
- `generar_facturas_hijas/hija-sin-cuotas-punitorio`: la generación de facturas hijas no incluye ni marca
  las cuotas de punitorio, y los datos ya marcados se limpian.

### Modified Capabilities
- Ninguna.

## Impact

- **Código / formulario afectado**:
  - Reporte de recupero de IVA: `PROC_LIST_RECUPERO_IVA` (tepic-prod, excepción vigente hasta 2026-12-31).
    `JKMT_DONDE_SE_USA` no devuelve consumidores en DESARROLLO ni en tepic-prod (lo usan el exportador
    Excel y `PROC_LIST_CRUCE_RECUPERO_IVA` por SQL): riesgo MEDIO, misma firma, cambia la lógica interna.
  - `PROC_GENERAR_FACTURAS_HIJAS_MOV`: lo llama `PROC_GENERAR_FACTURAS_HIJASXFIL`, expuesto como
    webservice y usado por **`abm/generar_facturas_hijas` (riesgo MEDIO)**: `BTN_ACEPTAR_CLICK`. Misma
    firma; cambia qué cuotas se marcan.
- **Tools MCP para el cambio estructural**: ninguna (sin cambios de formulario).
- **Cambios de BD**: sin cambios de esquema. Scripts:
  - `db-scripts/PROC_LIST_RECUPERO_IVA/pendientes/06-proc-list-recupero-iva-punitorios-sin-hija.sql` (tepic-prod)
  - `db-scripts/generar_facturas_hijas/pendientes/01-proc-generar-facturas-hijas-mov-sin-punitorio.sql` (DESARROLLO + migración)
  - `db-scripts/generar_facturas_hijas/pendientes/02-limpiar-factura-hija-cuotas-punitorio.sql` (DESARROLLO y tepic-prod)
- **Dependencias nuevas en dependencias.json**: ninguna.
- El script 07 del change `apt-tarea-7106-contrato-por-propuesta-recupero-iva` parte de la versión que deja
  el script 06: este change se aplica primero.
