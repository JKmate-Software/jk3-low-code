**Tarea JKmate:** #5985 -- Filtrar servicios anulados en listado de salidas del dia (salidasFuneraria)

## Why

El listado de salidas del día del formulario `1125813951-salidasFuneraria` muestra servicios de
`SERVICIO_SEPELIO` que están anulados (`ANULADO = 1`). `PROC_GET_SALIDAS_FUN_DIA` no filtra por ese
campo en ninguna de sus dos ramas del `UNION`, así que un servicio anulado sigue apareciendo en el
dashboard como si fuera una salida real, confundiendo al operador que lo mira.

## What Changes

- Agregar el filtro `S.ANULADO = 0` al `WHERE` de la rama "Cierre" (salidas retiradas desde sala) de
  `PROC_GET_SALIDAS_FUN_DIA`.
- Agregar el mismo filtro al `WHERE` de la rama "Sin coordinación" de `PROC_GET_SALIDAS_FUN_DIA`.

## Capabilities

### New Capabilities
- `salidas_funeraria/exclusion-servicios-anulados-listado-dia`: `PROC_GET_SALIDAS_FUN_DIA` excluye de
  ambas ramas del listado de salidas del día todo `SERVICIO_SEPELIO` marcado como anulado.

### Modified Capabilities
(ninguna -- no cambia el criterio de `TIPO_SALIDA` ni el orden/layout ya cubiertos por
`salidas_funeraria/categoria-salida-destino-final` y `salidas_funeraria/listado-salidas-dia-agrupado-responsive`,
solo se agrega una condición adicional de exclusión)

## Impact

- **Código/formulario afectado**: stored procedure `PROC_GET_SALIDAS_FUN_DIA` (Firebird). No se toca
  ningún control, evento ni JS del formulario `1125813951-salidasFuneraria` -- el listado ya consume
  el resultado del SP tal cual viene.
- **Tools MCP**: ninguna (no es un cambio estructural de formulario, es un cambio de SP).
- **Cambios de BD**: sí -- modificación del `WHERE` de ambas ramas del `UNION` en
  `PROC_GET_SALIDAS_FUN_DIA` (`ALTER PROCEDURE`). Se escribe como script en
  `db-scripts/salidas_funeraria/pendientes/` y requiere confirmación explícita del desarrollador antes
  de ejecutarse.
- **Dependencias**: sin cambios en `dependencias/dependencias.json` (el SP ya está linkeado al
  formulario).
- **Consumidores existentes** (`JKMT_DONDE_SE_USA('PROC_GET_SALIDAS_FUN_DIA', NULL, NULL, NULL)`):
  único consumidor encontrado es `abm/salidasFuneraria` (`FORM_SCRIPTS`), el propio formulario de
  este change -- riesgo MEDIO (mismos parámetros de entrada y mismas columnas de salida, solo cambia
  la lógica interna del `WHERE`).
