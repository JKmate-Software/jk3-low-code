**Ticket JKmate:** #73822 -- Reporte DIOT de comprobantes origen con traslado de IVA

# Proposal

## Why

`PROC_EXPORTAR_DIOT` ya separa bien el neto y el IVA de las facturas de construcción (tipos con
`ES_CONSTRUCCION_DIOT` = 1), pero hoy informa el neto en la columna 16 (`P_COL_16`). Ahora el cliente
pide que ese neto sume en la columna 12 (`VALOR_TOTAL_ACTOS_16`), junto con el resto de las compras al
16% del proveedor. El IVA de construcción sigue en la columna 38.

## What Changes

- `PROC_EXPORTAR_DIOT`: la base de los renglones con IVA de comprobantes con `ES_CONSTRUCCION_DIOT` = 1
  suma en `VALOR_TOTAL_ACTOS_16`, igual que la de los demás comprobantes. `P_COL_16` deja de
  informarse (queda en 0, como la devuelve `PRV_FORMATEAR_RENGLON_DIOT`).
- Sin cambios: el IVA de construcción sigue solo en `P_COL_38` (2 decimales, sin `P_FACTOR`) y no suma
  en `IVA_ACREDITABLE_16`, `P_COL_23` ni `P_COL_36`. Los renglones sin IVA siguen en 50/51/52.
- Efecto lateral esperado: un proveedor que solo tiene construcción con IVA pasa a tener
  `VALOR_TOTAL_ACTOS_16` > 0; sus columnas 22, 23 y 36 siguen en 0 porque no tiene IVA fuera de
  construcción.
- Misma firma: 3 entradas y 54 salidas, mismos nombres y tipos.

## Capabilities

### New Capabilities
<!-- Ninguna -->

### Modified Capabilities
- `exportar_diot/comprobante-construccion-diot`: el neto con IVA de construcción pasa de la columna 16
  a la 12 (`VALOR_TOTAL_ACTOS_16`); la 16 queda en 0. El IVA sigue en la 38.

## Impact

- **Formulario afectado**: no hay formulario propio de la DIOT. El archivo se genera con el exportador
  genérico `abm/exportador_excel` sobre el webservice `PROC_EXPORTAR_DIOT` (111741881). Sin cambios
  estructurales de formulario ni tools MCP de estructura.
- **Base de datos (tepic-prod; excepción DIOT acordada hasta ~2026-12-01)**:
  - `CREATE OR ALTER PROCEDURE PROC_EXPORTAR_DIOT`: misma firma, cambia solo la lógica interna.
  - Sin cambios de esquema.
- **Consumidores del SP modificado** (`JKMT_DONDE_SE_USA` no existe en DESARROLLO ni en tepic-prod; se
  toma el relevamiento del change `apt-tarea-6831-diot-comprobante-construccion`):
  - Formulario genérico `abm/exportador_excel`, vía el webservice `PROC_EXPORTAR_DIOT` (111741881)
    (riesgo MEDIO: misma firma, cambia la lógica interna). Cambian los valores de las columnas 12 y 16
    de los proveedores con facturas de construcción.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
