# articulos/historial-precios-compras Specification

## Purpose

Define cuándo se carga y qué muestra la grilla "Historial Precios Compras" (`selgrid_historial`) del
ABM Artículos (`abm/articulos`), para consultar las últimas compras de un artículo con su comprobante.

## Requirements

### Requirement: Carga del historial al posicionarse en un registro
`FORM_ONLOADRECORD` SHALL llenar `selgrid_historial` con el webservice `getHistorialComprasArt` cuando
`ABMForm.estado` es "1" (navegación) o "3" (edición), usando como `COD_ARTICULO` la concatenación de
`prefijo_codigo` y `COD_ARTICULO`. En alta ("2") la grilla SHALL quedar vacía.

#### Scenario: Navegar un artículo con compras
- **WHEN** el usuario se posiciona en un artículo con compras a proveedores, sin entrar en edición (`ABMForm.estado` "1")
- **THEN** `selgrid_historial` muestra sus compras sin necesidad de pasar a edición

#### Scenario: Editar un artículo con compras
- **WHEN** el usuario entra en edición de un artículo con compras (`ABMForm.estado` "3")
- **THEN** `selgrid_historial` muestra las mismas compras que en navegación

#### Scenario: Alta de artículo
- **WHEN** el usuario inicia el alta de un artículo (`ABMForm.estado` "2") después de haber navegado otro
- **THEN** `selgrid_historial` queda vacía y no muestra compras del artículo anterior

#### Scenario: Error del webservice
- **WHEN** `getHistorialComprasArt` falla
- **THEN** el formulario muestra el error con `BSAlert`

### Requirement: Compras del artículo, más recientes primero
`PROC_GET_HISTORIAL_COMPRAS_ART` SHALL devolver solo las compras (`DET_COMPROBANTES_PROVEEDORES`) del
artículo recibido en `COD_ARTICULO`, como máximo 10, ordenadas por `COMPROBANTES_PROVEEDORES.FECHA`
descendente. Con `FECHA_DESDE` informado SHALL excluir las anteriores a esa fecha; con `FECHA_DESDE`
`NULL` SHALL no aplicar límite de fecha.

#### Scenario: Artículo sin compras
- **WHEN** se invoca `PROC_GET_HISTORIAL_COMPRAS_ART` con un `COD_ARTICULO` sin compras
- **THEN** no devuelve filas (no muestra compras de otros artículos)

#### Scenario: Sin fecha desde
- **WHEN** se invoca con `COD_ARTICULO` de un artículo con más de 10 compras y `FECHA_DESDE` `NULL`
- **THEN** devuelve sus 10 compras más recientes, todas de ese artículo

#### Scenario: Con fecha desde
- **WHEN** se invoca con `FECHA_DESDE` informada
- **THEN** solo devuelve compras con `FECHA` mayor o igual a esa fecha

### Requirement: Columna Nro. Comprobante
`selgrid_historial` SHALL mostrar la columna "Nro. Comprobante" con el `NRO_COMPROBANTE` del
comprobante de proveedor de cada compra, en el orden Proveedor, Nro. Comprobante, Fecha compra,
Precio compra $.

#### Scenario: Comprobante visible
- **WHEN** `selgrid_historial` se llena con compras del artículo
- **THEN** cada fila muestra en "Nro. Comprobante" el `NRO_COMPROBANTE` de `COMPROBANTES_PROVEEDORES` de esa compra
