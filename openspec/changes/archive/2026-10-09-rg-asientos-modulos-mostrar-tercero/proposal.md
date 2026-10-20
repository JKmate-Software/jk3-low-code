**Tarea JKmate:** #6251 -- Asientos módulos: mostrar proveedor/CUIT o cliente/Nro. Documento (solo lectura)
**Ticket JKmate:** #74703 -- Asientos de compras sin nombre del Proveedor

## Why

Al abrir un asiento de módulo en `abm/asientos_modulos` (directo o desde la modal "Ver Asiento" de
`generadorAsientosCompras` y `administradorAsientosVentas`) no se ve a quién corresponde el asiento: el
reclamo del ticket #74703 (Campos de Paz). El tercero no se guarda en `ASIENTOS_MODULOS`; hay que
resolverlo desde el comprobante de origen.

## What Changes

- Nuevo SP liviano `PROC_GET_TERCERO_X_ASIENTO_MOD` que, dado un `COD_ASIENTO`, devuelve una fila con
  `TIPO_TERCERO` ('Proveedor'/'Cliente'), `TERCERO` y `DOCUMENTO` resueltos desde
  `COMPROBANTES_PROVEEDORES`→`PROVEEDORES` o `COMPROBANTES`→`CLIENTES`, con contrato
  `RESULTADO`/`MENSAJE_ERROR`.
- Nuevo webservice `PROC_GET_TERCERO_X_ASIENTO_MOD` sobre ese SP, linkeado al formulario.
- Dos controles TEXT nuevos, sin `CAMPO` y deshabilitados, en el panel "Detalle del asiento modulo"
  (`CONTROL_FORM_10084194`): nombre del tercero y documento, con títulos dinámicos
  ("Proveedor"/"CUIT/NIT" o "Cliente"/"Nro. Documento").
- `FORM_ONLOADRECORD` consulta el webservice y muestra/oculta esos controles; sin tercero o en alta
  nueva quedan ocultos. Guardado del ABM sin cambios.

Se descartó reusar `PROC_GET_ASIENTOS_MODULOS` (SP del reporte, pesado, una fila por línea de asiento) y
ampliar `PROC_GET_TERCER_X_ASIMOD` (lo usa `PROC_IMPORTAR_ASIENTOS_CONTAB`, pasaje a contabilidad).

## Capabilities

### New Capabilities
- `asientos_modulos/tercero-asiento-modulo`: visualización de solo lectura del tercero (proveedor o
  cliente) y su documento al abrir un asiento de módulo.

### Modified Capabilities
<!-- ninguna -->

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/1111111530-asientos_modulos/` — evento existente
  `eventos/1111111530-FORM_ONLOADRECORD.js` (edición directa del `.js`), función nueva en
  `eventos/1111111530-FORM_SCRIPTS.js`. Indirectamente lo ven las modales "Ver Asiento" de
  `1002011603-generadorAsientosCompras` y `1002011618-administradorAsientosVentas` (sin cambios en ellos).
- **Tools MCP:** `crear_control` ×2 (TEXT dentro de `CONTROL_FORM_10084194`),
  `crear_webservice_desde_procedure` (crea y linkea), `compilar_y_previsualizar`.
- **BD:** objeto nuevo `PROC_GET_TERCERO_X_ASIENTO_MOD` —
  `db-scripts/asientos_modulos/pendientes/PROC_GET_TERCERO_X_ASIENTO_MOD.sql`. Sin cambios de esquema en
  tablas; no se modifica ningún SP existente (no aplica `JKMT_DONDE_SE_USA`).
- **Dependencias nuevas en `dependencias.json`:** webservice `PROC_GET_TERCERO_X_ASIENTO_MOD`.
