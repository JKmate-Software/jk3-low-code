# Design

## Context

- `FORM_ONLOADRECORD` llama a `getHistorialComprasArt` (COD 10001472,
  `SELECT * FROM PROC_GET_HISTORIAL_COMPRAS_ART(@COD_ARTICULO, @FECHA_DESDE)`) solo en estado "3", sin
  enviar `FECHA_DESDE`. En el mismo evento, `GRILLA_HIST_COMPRAS` (`wsGetUltimasComprasArticulos`) ya se
  carga en "1" y "3" con el mismo `COD_ARTICULO`.
- Estados de `ABMForm` en este formulario: "1" navegación, "2" alta, "3" edición.
- En `PROC_GET_HISTORIAL_COMPRAS_ART`, `WHERE D.COD_ARTICULO = COD_ARTICULO` resuelve
  `COD_ARTICULO` a la columna, no al parámetro: verificado en DESARROLLO, un código inexistente con
  `FECHA_DESDE` `2000-01-01` devuelve 10 filas. Con `FECHA_DESDE` `NULL`, `C.FECHA >= NULL` es
  desconocido y no devuelve filas.
- `COMPROBANTES_PROVEEDORES.NRO_COMPROBANTE` es dominio `T_COMPROBANTE`, `CHAR(15)`.
- La columna 0 de `selgrid_historial` es la de selección (`_SEL_`); el evento la oculta con
  `DataTable().columns(0).visible(false)`, lo que no se ve afectado por la columna nueva.

## Goals / Non-Goals

**Goals:** ver el historial sin entrar en edición, con el número de comprobante, y datos correctos del
artículo.

**Non-Goals:** cambiar `GRILLA_HIST_COMPRAS` ni `wsGetUltimasComprasArticulos`; enviar un
`FECHA_DESDE` desde el formulario; cambiar el límite de 10 compras; mostrar `LETRA` u otros datos del
comprobante.

## Decisions

- **`FECHA_DESDE` NULL = sin límite, resuelto en el SP** (`:FECHA_DESDE IS NULL OR C.FECHA >=
  :FECHA_DESDE`). Alternativa descartada: mandar una fecha fija desde el JS; dejaría un filtro arbitrario
  en el cliente y el SP seguiría roto para otros llamadores.
- **Firma del SP**: se mantienen los parámetros `COD_ARTICULO`/`FECHA_DESDE` sin prefijo `P_` (renombrar
  rompería el webservice: riesgo ALTO por nada). `NRO_COMPROBANTE` se agrega al final de `RETURNS` como
  `VARCHAR(15)` con `TRIM` (texto corto según convención; el `CHAR` dejaría espacios a la derecha en la
  grilla). No aplica el contrato `RESULTADO`/`MENSAJE_ERROR`: es un SP de consulta que devuelve filas a
  un webservice `DATASET_SQL`. Se agrega el encabezado de comentario obligatorio.
- **Webservice sin cambios**: `SELECT *` ya expone el campo nuevo.
- **JS**: la llamada se mueve a `cargarHistorialPreciosCompras()` en `FORM_SCRIPTS` (los eventos solo
  llaman funciones), con `let` en el loop (hoy `i` es implícita) y `BSAlert` en el error.
  `FORM_ONLOADRECORD` la invoca en "1" y "3" y en "2" llama a
  `FuncionesGrillas.limpiarGrilla('selgrid_historial')`. El bloque viejo se comenta con fecha, no se
  borra.
- **Formato del precio** (decidido en la implementación, a pedido del desarrollador): la columna
  Precio compra $ (`CONTROL_GRID_100012995_3`) lleva `CLASE` `jk_Numero` y el JS deja de formatear
  `PRECIO` con `formatearValor` (preferencias EVT-01 / GRID-02: el separador decimal lo resuelve la clase
  según el cliente).
- **Columna**: `agregar_columna_grilla` con `POSICION` 2; `modificar_columna_grilla` pasa Fecha compra
  a 3 y Precio compra $ a 4. Mismo patrón de propiedades que las existentes (`EDITABLE` 0, `GRABAR` 1).

## Risks / Trade-offs

- [Usuarios acostumbrados a ver compras en artículos sin compras propias (las de otros artículos)] →
  es el bug que se corrige; ahora la grilla puede quedar vacía.
- [Una llamada extra a la BD al navegar cada registro] → `FIRST 10` sobre el índice de
  `DET_COMPROBANTES_PROVEEDORES.COD_ARTICULO`; `GRILLA_HIST_COMPRAS` ya hace lo mismo en navegación.
- [Se aplica `CREATE OR ALTER` sobre un SP existente] → respaldo previo en
  `db-scripts/articulos/rollback/`.

## Migration Plan

Aplicar el SP en DESARROLLO (flujo `db-scripts/`, confirmación del programador en `jkmate-apply`),
luego columna y eventos, compilar. Rollback: aplicar `rollback/PROC_GET_HISTORIAL_COMPRAS_ART-rollback.sql`
(la grilla toleraría la columna sin datos).
