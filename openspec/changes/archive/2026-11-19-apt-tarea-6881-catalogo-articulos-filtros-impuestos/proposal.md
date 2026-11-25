**Tarea JKmate:** #6881 -- Ajustar catalogos_articulos: filtros por agrupación/subgrupo, impuestos de venta, jerarquía de cuentas y exportador por convención

# Proposal

## Why

El catálogo de artículos (`abm/catalogos_articulos`, 111741531) exporta siempre todos los artículos, sin
datos de impuestos y con las cuentas como `CODIGO_DESCRIPCION`, que no muestra su ubicación en el plan. Además
arma el Excel en el navegador con `XLSX`, en lugar de usar `WebapiJKMT.exportar`, la función que pide la
convención.

## What Changes

- Filtros opcionales por agrupación y subgrupo (SELECT AJAX en cascada). Sin filtro se exporta todo.
- Checkbox "Omitir parcelas" (desmarcado por defecto): marcado, quita del listado los artículos que figuran en
  `PARCELA.COD_ARTICULO`.
- `PROC_DATOS_ARTICULOS` recibe `P_COD_AGRUPACION`, `P_COD_SUBGRUPO` y `P_OMITIR_PARCELAS` (nulos = sin
  filtro). Sin `DEFAULT`: el backend completa con null los parámetros del webservice que no se informan.
- Tres columnas nuevas al final de la salida: `CONDICION_IMPUESTO` (`ARTICULOS.CONDICION_IMPUESTO_VENTA`),
  `IMPUESTOS_COMPRAS` e `IMPUESTOS_VENTAS` (las alícuotas de compra y de venta de los tipos de impuesto de
  `ARTICULOS_TIPOS_ALICUOTAS`, cada una concatenada en su columna, una fila por artículo).
- Pantalla de cargando (spinner) mientras se genera la descarga del Excel.
- Las columnas `COD_CUENTA_VENTA_*` / `COD_CUENTA_COMPRA*` pasan a mostrar `CUENTAS.JERARQUIA_DESCRIPCION` en
  vez de `CODIGO_DESCRIPCION` (mismo nombre de columna, cambia el contenido).
- El botón Exportar a Excel usa `WebapiJKMT.exportar` con los filtros y maneja `callbackError`; se retira
  `generateAsExcel` (comentado, no borrado).
- Fuera de alcance: botón Imprimir. El control `btnImprimir` (111748987) no está activo en el formulario (queda
  solo su `.js`); no se crea. El reporte `reporteCatalogoArticulos` comparte el webservice y recibe las columnas
  nuevas, pero no se modifica.

## Capabilities

### New Capabilities
- `catalogos_articulos/exportacion-catalogo`: exportación a Excel del catálogo de artículos con filtros por
  agrupación/subgrupo, datos de impuestos de venta y jerarquía de cuentas.

### Modified Capabilities
_Ninguna._

## Impact

- **Formulario**: `JK3-ADA/Forms/111741531-catalogos_articulos/` — eventos
  `111741531-111748988-BTNEXPORTAREXCEL_CLICK.js` y `111741531-FORM_SCRIPTS.js`.
- **Tools MCP (estructura)**: `crear_control` (2 SELECT AJAX, `COD_TIPO_CONTROL` 17, y el INPUT CHECK
  `chkOmitirParcelas`, tipo 2), `crear_evento_control`
  (`onSelectItem` de la agrupación, solo si el tipo lo admite en `esquema-eventos.json`), `modificar_webservice`
  + `agregar_parametro_webservice` sobre `PROC_DATOS_ARTICULOS` (111741267), `linkear_webservice_formulario`,
  `compilar_y_previsualizar`.
- **BD**:
  - Nuevo `PRV_GET_TIPOS_IMP_ARTICULO` →
    `db-scripts/catalogos_articulos/pendientes/01-prv-get-tipos-imp-articulo.sql`.
  - Modificado `PROC_DATOS_ARTICULOS` → `db-scripts/catalogos_articulos/pendientes/02-proc-datos-articulos.sql`
    (rollback previo en `db-scripts/catalogos_articulos/rollback/`).
  - Sin cambios de esquema de tablas. Tablas nuevas leídas: `PARCELA` (`COD_ARTICULO`, indexada),
    `ARTICULOS_TIPOS_ALICUOTAS`, `TIPOS_ALICUOTAS`, `ALICUOTAS`.
  - Ningún SP, trigger ni vista depende de `PROC_DATOS_ARTICULOS` (`RDB$DEPENDENCIES`), así que quitar la
    llamada sin parámetros no rompe código de base.
- **Dependencias a declarar** en `dependencias/dependencias.json`: webservice `PROC_DATOS_ARTICULOS` (hoy el
  archivo está vacío aunque el evento ya lo usa) y los datasets de los combos (`PROC_GET_AGRUPACIONES`,
  `PROC_GET_SUBGRUPO_X_AGRUPACION`).
- **Consumidores de `PROC_DATOS_ARTICULOS`** (`JKMT_DONDE_SE_USA`; cambio = parámetros de entrada nuevos +
  contenido de columnas de cuenta + columnas nuevas → riesgo **ALTO** por tabla):
  - `abm/catalogos_articulos` (riesgo ALTO): `BTNEXPORTAREXCEL_CLICK` vía webservice `PROC_DATOS_ARTICULOS`.
    Es el formulario del change.
  - Reporte `reporteCatalogoArticulos` (11174144) (riesgo ALTO por tabla, BAJO en la práctica): usa el
    webservice `PROC_DATOS_ARTICULOS` como dataset, pero está vacío (sin contenido que se rompa); el backend le
    completa con null los parámetros nuevos.
  - `abm/ordenescompra` (riesgo ALTO, probable falso positivo): `CONTROL_FORM_111748358_CLICKBUSCAR` figura
    con el webservice `PROC_DATOS_ARTICULOS`, pero ese evento llama a `PROC_DATOS_ARTICULOS_RET`, que contiene
    el nombre (búsqueda `CONTAINING`). Se verifica en tasks.
