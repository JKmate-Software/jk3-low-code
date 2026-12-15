**Tarea JKmate:** #7106 -- Corregir observaciones del Recupero de IVA oct-2026: facturas hijas, punitorios, condición de venta y traslados de anticipos
**Ticket JKmate:** #75545 -- Recupero de IVA

# Proposal

## Why

En el Recupero de IVA de octubre 2026, el recibo R-0001-00016208 (RUIZ DEL REAL ELIA JOSEFINA, factura
F-0001-00006728 "CARGO POR CESIÓN DE DERECHOS") sale sin contrato, fecha de contrato ni sucursal.
`PROC_LIST_RECUPERO_IVA` busca el contrato por la factura del crédito, y una cesión de derechos no tiene
contrato propio. El crédito 148531 sí guarda su propuesta (43906), que tiene un único contrato
(M-0001-00079469, 30/11/2013, sucursal PARQUE).

La condición de venta de esa fila (COND VTA CONTADO) quedó así por un olvido del operador al facturar
(hay un ticket aparte para alertarlo): el reporte muestra el dato cargado y no se toca.

## What Changes

- `PROC_LIST_RECUPERO_IVA`, secciones CREDITOS y PUNITORIOS: si no hay contrato por la factura del crédito,
  se toma el de `CREDITOS.COD_PROPUESTA` cuando esa propuesta tiene un único contrato. Completa
  `FECHA_CONTRATO`, `NRO_CONTRATO` y `SUCURSAL`. Con varios contratos, siguen vacíos.

Fuera de alcance: `CONDICION_VENTA` (dato a corregir por operación), y los puntos 1, 2 y 4 de la tarea 7106
(el 2 en el change `apt-tarea-7106-punitorios-sin-factura-hija`).

## Capabilities

### New Capabilities
- `proc_list_recupero_iva/contrato-recupero-iva`: de dónde salen el contrato, su fecha y la sucursal en
  las filas de créditos y punitorios del reporte de recupero de IVA.

### Modified Capabilities
- Ninguna.

## Impact

- **Código / formulario afectado**: `PROC_LIST_RECUPERO_IVA` (tepic-prod, excepción vigente hasta
  2026-12-31). `JKMT_DONDE_SE_USA` no devuelve consumidores en DESARROLLO ni en tepic-prod (lo usan el
  exportador Excel y `PROC_LIST_CRUCE_RECUPERO_IVA` por SQL): riesgo MEDIO, misma firma, cambia la lógica
  interna.
- **Tools MCP para el cambio estructural**: ninguna.
- **Cambios de BD**: sin cambios de esquema. Script
  `db-scripts/PROC_LIST_RECUPERO_IVA/pendientes/07-proc-list-recupero-iva-contrato-por-propuesta.sql`.
- **Dependencias nuevas en dependencias.json**: ninguna.
- **Depende de** `apt-tarea-7106-punitorios-sin-factura-hija`: el script 07 parte de la versión que deja su
  script 06 y se aplica después.
