**Tarea JKmate:** #6570 -- Corregir filtros y agregar cierre múltiple en 100841196-cierre_comprobantes_proveedores

# Proposal

## Why

En Cierre de comprobantes de Proveedores (`100841196-cierre_comprobantes_proveedores`) los filtros
"Por tipo comprobante" y "Fecha desde/hasta" no se aplican: con "Orden de compra" y 01/02/2024 la
grilla lista 160.870 comprobantes de 2012/2014. El evento `BTNCONSULTAR_CLICK` lee IDs que no
existen (`#checkPorTipoComprobante`, `#selectTipoComprobante`, `#checkFechaDesde`,
`#checkFechaHasta`), así que esos filtros siempre viajan vacíos. Además, el usuario necesita cerrar
varios comprobantes juntos desde la grilla: hoy se cierran de a uno.

## What Changes

- `BTNCONSULTAR_CLICK` lee los IDs reales (`#checkTipoComprobante`, `#tipoComprobante`,
  `#checkDesde`, `#checkHasta`) y no consulta si una fecha está tildada pero vacía. La consulta
  pasa a una función en `FORM_SCRIPTS` para poder reutilizarla después del cierre. Si no hay
  resultados, la grilla se limpia antes de avisar.
- `GRILLA_LISTADO_COMPROBANTES_PROV` pasa a `MULTISELECCION = 1` y suma la columna
  `COD_COMPROBANTE_PROVEEDOR`, oculta y como clave primaria.
- "Cerrar comprobante" (`CONTROL_FORM_100842789_CLICK`) cierra todas las filas tildadas en una
  sola operación:
  - Pide confirmación con la cantidad de comprobantes y rechaza más de 4000 filas.
  - Carga las claves con `PROC_LLENAR_TABLA_TEMP_FILTRO`, que ya existe.
  - Cierra con el SP nuevo `PROC_CERRAR_COMP_PROV_FILTRO`, que informa cuántos comprobantes
    cerró y cuántos omitió.
  - Al terminar, vuelve a ejecutar la consulta.
- "Ver detalle" (`BTNVERDETALLE_CLICK`):
  - Sin filas tildadas: muestra una alerta y no sigue.
  - Con una fila: muestra el detalle, como hasta ahora.
  - Con más de una: no muestra el detalle y avisa con una alerta que se debe seleccionar un solo
    comprobante.
- Los errores de los webservices se muestran con `BSAlert`; hoy solo quedan en `console.log`.

## Capabilities

### New Capabilities
- `cierre_comprobantes_proveedores/filtros-consulta-comprobantes-pendientes`: cómo los filtros de
  proveedor, número, tipo de comprobante y rango de fechas restringen el listado de comprobantes
  pendientes de cierre.
- `cierre_comprobantes_proveedores/seleccion-multiple-cierre-comprobantes`: selección de varios
  comprobantes en la grilla, cierre en lote de los seleccionados y regla de "Ver detalle" según la
  cantidad de filas seleccionadas.

### Modified Capabilities
- Ninguna (el formulario no tiene specs previas).

## Impact

- **Formulario:** `JK3-ADA/Forms/100841196-cierre_comprobantes_proveedores/`.
  - Eventos existentes que se editan: `eventos/100841196-100842784-BTNCONSULTAR_CLICK.js`,
    `eventos/100841196-100842787-BTNVERDETALLE_CLICK.js`,
    `eventos/100841196-100842789-CONTROL_FORM_100842789_CLICK.js` y
    `eventos/100841196-FORM_SCRIPTS.js`.
  - Control: `GRILLA_LISTADO_COMPROBANTES_PROV` (100842785).
- **Tools MCP:**
  - Estructura: `modificar_control` (MULTISELECCION de la grilla) y `agregar_columna_grilla`
    (columna `COD_COMPROBANTE_PROVEEDOR`), seguidas de `compilar_y_previsualizar`.
  - Webservices: `crear_webservice_desde_procedure` para `PROC_CERRAR_COMP_PROV_FILTRO` y
    `linkear_webservice_formulario` para los existentes.
- **Base de datos:** un SP nuevo, `PROC_CERRAR_COMP_PROV_FILTRO`, en
  `db-scripts/cierre_comprobantes_proveedores/pendientes/PROC_CERRAR_COMP_PROV_FILTRO.sql`. Sin
  cambios de esquema.
  - No se modifican `PROC_GET_COMP_PROV_PENDIENTES`, `PROC_CERRAR_COMPROBANTE_PROV` ni
    `PROC_LLENAR_TABLA_TEMP_FILTRO`. Como solo se crean objetos nuevos, no aplica el análisis de
    consumidores con `JKMT_DONDE_SE_USA`.
  - `TABLA_TEMPORAL_FILTRO` es compartida con cerca de 392 SPs. Se escribe solo con un `FILTRO`
    nuevo del generador y el SP nuevo borra sus propias filas.
- **Dependencias a declarar** en `dependencias/dependencias.json`: `PROC_CERRAR_COMP_PROV_FILTRO`
  (nuevo), `PROC_LLENAR_TABLA_TEMP_FILTRO`, `getCompProvPendientes` y `getDetalleCompProveedor`
  (ya usados y no declarados). Se linkean previa tabla y confirmación del desarrollador.
  `cerrarComprobanteProv` deja de usarse en el formulario y no se linkea.
