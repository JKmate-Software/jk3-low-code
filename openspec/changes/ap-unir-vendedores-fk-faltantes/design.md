# Design

## Context

Motivación en `proposal.md`. Comparación de `UNIR_VENDEDORES` entre tepic-prod y DESARROLLO (2026-12-16):

| Bloque | Tepic | DESARROLLO |
|---|---|---|
| `OBJ_CAMPANIAS_VENDEDORES`, `USUARIOS`, `OCR_VENDEDORES`, `CONTRATOS_SS` | Reasigna | No |
| `PRE_CONTRATOS` (`COD_VENDEDOR`, `COD_VENDEDOR2`, `COD_VENDEDOR_ASESOR`, `COD_VENDEDOR_DOMICILIO`) | Reasigna | No |
| Historial en `HIST_UNION_VEND` y `HIST_TEMP_VENDEDOR` | Sí | No |
| `PERFILES_FACT_VENDEDORES` | `NOT EXISTS` | `NOT IN` (equivalente) |
| Resto de las tablas | Igual, en otro orden | Igual |
| `CALL_CENTER_LLAMADAS_ARTICULOS` | No | No |

No hay nada en DESARROLLO que falte en Tepic. Las tablas y columnas que usa la versión de Tepic existen en
DESARROLLO, salvo `OCR_VENDEDORES`, `HIST_UNION_VEND` y `HIST_TEMP_VENDEDOR`.

Estructura de esas tres en Tepic:

| Tabla | PK | FK | Otros índices | Triggers | Generador |
|---|---|---|---|---|---|
| `OCR_VENDEDORES` | `PK_OCR_VENDEDORES` (`COD_OCR`, `COD_VENDEDOR`, `TIPO_DATO`) | `OCR_VENDEDORES_X_VENDEDORES` (`COD_VENDEDOR` a `VENDEDOR`) | No | No | No |
| `HIST_UNION_VEND` | No | No | No | No | No |
| `HIST_TEMP_VENDEDOR` | No | No | No | No | No |

## Goals / Non-Goals

**Goals:**
- Que DESARROLLO y Tepic queden con el mismo SP, más la corrección.

**Non-Goals:**
- Mejorar las tablas de historial (PK, fecha, usuario): se copian como están.
- Pasar el SP al contrato `RESULTADO`/`MENSAJE_ERROR` o renombrarlo.

## Decisions

**Igualar y corregir en dos scripts (02 y 03).** El 02 deja el SP igual al de Tepic y el 03 agrega un solo `UPDATE`.
Así la diferencia de la corrección se ve sola. Alternativa descartada: un único script, que mezcla las dos cosas.

**`UPDATE` simple en `CALL_CENTER_LLAMADAS_ARTICULOS`.** En Tepic, ningún índice único de la tabla incluye
`COD_VENDEDOR` y no tiene triggers: no hace falta controlar duplicados. Va antes del bloque de
`PERFILES_FACT_VENDEDORES`, con el resto de las reasignaciones.

**Porcentajes de `HIST_TEMP_VENDEDOR` sin NOT NULL.** En Tepic, `PORCENTAJE_COMISION_EMP`,
`PORCENTAJE_COMISION_EMP_ASIS` y `PORCENTAJE_RENOVACION` usan `T_PORCENTAJE`, que es NOT NULL; allá ningún vendedor
los tiene en NULL. En DESARROLLO, 1269 de 1272 vendedores tienen alguno en NULL y el `INSERT` del SP fallaría: se
crean como `NUMERIC(9,3)`, el mismo tipo sin la restricción. Alternativa descartada: `COALESCE` en el SP, que lo
haría distinto al de Tepic.

**Nombre de la FK.** Se mantiene `OCR_VENDEDORES_X_VENDEDORES`, aunque la convención pide prefijo `FK_`, para que
coincida con Tepic.

## Risks / Trade-offs

- [La causa no se confirmó con el texto del error] -> La verificación final es la unión de 1380 con 1000255 en una base
  de Tepic.
- [DESARROLLO no tiene `FK_CALL_CENTER_VENDEDOR`, así que no reproduce el error] -> En DESARROLLO se verifica la
  reasignación; el borrado con la FK, en `tepic-test`.
- [`HIST_TEMP_VENDEDOR.EMAIL` es de 50 y `VENDEDOR.EMAIL` de DESARROLLO, de 100] -> Hoy ningún email supera 50. Si
  aparece uno, la unión falla por truncamiento.
- [`VENDEDOR.COD_EMPRESA` es texto en DESARROLLO y entero en `HIST_TEMP_VENDEDOR`] -> Hoy hay un solo valor cargado y
  es numérico. Un valor no numérico haría fallar la unión.
- [Otro vendedor puede fallar por las 34 columnas fuera de alcance] -> Aceptado por el desarrollador (arreglo mínimo).

## Migration Plan

1. DESARROLLO: 01, 02 y 03, en ese orden, con el flujo de `db-scripts/README.md`.
2. Tepic: solo hace falta el SP del 03. Las tres tablas ya existen allá, así que el 01 no se aplica.
3. Al subir la migración, las filas de las tablas (01) fallarían en una base que ya las tenga, como Tepic. Los clientes
   que no las tengan las necesitan antes que el SP.

Rollback: `rollback/03-...` vuelve a la versión de Tepic. `rollback/02-...` vuelve al SP original de DESARROLLO;
después se pueden borrar las tablas con los `DROP` del encabezado del 01.
