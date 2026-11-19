**Tarea JKmate:** #6764 -- Consulta General de Cliente - Saldos a Favor: mostrar nro de recibo cuando el saldo nace de un cobro
**Ticket JKmate:** #75230 -- Consulta General de Cliente - Saldos a Favor: mostrar número de recibo cuando el saldo viene de un cobro

## Why

En Consulta General de Cliente, pestaña Saldos a Favor, la columna "Nro Comprobante" queda en blanco
cuando el saldo nace de un recibo de cobro (cargo automático, anticipo o excedente de pago). En esos
casos el saldo no se puede rastrear hasta su documento de origen, aunque el recibo existe y tiene
número. Lo reclama Inmobiliaria de Cortes (Honduras) con un caso concreto: saldo de L 1,895.25 del
27/10/2026 originado por el recibo Z-0017-00037852. Ya confirmaron la opción A: la misma columna,
sin columnas nuevas.

## What Changes

- La columna "Nro Comprobante" de `GRID_SALDO_FAVOR` muestra el número del documento que originó el
  saldo. Si el saldo viene de un comprobante del talonario, muestra ese comprobante, como hasta ahora.
  Si viene de un cobro, muestra el número del recibo (`MOVIMIENTOS_FONDOS`).
- El cambio se limita al SSQL del webservice `Get_Saldos_aFavor_Consulta` (COD 100395277): pasa a
  leer `NRO_COMPROBANTE_SALDO` de `PROC_GET_SALDOS_A_FAVOR`, que el SP ya calcula, con el alias
  `NRO_COMPROBANTE`. Así el campo que consume la grilla mantiene su nombre.
- No cambian la grilla, los eventos ni la base de datos.

Fuera de alcance (según la tarea): modificar `PROC_GET_SALDOS_A_FAVOR`/`PROC_GET_SALDOS_A_FAVOR_PARAM`;
agregar columnas, un buscador o un botón para abrir el recibo. Esos puntos quedaron abiertos en la
validación con el cliente: si los pide, se resuelven en otra tarea. Tampoco entran corregir, aplicar
o reimputar saldos.

## Capabilities

### New Capabilities
- `consultageneralcliente/saldos-a-favor-documento-origen`: la pestaña Saldos a Favor de la Consulta
  General de Cliente identifica el documento (comprobante del talonario o recibo de cobro) que originó
  cada saldo pendiente.

### Modified Capabilities
<!-- Ninguna: no hay spec previa de la pestaña Saldos a Favor. -->

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/1002011519-consultageneralcliente/` (abm/consultageneralcliente),
  pestaña "Saldos a Favor", grilla `GRID_SALDO_FAVOR`, cargada por `cargarSaldosFavor()` en
  `eventos/1002011519-FORM_SCRIPTS.js`. El JS y la grilla no cambian.
- **Tools MCP para el cambio:** `modificar_webservice` sobre `Get_Saldos_aFavor_Consulta` (100395277),
  solo el SSQL. No cambian los parámetros (`COD_CLIENTE`) ni los campos de salida
  (`TALONARIO`, `NRO_COMPROBANTE`, `FECHA`, `SALDO`). Sin `crear_control`/`modificar_control`/columnas.
- **Cambios de BD:** sin cambios de esquema ni de procedures. Sin scripts en `db-scripts/`.
- **Impacto en otros consumidores (`JKMT_DONDE_SE_USA`, webservice `Get_Saldos_aFavor_Consulta`):**
  - `abm/consultageneralcliente` (`FORM_SCRIPTS`, `cargarSaldosFavor`) (riesgo MEDIO): misma firma,
    pero cambia el contenido del campo `NRO_COMPROBANTE`, que ahora también trae el número del recibo.
    Es el único consumidor y el destinatario del cambio.
- **Dependencias nuevas en `dependencias.json`:** ninguna (`Get_Saldos_aFavor_Consulta` ya está linkeado).
