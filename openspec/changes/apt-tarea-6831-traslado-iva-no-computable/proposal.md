**Tarea JKmate:** #6831 -- Crear tipo de comprobante de compras para facturas de construcción con tratamiento especial en la DIOT
**Ticket JKmate:** #73822 -- Reporte DIOT de comprobantes origen con traslado de IVA

# Proposal

## Why

Las facturas de construcción de Desarrollo Urbano de Tepic van a discriminar el IVA en el detalle (lo que
pide la DIOT), pero su contabilidad es neteada: el asiento modelo 88 no tiene cuenta de IVA. Hoy, al
pagarse, cualquier factura a crédito con `IVA` > 0 aparece en "Traslados IVA compras" como pendiente de
traslado de IVA. Generar ese traslado movería un IVA que nunca se contabilizó. El change
`apt-tarea-6831-diot-comprobante-construccion` marca esos tipos con `TIPOS_COMPROBANTES.IVA_NO_COMPUTABLE`
= 1; este change hace que el traslado los respete. Va separado para no mezclar migraciones: este pasa por
DESARROLLO y el repositorio de migraciones, y el de la DIOT se aplica directo en tepic-prod.

## What Changes

- `PROC_GEN_SEMI_MOVIMIENTOS_TRAS`: no lista, ni como pendientes ni como generados, los pagos de
  comprobantes cuyo tipo tiene `IVA_NO_COMPUTABLE` = 1.
- `PROC_GET_CUENTAS_A_TRASLADAR`: no suma el IVA de esos comprobantes al armar el movimiento de traslado
  de un pago que también cancela otras facturas.
- `PROC_GEN_MOVI_FONDOS_IVA_TRAS`: no marca sus cuotas con `COD_MOVIMIENTO_TRAS_IVA`.
- Los tres SP mantienen su firma. Para los tipos sin la marca (todos los actuales), el comportamiento no
  cambia.

## Capabilities

### New Capabilities
- `traslados_iva_compras/traslado-iva-no-computable`: exclusión del traslado de IVA de pendiente a pagado
  para los comprobantes de proveedores de tipos con `IVA_NO_COMPUTABLE` = 1.

### Modified Capabilities
<!-- Ninguna: traslados_iva_compras no tiene specs previas. -->

## Impact

- **Formulario afectado**: `abm/traslados_iva_compras` (proceso 111741547), vía los webservices
  `PROC_GEN_SEMI_MOVIMIENTOS_TRAS` (111741394) e `PROC_INS_SEMI_MOVIMIENTOS_TRAS` (111741403). No hay
  cambios estructurales ni de eventos, ni tools MCP de estructura.
- **Base de datos (DESARROLLO -> repositorio de migraciones -> tepic-prod)**: `CREATE OR ALTER` de
  `PROC_GEN_SEMI_MOVIMIENTOS_TRAS`, `PROC_GET_CUENTAS_A_TRASLADAR` y `PROC_GEN_MOVI_FONDOS_IVA_TRAS`, con
  la misma firma. Sin cambios de esquema.
- **Consumidores** (`JKMT_DONDE_SE_USA` no existe en la base; se relevó con `RDB$PROCEDURE_SOURCE` y el
  catálogo de webservices). Riesgo MEDIO en todos: cambia solo la lógica interna, con la misma firma.
  - `PROC_GEN_SEMI_MOVIMIENTOS_TRAS`: el webservice 111741394, del formulario `abm/traslados_iva_compras`.
  - `PROC_GEN_MOVI_FONDOS_IVA_TRAS`: `PROC_INS_SEMI_MOVIMIENTOS_TRAS` (webservice 111741403, mismo
    formulario).
  - `PROC_GET_CUENTAS_A_TRASLADAR`: `PROC_GEN_MOVI_FONDOS_IVA_TRAS`.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Orden con el change de la DIOT**: tiene que estar en tepic-prod antes de corregir los comprobantes de
  construcción (task 3.1 de `apt-tarea-6831-diot-comprobante-construccion`).
