**Tarea JKmate:** #6589 -- Columna Nro. Documento Soporte en Ver Comprobantes Proveedores

## Why

En `abm/ver_comprobantes_proveedores` (1002011707), el usuario de Plenitud tiene que entrar al
detalle de cada comprobante de proveedor para ver su número de documento soporte
(`COMPROBANTES_PROVEEDORES.NRO_DOCUMENTO_SOPORTE`). Mostrarlo en la grilla del listado
(`GRILLA_COMP_PROV`) le permite identificarlo de un vistazo.

## What Changes

- `GRILLA_COMP_PROV` suma una columna de solo lectura **"Nro. Documento Soporte"** (campo
  `NRO_DOCUMENTO_SOPORTE`), ubicada inmediatamente después de "Nro. Comprobante". Las columnas
  siguientes se corren una posición.
- `PROC_GET_COMP_PROVEEDORES_FIL` (SP detrás del webservice `getComprobanteProveedorXFiltrado`)
  agrega `NRO_DOCUMENTO_SOPORTE INTEGER` a su salida. Los comprobantes sin el dato devuelven `NULL`
  y la grilla muestra la celda vacía.
- El script parte de la versión del SP registrada en
  `db-scripts/ver_comprobantes_proveedores/aplicados/20260915-agregar-tiene-pdf-xml-comp-proveedores.sql`
  (change archivado `2026-09-16-ap-optimizar-carga-grilla-comprobantes-proveedores`), no de la que
  hoy está en DESARROLLO, que quedó desfasada: no devuelve `TIENE_PDF`/`TIENE_XML`, que
  `FILTRAR_CLICK` ya usa. En DESARROLLO, aplicar el script también restituye los botones
  "Ver PDF"/"Ver XML" de la grilla (ver design.md).
- Sin cambios en filtros, en la carga/edición del dato ni en el JS del formulario.

## Capabilities

### New Capabilities
- `ver_comprobantes_proveedores/columna-nro-documento-soporte`: el listado de comprobantes de
  proveedores muestra el número de documento soporte de cada comprobante.

### Modified Capabilities
(ninguna: `busqueda-cuit-proveedor` y `carga-optimizada-adjuntos-grilla` no cambian sus requisitos)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1002011707-ver_comprobantes_proveedores/`, grilla
  `GRILLA_COMP_PROV` (control 100203798). Sin cambios en `eventos/`: `FILTRAR_CLICK`
  (`eventos/1002011707-100203817-FILTRAR_CLICK.js`) ya pasa el resultado completo del webservice a
  `FuncionesGrillas.llenarGrillaConPost`, que pinta cada columna por su `CAMPO` y convierte
  `null` en celda vacía.
- **Tools MCP para el cambio estructural**: `agregar_columna_grilla` (columna nueva),
  `modificar_columna_grilla` (reubicar `POSICION`/`ORDEN` de las columnas siguientes, si la
  primera no lo hace sola), `compilar_y_previsualizar`.
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_GET_COMP_PROVEEDORES_FIL`. Agrega
  `NRO_DOCUMENTO_SOPORTE` al final de `RETURNS`. Script en
  `db-scripts/ver_comprobantes_proveedores/pendientes/agregar-nro-documento-soporte-comp-proveedores.sql`,
  con rollback previo en `db-scripts/ver_comprobantes_proveedores/rollback/`. Sin cambios de esquema
  de tablas: `NRO_DOCUMENTO_SOPORTE` ya existe en `COMPROBANTES_PROVEEDORES` (`INTEGER`, nullable).
  El webservice `getComprobanteProveedorXFiltrado` (`SELECT * FROM PROC_GET_COMP_PROVEEDORES_FIL(...)`)
  no cambia.
- **Consumidores (`JKMT_DONDE_SE_USA`)**:
  - `abm/ver_comprobantes_proveedores` / `FILTRAR_CLICK` (control `FILTRAR`), **riesgo BAJO**: usa
    `getComprobanteProveedorXFiltrado` → `PROC_GET_COMP_PROVEEDORES_FIL`, que solo gana campos de
    salida. Es el único consumidor del SP y del webservice. En DESARROLLO, el script además suma
    `TIPO_COMPROBANTE`/`TIENE_PDF`/`TIENE_XML`, amplía `RAZON_SOCIAL` a `VARCHAR(100)` y cambia el
    join de permisos al de la versión de `aplicados/`. Todo es aditivo o un ensanche, sin quitar ni
    renombrar nada.
- **Dependencias nuevas a declarar**: ninguna (`getComprobanteProveedorXFiltrado` ya está en
  `dependencias/dependencias.json`).
