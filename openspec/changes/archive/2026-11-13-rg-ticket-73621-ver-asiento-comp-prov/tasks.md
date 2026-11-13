## 1. Base de datos

- [x] 1.1 Extraer el DDL vivo de `PROC_GET_COMP_PROVEEDORES_FIL` en DESARROLLO con `extract_ddl` de
  `jk3-DESARROLLO` (envuelto en `SET TERM`) a
  `db-scripts/ver_comprobantes_proveedores/rollback/agregar-cod-asiento-modulo-comp-proveedores-rollback.sql`;
  verificar que el respaldo tiene los 16 campos de salida actuales (hasta `NRO_DOCUMENTO_SOPORTE`).
- [x] 1.2 Aplicar `db-scripts/ver_comprobantes_proveedores/pendientes/agregar-cod-asiento-modulo-comp-proveedores.sql`
  en DESARROLLO (flujo de confirmación de `jkmate-apply`); verificar que
  `RDB$PROCEDURE_PARAMETERS` de `PROC_GET_COMP_PROVEEDORES_FIL` lista `COD_ASIENTO_MODULO` como
  salida y que
  `SELECT COD_COMPROBANTE_PROVEEDOR, COD_ASIENTO_MODULO, TIENE_PDF, NRO_DOCUMENTO_SOPORTE FROM PROC_GET_COMP_PROVEEDORES_FIL(<usuario>, ...)`
  devuelve el asiento para un comprobante con fila en `ASIENTOS_MODULOS`, `NULL` para uno sin
  asiento y una sola fila para uno de los 3 comprobantes con dos asientos.

## 2. Formulario `abm/ver_comprobantes_proveedores` (1002011707)

- [x] 2.1 Releer en frío `eventos/1002011707-1117411203-BTN_VER_ASIENTO_CLICK.js` (versión 2,
  editada por el desarrollador) y confirmar que manda `P_COD_ASIENTO_MODULO` y
  `COD_ASIENTO_MODULO`, conserva los avisos de "sin selección" y "sin asiento" y no envía
  parámetros que no estén registrados en los webservices de `reporteAsientoModulos`. Si hace falta
  tocarlo, editar el `.js` con el código completo (no `crear_evento_control`).
- [x] 2.2 Mostrar al desarrollador la tabla de la dependencia a linkear (`reporteAsientoModulos`,
  11174104, usado en `BTN_VER_ASIENTO`) y, con su ok, linkearla con `linkear_reporte_formulario`;
  verificar que aparece en `dependencias/dependencias.json`.
- [x] 2.3 `compilar_y_previsualizar` del formulario 1002011707, esperar `exitoso: true` y verificar
  en frío que `form.json`/`form.html` siguen teniendo `BTN_VER_ASIENTO` y `GRILLA_COMP_PROV`.

## 3. Verificación

- [x] 3.1 En DESARROLLO, filtrar con `FILTRAR` un rango con comprobantes con y sin asiento de
  módulo, pulsar `BTN_VER_ASIENTO` sobre uno con asiento y comprobar que `reporteAsientoModulos`
  muestra encabezado y cuentas; sobre uno sin asiento, que aparece "El comprobante no tiene
  asiento"; y que `VER_PDF`/`VER_XML` y "Nro. Documento Soporte" se ven igual que antes.

## Testing automatizado (Playwright)

- `ver_comprobantes_proveedores` ya está en `playwright/formularios.json`: el smoke genérico lo
  cubre (`npm test -- -g "ver_comprobantes_proveedores"`). No hay spec propio que escribir.

## Testing con Claude in Chrome

- Reproducir el caso del ticket en DESARROLLO (task 3.1): filtro por fecha, selección de un
  comprobante con asiento y "Ver Asiento", revisando en la pestaña Red que la llamada al reporte
  lleve `P_COD_ASIENTO_MODULO`.

## Verificación manual

- Contenido del reporte Stimulsoft (encabezado y cuentas visibles, no en blanco): confirmación del
  desarrollador con captura.
