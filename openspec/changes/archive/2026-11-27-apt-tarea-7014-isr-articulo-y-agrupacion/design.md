# Design

## Context

- Versión vigente del SP en tepic-prod: `db-scripts/PROC_CONSULTA_ISR_TEPIC/aplicados/20261127-apt-tarea-7008-isr-fecha-baja-por-contrato-01-sp.sql`
  (cambio q). El 2026-11-27, `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` = 28.974, `RDB$VALID_BLR` = 1, con
  `cambio q` y sin `cambio r`.
- Hoy el cursor principal trae `tT.NOMBRE` (tipo de propuesta) en `TIPO_CONTRATO` y `t.NOMBRE` (tipo
  de contrato) en `CATEGORIA`. En el bloque migrado, `CATEGORIA` se pisa con
  `MIG_CONTRATO.VICSFTIPOCLIENTE`. Ninguna otra parte del SP lee esas variables.
- En `TMP_ISR_INTELSIS` (carga del Excel), `TIPO_CONTRATO` es el código de artículo y `CATEGORIA` es
  `MIG_ART.CATEGORIA`, que coincide en todas las combinaciones con `AGRUPACIONES.DESCRIPCION` vía
  `SUBGRUPOS.COD_AGRUPACION`. También cubre los 10 artículos de 2026 que no están en `MIG_ART`
  (ATAU-5000, LOCAL-0141 a LOCAL-0150).
- `CONTRATOS` no guarda el artículo del contrato (`INTEL_ARTICULO` está vacío). De los 31.113
  contratos desde 2021, 1.783 tienen un comprobante con más de un artículo y 30 no tienen detalle.
- Máximos actuales: `COD_ARTICULO` 28 caracteres, `AGRUPACIONES.DESCRIPCION` 36.

## Goals / Non-Goals

**Goals:**
- `TIPO_CONTRATO` y `CATEGORIA` con el mismo dato que Intelisis, también para las ventas de 2026.

**Non-Goals:**
- Elegir un artículo puntual por contrato cuando el comprobante tiene varios (no hay vínculo directo).
- Traducir ATAU-5000 a ATAU-4820 en `TIPO_CONTRATO`: se informa el artículo de JakeMate. El cambio m
  solo hace esa traducción para buscar el CFDI.
- Cambiar `TIPO_CLIENTE` u otras columnas.

## Decisions

1. **Artículos del comprobante, concatenados.** Decisión del desarrollador (2026-11-27). Se arma con
   `LIST` sobre una tabla derivada con `SELECT DISTINCT ... ORDER BY COD_ARTICULO`, para que el
   resultado sea estable.
   - Alternativa descartada: `FIRST 1` sin orden, como `ARTICULO_CONTRATO` del bloque migrado. Da un
     resultado arbitrario en los 1.783 contratos con varios artículos.
   - Alternativa descartada: `MIG_VICSFCONTRATOD.COD_CONTRATO_JK` + `ARTICULO`. Solo existe para las
     ventas migradas.
2. **Agrupación por subgrupo.** Indicación del desarrollador: es la "agrupación del artículo a través
   del subgrupo". Sin repetir, ordenadas por el primer artículo de cada una (`MIN(COD_ARTICULO)`,
   `ORDER BY 2`), así siguen el orden de `TIPO_CONTRATO`.
   - Alternativa descartada: `MIG_ART.CATEGORIA`. No cubre los artículos creados en JakeMate.
   - Alternativa descartada: `ARTICULOS.DESCRIPCION` (lo que decía la tarea). No es lo que muestra
     Intelisis.
3. **Para todas las ventas, en un solo lugar.** El cálculo va al principio del cuerpo del cursor,
   antes del `IF (:FECHA < '01/01/2026')`. Se quitan del cursor `tT.NOMBRE` y `t.NOMBRE` (los joins
   quedan, porque filtran) y el `SELECT FIRST 1 MC.VICSFTIPOCLIENTE`.
4. **`VARCHAR(1000)` con `LEFT(LIST(...), 1000)`.** `LIST` devuelve un BLOB, así que se recorta antes
   del `CAST` para que un comprobante con muchos artículos no dé error de conversión. Con 28 caracteres
   por artículo, entran unos 30 artículos sin recorte.

## Risks / Trade-offs

- [Cambio de tipo de dos campos de salida (riesgo ALTO para el panel 913 / webservice 111741876)] ->
  verificación manual del panel y de la exportación a Excel (task 3.2).
- [Comprobantes compartidos: varios contratos de la misma factura muestran todos los artículos de la
  factura, no solo el suyo] -> es la regla acordada. Las filas con varios artículos no se comparan
  contra Intelisis, que informa una fila por artículo.
- [Rendimiento: dos consultas más por contrato] -> son por PK de `DET_COMPROBANTES`; se mide en la
  corrida completa del desarrollador (task 3.1).

## Migration Plan

1. Respaldo del SP vigente a `rollback/` (task 1.1).
2. `CREATE OR ALTER` en tepic-prod con el ok del desarrollador (task 2.1).
3. Rollback: aplicar el script de `rollback/`.
4. Subir el SP al repositorio de migraciones cuando termine la excepción de tepic-prod (≈ 2026-12-01).
