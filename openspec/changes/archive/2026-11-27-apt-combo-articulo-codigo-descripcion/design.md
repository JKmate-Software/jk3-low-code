# Design

## Context

`selArticulo` (1708697) es un SELECT AJAX con `DATASET` `SELECT * FROM PROC_GET_ARTICULOS`,
`CAMPO_CLAVE_DATASET` `COD_ARTICULO` y `CAMPO_DESC_DATASET` `DESCRIPCION`. `PROC_GET_ARTICULOS` no tiene
parámetros, devuelve 54 columnas de `ARTICULOS` ordenadas por `DESCRIPCION` y es genérico (lo usan otros
formularios). Algunas descripciones tienen espacios al inicio (`' GEL SARRIT'`).

## Goals / Non-Goals

**Goals:** cambiar solo el texto visible y la búsqueda del combo.

**Non-Goals:** tocar `PROC_GET_ARTICULOS`, filtrar artículos (p. ej. dados de baja) o cambiar los eventos.

## Decisions

1. **Armar el texto en el `DATASET` del control**, no en un SP nuevo (decisión del desarrollador):
   ```sql
   SELECT COD_ARTICULO, TRIM(COD_ARTICULO) || ' - ' || TRIM(DESCRIPCION) AS COD_DESCRIPCION
   FROM PROC_GET_ARTICULOS
   ORDER BY DESCRIPCION
   ```
   con `CAMPO_DESC_DATASET` = `COD_DESCRIPCION`. Los datos siguen saliendo del SP (BD-01/CTRL-01 de
   `docs/convenciones/preferencias-formularios.md`); la concatenación es solo de presentación.
   Alternativas descartadas: modificar `PROC_GET_ARTICULOS` (afecta a otros formularios) o crear
   `PROC_GET_ARTICULOS_COD_DESC` (script de BD por un cambio de presentación).
2. **Una sola llamada a `modificar_control`** con `DATASET`, `CAMPO_CLAVE_DATASET` y
   `CAMPO_DESC_DATASET` juntos: se graban en una sola llamada interna (EVT-04).
3. `TRIM` en los dos campos para no arrastrar los espacios iniciales de la descripción.
4. `ORDER BY DESCRIPCION` explícito: se conserva el orden actual sin depender del orden de salida del SP.

## Risks / Trade-offs

- [El buscador del SELECT AJAX filtra sobre `CAMPO_DESC_DATASET`] → es lo que permite buscar por código;
  se verifica en la vista previa escribiendo un código.
- [Una `DESCRIPCION` nula dejaría el texto nulo] → en DESARROLLO ninguno de los 38.944 artículos tiene
  `DESCRIPCION` nula (consulta del 2026-11-27), así que no se agrega `COALESCE`.
