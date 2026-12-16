**Tarea JKmate:** #7261 -- Revisar y corregir NC pendientes en CxC Plenitud que descuentan en el Balance por tercero
**Ticket JKmate:** #75757 -- Conciliación de cartera de clientes vs. balance de prueba por tercero

# Proposal

## Why

En Plenitud, cuando un recibo cobra de más, el sobrante queda en `SALDOS_A_FAVOR`, pero Cuentas por Cobrar (CxC) no
lo lista. Si el asiento dejó ese importe en la cuenta de clientes 13050501, el Balance por tercero muestra un saldo a
favor que CxC no tiene. Es la causa más grande que queda: 495 de los 879 documentos con saldo a favor y sin CxC al
16/12/2026, por 29,1 millones. Análisis: `docs/explorations/75757-saldos-favor-879-al-16-12.md`.

`PROC_CUENTAS_X_COBRAR_PLENITUD` ya tiene el bloque que debería listarlos, con tres defectos:

- `FECHA_CORTE_1` se asigna dentro de un comentario, queda NULL y descarta todos los recibos no revertidos.
- El saldo sale positivo, así que sumaría a la cartera.
- No distingue en qué cuenta quedó el sobrante. Los que fueron a la 23802001 "Reintegros por pagar" ya no están en
  el saldo contable del cliente y no deben restar.

## What Changes

- Los recibos con sobrante pendiente se listan con `A_CUENTA` y `SALDO` negativos: restan de la cartera.
- Solo los recibos cuyo asiento acredita la 13050501 y no acredita la 23802001.
- No se listan los recibos sin asiento, los de sobrante consumido (saldo 0) ni los revertidos a la fecha de corte.

Efecto en plenitud-prod al 16/12/2026:

| | Hoy | Con el cambio |
|---|---|---|
| Filas del SP (todos los clientes) | 2.924 | 4.106 (1.182 recibos de 1.043 clientes) |
| Suma de `SALDO` | 2.505.297.640,41 | 2.465.993.508,70 (-39.304.131,71) |
| Documentos que pasan a conciliar (simulado) | | 508, por 31,2 millones |
| Documentos que dejan de conciliar (simulado) | | 0 |

Fuera de alcance:

- El saldo a favor a una fecha pasada: `SALDOS_A_FAVOR` guarda el saldo actual (ver design.md).
- Que los recibos X-0010 manden el sobrante a la 23802001, como hacen los R-1012. Es un cambio contable.
- Las demás causas del informe: saldos de 2025, nómina, créditos sin factura y facturas sin asiento.
- Los terceros con documento distinto (tarea #7277) y Protección Plenitud LLC.
- Excluir el asiento C-0101-00001615 y los ajustes de diciembre de 2025.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `cuentas_por_cobrar_plenitud/exportacion-cuentas-por-cobrar`: se agrega qué sobrantes de recibos se informan y con
  qué signo.

## Impact

- **Código / formulario afectado**: ninguno. `abm/cuentas_por_cobrar_plenitud` (111741623) no se toca:
  `BTNEXPORTAR_CLICK` vuelca el resultado sin transformar los importes.
- **Tools MCP estructurales**: ninguna.
- **Cambios de BD**: `CREATE OR ALTER` de `PROC_CUENTAS_X_COBRAR_PLENITUD`, misma firma. Sin cambios de esquema ni de
  datos. Destino: **plenitud-prod**, por la excepción vigente hasta el 31/12/2026.
- **Consumidores** (`JKMT_DONDE_SE_USA` y dependencias, en plenitud-prod; cambia solo la lógica interna):
  - `abm/cuentas_por_cobrar_plenitud`, `BTNEXPORTAR_CLICK` (`btnExportar`), webservice
    `PROC_CUENTAS_X_COBRAR_PLENITUD` (riesgo MEDIO): el Excel trae más filas, con saldo negativo, y el total baja.
  - `PROC_GEN_CONTROL_INFORMES`, control de clientes de `abm/control_informes_contable` (riesgo MEDIO): suma `SALDO`
    por documento, así que cambian `CUENTAS_POR_COBRAR` y su diferencia. No requiere modificarlo.
  - Sin consumidores Delphi (índice del 2026-12-03 y búsqueda directa en `.pas`/`.dfm`).
- **Dependencias nuevas** en `dependencias.json`: ninguna.
