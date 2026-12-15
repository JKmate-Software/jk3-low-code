**Tarea JKmate:** #6824 -- ABM Articulos: historial de precios de compra en navegación y columna Nro. comprobante

# Proposal

## Why

En ABM Artículos (`abm/articulos`) la grilla "Historial Precios Compras" (`selgrid_historial`) solo se
llena cuando el usuario entra en edición, así que para consultar los últimos precios de compra hay que
abrir el registro en modo edición sin necesidad. Además la grilla no muestra el comprobante de cada
compra, y el SP que la alimenta tiene dos defectos: no filtra por artículo (devuelve las últimas 10
compras de cualquier artículo) y, como el evento no envía `FECHA_DESDE`, con `NULL` no devuelve filas.

## What Changes

- `selgrid_historial` se carga al posicionarse en un registro en navegación (`ABMForm.estado` "1"),
  igual que en edición ("3"); en alta ("2") queda vacía.
- Nueva columna "Nro. Comprobante" (`NRO_COMPROBANTE`) en `selgrid_historial`, entre Proveedor y
  Fecha compra.
- `PROC_GET_HISTORIAL_COMPRAS_ART`:
  - devuelve el nuevo campo de salida `NRO_COMPROBANTE` (de `COMPROBANTES_PROVEEDORES`);
  - filtra por el artículo recibido (`:COD_ARTICULO`), corrigiendo la comparación sin `:` que hoy
    compara la columna consigo misma;
  - con `FECHA_DESDE` `NULL` no aplica límite de fecha (sigue trayendo las 10 compras más recientes).
  - Firma de entrada sin cambios.

## Capabilities

### New Capabilities

- `articulos/historial-precios-compras`: contenido y momento de carga de la grilla "Historial Precios
  Compras" del ABM Artículos.

### Modified Capabilities

(ninguna)

## Impact

- **Formulario**: `JK3-ADA/Forms/1111111731-articulos/`
  - `eventos/1111111731-FORM_ONLOADRECORD.js` (evento existente, edición del `.js`): la carga de
    `selgrid_historial` pasa a una función `cargarHistorialPreciosCompras()` invocada en estados "1" y
    "3".
  - `eventos/1111111731-FORM_SCRIPTS.js` (evento existente): nueva función
    `cargarHistorialPreciosCompras()`.
- **Tools MCP (estructura)**: `agregar_columna_grilla` (columna `NRO_COMPROBANTE` en la grilla
  `100012995`), `modificar_columna_grilla` (reordenar `POSICION` de Fecha compra y Precio compra $),
  `compilar_y_previsualizar`.
- **BD**: `CREATE OR ALTER` de `PROC_GET_HISTORIAL_COMPRAS_ART` →
  `db-scripts/articulos/pendientes/PROC_GET_HISTORIAL_COMPRAS_ART.sql`, con respaldo previo en
  `db-scripts/articulos/rollback/PROC_GET_HISTORIAL_COMPRAS_ART-rollback.sql`. Sin cambios de esquema
  de tablas.
- **Consumidores (`JKMT_DONDE_SE_USA`)**:
  - `abm/articulos` (riesgo MEDIO): único consumidor del webservice `getHistorialComprasArt`
    (`FORM_ONLOADRECORD`), que llama a `PROC_GET_HISTORIAL_COMPRAS_ART`; cambia la lógica interna
    (filtro por artículo y `FECHA_DESDE` nula) y se agrega un campo de salida.
- **Dependencias**: ninguna nueva; `getHistorialComprasArt` ya está en `dependencias/dependencias.json`.
  El webservice no cambia (mismo SQL y parámetros).
