# Proposal

## Why

El cliente (TEPIC) usa el Reporte de Bonificaciones (`PROC_LISTADO_BONIFICA_CONTABLES`) para contabilizar
las notas de crédito por bonificación, cancelación y devolución. Hoy cada fila trae el artículo (`CONCEPTO`)
pero no su subgrupo de la ficha de artículos, y lo necesitan para clasificar las NC contablemente (en
particular, identificar cuáles van a cuentas de uso inmediato).

Además, el SP de DESARROLLO no es el que corre en producción (tepic-prod): prod tiene 27 salidas
(`TIPO_NC`, `PLAZO`, `RECIBO`, `FECHA_TIMBRADO`, `COD_CONTRATO`…) y dos bloques; DESARROLLO tiene 23
salidas y un bloque de `CUOTAS_PERIODICAS` que prod ya no tiene. Para trabajar en DESARROLLO primero hay
que alinearlo con producción.

## What Changes

- Traer a DESARROLLO la versión vigente de `PROC_LISTADO_BONIFICA_CONTABLES` en tepic-prod (sin cambios
  funcionales), respaldando antes la versión actual de DESARROLLO.
- Agregar la salida `SUBGRUPO` (`SUBGRUPOS.DESCRIPCION` vía `ARTICULOS.COD_SUBGRUPO`) en cada fila de
  artículo del reporte, en los dos bloques del SP:
  - Bloque 1 (cuotas con `DESCUENTO <> 0`, NC de bonificación/pronto pago): ambas ramas (`Nota de crédito`
    y resto).
  - Bloque 2 (NC de imputación de créditos inactivos: cancelación/devolución).
- Fuera de alcance: el número de la factura ligada a la NC (pendiente de consulta con el cliente: en el
  bloque 1 una NC puede abarcar más de una factura y hay que definir si se muestra la factura madre o la
  hija `H-`). Irá en un change aparte.

## Capabilities

### New Capabilities
- `proc_listado_bonifica_contables/reporte-bonificaciones-detalle-articulo`: contenido de cada fila de
  artículo del Reporte de Bonificaciones (por ahora, el subgrupo del artículo).

### Modified Capabilities
_(ninguna)_

## Impact

- **Código / formulario**: ningún formulario ni reporte JK3. `JKMT_DONDE_SE_USA('PROC_LISTADO_BONIFICA_CONTABLES')`
  no devuelve consumidores ni en DESARROLLO ni en tepic-prod, y `listar_reportes` con filtro "bonifica" no
  encuentra reportes web. El reporte se ejecuta desde fuera de JK3 (a confirmar desde dónde, ver
  design.md): el consumidor solo ve una columna nueva al final.
- **Riesgo por tipo de cambio**: agregar un campo de resultado → BAJO. La alineación con prod en
  DESARROLLO cambia la firma respecto de lo que había en DESARROLLO (quita salidas de la versión vieja),
  pero eso refleja lo que ya corre en producción; sin consumidores detectados.
- **Tools MCP**: ninguna de estructura (no hay formulario). Lectura del fuente de prod con
  `firebird-clientes` (`base: tepic-prod`); aplicación en DESARROLLO con `firebird-desarrollo`.
- **BD**: sin cambios de esquema (tablas). Se modifica el procedure:
  - `db-scripts/PROC_LISTADO_BONIFICA_CONTABLES/rollback/apt-bonificaciones-01-sync-prod-rollback.sql` y `...-02-subgrupo-rollback.sql`
  - `db-scripts/PROC_LISTADO_BONIFICA_CONTABLES/pendientes/apt-bonificaciones-01-sync-prod.sql`
  - `db-scripts/PROC_LISTADO_BONIFICA_CONTABLES/pendientes/apt-bonificaciones-02-subgrupo.sql`
- **Dependencias nuevas (dependencias.json)**: ninguna.
