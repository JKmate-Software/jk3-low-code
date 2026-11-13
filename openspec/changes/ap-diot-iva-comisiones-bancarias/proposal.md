**Tarea JKmate:** #6690 -- Desarrollar reporte DIOT de comprobantes origen con traslado de IVA
**Ticket JKmate:** #73822 -- Reporte DIOT de comprobantes origen con traslado de IVA

# Proposal

## Why

El contador de Desarrollo Urbano de Tepic necesita que el IVA de las comisiones bancarias aparezca en
el borrador DIOT y en la DIOT final. Hoy no aparece: las comisiones se cargan como "Movimientos varios"
de fondos, sin comprobante de proveedor, y `PROC_EXPORTAR_DIOT_BORRADOR` solo lee
`COMPROBANTES_PROVEEDORES`. En octubre de 2026 eso deja afuera 31 movimientos con $10,538.37 de IVA
(planilla `workspace/IVA DE COMISIONES BANCARIAS.xlsx`, validada contra tepic-prod).

## What Changes

- `PROC_EXPORTAR_DIOT_BORRADOR` suma un tercer bloque con los movimientos de fondos de comisiones
  bancarias: tipo de comprobante 10701 (Movimientos varios), no anulados, con la cuenta de fondos 13748
  (305 IVA NO IDENTIFICADO ACREDITABLE) al debe y con la cuenta 14413 (1228 COMISIONES Y SITUACIONES).
  Base = debe de la 14413, IVA = debe de la 13748, `TIPO_IVA` = descripción de la cuenta 13748.
- El proveedor de cada renglón sale del banco de la contracuenta: la cuenta de fondos al haber →
  `CUENTAS_FONDOS.COD_BANCO` → `ENTIDADES.COD_PROVEEDOR` → `PROVEEDORES` (RFC y razón social). Es
  `INNER JOIN`: un movimiento cuyo banco no tenga proveedor no sale.
- `PROC_EXPORTAR_DIOT_BORRADOR` agrega al final la columna de salida `COD_PROVEEDOR INTEGER`, cargada
  también en los dos bloques existentes con `COMPROBANTES_PROVEEDORES.COD_PROVEEDOR`.
- `PROC_EXPORTAR_DIOT` agrupa por `B.COD_PROVEEDOR` del borrador en vez de hacer `INNER JOIN` a
  `COMPROBANTES_PROVEEDORES`. Así las comisiones llegan a la DIOT bajo el proveedor del banco y, por ser
  IVA no identificado, se reparten entre las columnas 23 y 36 con `P_FACTOR`. Para las facturas no
  cambia nada.
- `PRV_FORMATEAR_RENGLON_DIOT`, `PRV_CLASIFICAR_TERCERO`, `PRV_ACT_CTAS_PROV_ALI` y el webservice
  `PROC_EXPORTAR_DIOT` no cambian.

## Capabilities

### New Capabilities
- `exportar_diot/iva-comisiones-bancarias-diot`: inclusión en el borrador DIOT y en la DIOT final del
  IVA de las comisiones bancarias cargadas como movimientos varios de fondos, con el banco como
  proveedor.

### Modified Capabilities
(ninguna: el reparto 22/23/36 de `exportar_diot/desglose-iva-acreditable-diot` rige igual para los
renglones nuevos)

## Impact

- **Base destino**: base local `tepic` (`firebird-clientes`, `E:\Bases\JARDINESTEPIC20261013.fdb`),
  por la misma excepción del change archivado `ap-diot-factor-iva-no-identificado` (design.md D1): los
  SP de DIOT no existen en DESARROLLO.
- **Código / formulario**: ningún formulario. Consumidores (búsqueda manual, `JKMT_DONDE_SE_USA` no
  existe en tepic; `RDB$DEPENDENCIES` en tepic):
  - `PROC_EXPORTAR_DIOT_BORRADOR`: lo usa solo `PROC_EXPORTAR_DIOT` (se ajusta en este change). Cambio:
    columna de salida nueva + renglones nuevos → **riesgo BAJO** para quien lo consulte directo
    (planilla o reporte fuera de JK3): ve renglones sin `COD_COMPROBANTE_PROVEEDOR`.
  - `PROC_EXPORTAR_DIOT` y su webservice `PROC_EXPORTAR_DIOT` (111741881): misma firma, cambia la
    lógica interna → **riesgo MEDIO**: los bancos aparecen como proveedores nuevos en la DIOT.
- **Tools MCP**: ninguna de `jk3-*` (`jk3-DESARROLLO` no apunta a tepic).
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE` de `PROC_EXPORTAR_DIOT_BORRADOR` y de
  `PROC_EXPORTAR_DIOT` en `db-scripts/exportar_diot/pendientes/`, con respaldo en `rollback/` y un
  script descartable en `datos-prueba/` para cargar los proveedores de los bancos en la base local.
- **Datos del cliente (fuera de los scripts)**: para que las comisiones salgan, Tepic tiene que cargar
  `ENTIDADES.COD_PROVEEDOR` en los bancos (hoy vacío en los tres) y asignar banco a la cuenta 14523
  BANORTE INVERSION (hoy sin `COD_BANCO`; en octubre es 1 movimiento, $80 de IVA).
- **Dependencias**: no hay `dependencias.json` (no hay formulario).
- **tepic-prod**: fuera de alcance, igual que en el change anterior; el pase se coordina aparte.
