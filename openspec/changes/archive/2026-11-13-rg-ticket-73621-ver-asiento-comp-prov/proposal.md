**Ticket JKmate:** #73621 -- ERROR-NO MUESTRA INFORMACION DEL ASIENTO CONTABLE

## Why

En "Ver Comprobantes Proveedores" el botón "Ver Asiento" no muestra el asiento contable del
comprobante: en Desarrollo Urbano de Tepic el reporte sale en blanco (ticket #73621) y en
DESARROLLO ni siquiera llega a abrirse. El usuario no puede consultar el asiento desde la consulta de
comprobantes y tiene que ir a buscarlo a "Asientos Modulos".

Hay dos causas, una en cada capa:

1. El evento de `BTN_VER_ASIENTO` mandaba solo `COD_ASIENTO_MODULO`, y tres de los cuatro
   webservices de `reporteAsientoModulos` (encabezado, cuentas, centros de costo) esperan
   `P_COD_ASIENTO_MODULO`: con ese parámetro nulo no devuelven filas. Verificado en tepic-or-test
   con el asiento 430760 (comprobante 22834): 1 encabezado y 3 cuentas con el parámetro, 0 sin él.
2. En DESARROLLO, `PROC_GET_COMP_PROVEEDORES_FIL` (fuente de `GRILLA_COMP_PROV`) no devuelve
   `COD_ASIENTO_MODULO`, así que el botón corta en "El comprobante no tiene asiento". Tepic tiene
   una versión anterior del SP que sí lo devuelve, pero sin `TIENE_PDF`/`TIENE_XML`/
   `NRO_DOCUMENTO_SOPORTE`: publicar en Tepic la versión actual del formulario sin este arreglo
   rompería el botón.

## What Changes

- `PROC_GET_COMP_PROVEEDORES_FIL`: se agrega al final el campo de salida `COD_ASIENTO_MODULO`
  (asiento de módulo del comprobante), sin tocar parámetros ni campos existentes.
- Evento `click` de `BTN_VER_ASIENTO`: manda `P_COD_ASIENTO_MODULO` además de
  `COD_ASIENTO_MODULO` (ya editado por el desarrollador en DESARROLLO, versión 2 del evento; el
  change lo deja registrado y verificado).
- Se declara `reporteAsientoModulos` como dependencia del formulario (hoy no está linkeado).

## Capabilities

### New Capabilities
- `ver_comprobantes_proveedores/ver-asiento-contable`: desde `GRILLA_COMP_PROV`, el botón
  "Ver Asiento" abre `reporteAsientoModulos` con el asiento de módulo del comprobante seleccionado.

### Modified Capabilities
<!-- Ninguna: los demás specs del formulario no cambian de comportamiento. -->

## Impact

- **Formulario**: `JK3-ADA/Forms/1002011707-ver_comprobantes_proveedores/` (`abm/ver_comprobantes_proveedores`),
  evento `eventos/1002011707-1117411203-BTN_VER_ASIENTO_CLICK.js` (control `BTN_VER_ASIENTO`,
  1117411203). Sin cambios de controles ni columnas de grilla.
- **Tools MCP**: `linkear_reporte_formulario` (reporte `reporteAsientoModulos`, 11174104) y
  `compilar_y_previsualizar`. El evento existente se edita sobre el `.js` (ya hecho).
- **BD**: `CREATE OR ALTER PROCEDURE PROC_GET_COMP_PROVEEDORES_FIL` agregando un campo de salida
  (script en `db-scripts/ver_comprobantes_proveedores/pendientes/agregar-cod-asiento-modulo-comp-proveedores.sql`,
  respaldo previo en `rollback/`). Sin cambios de tablas.
- **Consumidores** (`JKMT_DONDE_SE_USA('PROC_GET_COMP_PROVEEDORES_FIL', NULL, NULL, NULL)`):
  - `abm/ver_comprobantes_proveedores` (riesgo BAJO): usa el SP vía
    `getComprobanteProveedorXFiltrado` en `FILTRAR`; solo se agrega un campo de resultado.
- **Dependencias a declarar**: `reporteAsientoModulos` en `dependencias/dependencias.json` (vía
  `linkear_reporte_formulario`).
- **Publicación en Tepic** (fuera de alcance, para quien publique): el formulario de DESARROLLO
  necesita junto a él la versión de `PROC_GET_COMP_PROVEEDORES_FIL` de este change y los objetos de
  archivos adjuntos que Tepic no tiene (`PROC_GET_DET_COMP_PROV_ARCHIVOS`,
  `PROC_INS_DET_COMP_PROV_ARCHIVOS`, `PROC_DEL_DET_COMP_PROV_ARCHIVOS` y sus webservices, y el
  webservice `PROC_GET_PROVEEDORES_X_CUIT`). Ver design.md.
