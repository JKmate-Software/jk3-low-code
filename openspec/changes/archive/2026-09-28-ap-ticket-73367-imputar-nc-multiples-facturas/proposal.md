**Tarea JKmate:** #6165 -- Ordenes de compra - imputar NC de proveedor a varias facturas al grabar

## Why

En `ordenescompra` (1002011537), una Nota de Crédito de proveedor en Cuenta Corriente hoy no se imputa
a ninguna factura: `PROC_GUARDAR_SEMI_COMPPROVEEDOR` la deja completa como saldo a favor en
`SALDOS_A_FAVOR_PROV`, y el operador tiene que ir después a `imputacion_comprobantes_compras` y
aplicarla cuota por cuota. El cliente pide poder imputarla a una o varias facturas del proveedor en el
mismo momento en que la carga (referencia: ticket #73367 del sistema de tickets anterior). La
imputación afecta la cuenta corriente del proveedor; es distinta de la asociación (`COMP_ASOCIADO`),
que sigue siendo a una sola factura.

## What Changes

- Paso nuevo al grabar una NC en Cuenta Corriente: un modal "Imputar a facturas" que lista las
  facturas del proveedor con saldo pendiente y permite cargar un monto a imputar por factura, con
  opción de omitir. Aplica a todos los clientes (sin precompilador).
- Staging en base: un SP llena la tabla SEMI nueva con las facturas imputables del proveedor (un
  lote identificado por `FILTRO`, que queda grabado en `SEMI_COMPROBANTES_PROVEEDORES.FILTRO_IMPUTACION`
  de la NC), y otro SP permite seleccionar/deseleccionar cada factura indicando el importe a imputar.
- Al grabar, `PROC_GUARDAR_SEMI_COMPPROVEEDOR` revalida la selección **antes** de insertar nada (sin
  `WHEN ... DO`, según firebird-conventions): si falla, devuelve error y no se graba nada. Si pasa,
  aplica las imputaciones en la misma transacción que da de alta la NC.
- La lógica de imputación de una cuota se factoriza de `PROC_SET_SEMICRECUOPROV_JK3` (la que usa
  `imputacion_comprobantes_compras`) a un SP privado nuevo `PRV_IMPUTAR_CUOTA_PROV`, con la misma
  estrategia con la que ya se factorizó `PROC_DESIMPUTAR_CUOTA_PROV`. Lo comparten
  `PROC_SET_SEMICRECUOPROV_JK3` y el grabado de la NC, así lo imputado queda en el formato que ya
  reconocen la desimputación y la baja de comprobantes. El monto de cada factura se reparte entre sus
  cuotas pendientes empezando por la más vieja.
- El remanente no imputado queda como saldo a favor (`SALDOS_A_FAVOR_PROV.SALDO`), igual que hoy.
- Fuera de alcance: multimoneda, NC de contado (con movimiento de fondos), cambios en la asociación,
  cambios en `baja_comprobantes_proveedores` e `imputacion_comprobantes_compras`, y el SP legacy
  `PROC_IMPUTAR_NC`.

## Capabilities

### New Capabilities
- `ordenescompra/imputacion-nota-credito-facturas`: imputación de una NC de proveedor en Cuenta
  Corriente a una o varias facturas del proveedor al momento de grabarla desde `ordenescompra`.

### Modified Capabilities
<!-- Ninguna: openspec/specs/ordenescompra/impresion-comprobante-generado no cambia. -->

## Impact

**Código / formulario afectado**
- `JK3-ADA/Forms/1002011537-ordenescompra/eventos/1002011537-FORM_SCRIPTS.js`: `grabarFacturaProveedor()`
  (desvío al modal antes de `seguirEjecutando()` para NOTACREDITO + Cuenta Corriente) y funciones
  nuevas del modal.
- Eventos nuevos de los botones del modal (Aceptar / Omitir) y de las columnas de selección y monto
  de la grilla.

**Tools MCP para el cambio estructural**
- `crear_control` (modal, grilla, totales, botones), `agregar_columna_grilla`,
  `crear_evento_control` / `crear_evento_columna_grilla`, `crear_webservice_desde_procedure`,
  `linkear_webservice_formulario`, `compilar_y_previsualizar`.

**Cambios de BD** (scripts en `db-scripts/ordenescompra/pendientes/`, se ejecutan solo con
confirmación)
- Columna nueva `SEMI_COMPROBANTES_PROVEEDORES.FILTRO_IMPUTACION INTEGER` (nullable; ningún SP
  inserta en esa tabla sin lista de columnas ni usa `SELECT *`, verificado).
- Tabla nueva `SEMI_IMPUTACIONES_NC_PROV` (una fila por factura candidata del lote, con
  `SELECCIONADO`/`MONTO`) + generador `GEN_SEMI_IMPUTACIONES_NC_PROV`. Sin excepción propia.
- SP público nuevo `PROC_INS_SEMI_IMPUT_NC_PROV` (llena el staging; `FILTRO` = `TRANSACCION` de
  `PROC_CARGAR_CREDITOS_CUOTAS_JK3`).
- SP público nuevo `PROC_SET_SEMI_IMPUT_NC_PROV` (selecciona/deselecciona una factura con su importe,
  o deselecciona todo).
- SP público nuevo `PROC_LIST_SEMI_IMPUT_NC_PROV` (lee el lote para la grilla).
- SP privado nuevo `PRV_VAL_IMPUT_NC_PROV` (validaciones previas al grabado).
- SP privado nuevo `PRV_IMPUTAR_CUOTA_PROV` (imputa un pago de una cuota; factorizado de la rama de
  imputación de `PROC_SET_SEMICRECUOPROV_JK3`, igual que `PROC_DESIMPUTAR_CUOTA_PROV`).
- SP privado nuevo `PRV_APLICAR_IMPUT_NC_PROV` (reparte y aplica vía `PRV_IMPUTAR_CUOTA_PROV` y
  recalcula `SALDOS_A_FAVOR_PROV.SALDO` de la NC).
- **Modificación** de `PROC_SET_SEMICRECUOPROV_JK3`: la rama de imputación delega en
  `PRV_IMPUTAR_CUOTA_PROV`. Misma firma, mismas validaciones y mismo recálculo de saldo a favor (refactor
  sin cambio de comportamiento).
- **Modificación** de `PROC_GUARDAR_SEMI_COMPPROVEEDOR`: al inicio, antes de cualquier `INSERT`, llama
  a `PRV_VAL_IMPUT_NC_PROV` y ante error devuelve `RESULTADO = -1` + `MENSAJE_ERROR` y sale; después de
  insertar la NC y su saldo a favor, llama a `PRV_APLICAR_IMPUT_NC_PROV`. Sin `WHEN ... DO`. Misma firma
  (parámetros y columnas de salida sin cambios).
- Sin cambios: `PROC_CARGAR_CREDITOS_CUOTAS_JK3`, `PROC_DESIMPUTAR_CUOTA_PROV`,
  `PROC_BAJA_COMPROBANTES_PROV`.

**Consumidores de los SPs modificados** (`JKMT_DONDE_SE_USA`)
- `PROC_GUARDAR_SEMI_COMPPROVEEDOR`: `abm/ordenescompra` / `FORM_SCRIPTS` vía webservice
  `guardarSemiComprteProv` -- riesgo **MEDIO** (solo cambia la lógica interna, misma firma). Es el
  propio formulario del change; no hay otros consumidores.
- `PROC_SET_SEMICRECUOPROV_JK3`: `abm/imputacion_comprobantes_compras` / `BTN_GRABAR_CLICK` vía
  webservice `PROC_SET_SEMICRECUOPROV_JK3` -- riesgo **MEDIO** (misma firma; la lógica de imputación
  se mueve sin cambios a `PRV_IMPUTAR_CUOTA_PROV`). No lo llama ningún otro SP ni trigger
  (`RDB$DEPENDENCIES`).

**Dependencias nuevas a declarar en `dependencias/dependencias.json`**
- `PROC_INS_SEMI_IMPUT_NC_PROV`, `PROC_SET_SEMI_IMPUT_NC_PROV`, `PROC_LIST_SEMI_IMPUT_NC_PROV`
  (nuevos). `PROC_CARGAR_CREDITOS_CUOTAS_JK3` se usa solo dentro del SP de llenado, no desde el JS.

**Formularios relacionados (sin cambios, se verifican)**
- `imputacion_comprobantes_compras` (111161049): debe mostrar y poder desimputar lo imputado, y su
  imputación manual (vía `PROC_SET_SEMICRECUOPROV_JK3`, ahora refactorizado) debe comportarse igual
  que antes.
- `baja_comprobantes_proveedores` (1000110381): la baja de una NC imputada sigue requiriendo
  desimputar primero (`FK_CUOTAS_PROVEEDORES2` RESTRICT), igual que hoy con imputaciones manuales.
