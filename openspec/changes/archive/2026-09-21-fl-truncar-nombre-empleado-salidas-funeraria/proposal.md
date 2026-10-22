**Tarea JKmate:** #6058 -- Truncar nombre de empleado en salidas funeraria a primer apellido + primer nombre

## Why

En el listado de salidas funeraria del día (`abm/salidasFuneraria`, rama "Traslado Destino Final"),
la columna `VEHICULO_EMPLEADO` muestra el nombre completo del empleado
(`EMPLEADOS.APELLIDO_NOMBRE`), lo que produce textos muy largos como
"DELGADO GONZALEZ CRISTHIAN NICOLAS" que no entran cómodamente en la columna del tablero.

Este mismo truncamiento (primer apellido + primer nombre) ya se aplicó el 2026-09-18 a
`PROC_GET_SALIDAS_FUN_DIA_INST` (formulario `abm/salidasFunerariaInstalacion`, change archivado
`2026-09-18-fl-truncar-nombre-empleado-salidas-fun-instalacion`) — ese procedure ya no usa
`APELLIDO_NOMBRE` para el empleado. El único procedure que falta alinear es
`PROC_GET_SALIDAS_FUN_DIA` (destino final), que sigue usando el campo compuesto completo.

## What Changes

- En la subquery que arma `VEHICULO_EMPLEADO` dentro del branch `'Cierre'` de
  `PROC_GET_SALIDAS_FUN_DIA`, reemplazar `EMP.APELLIDO_NOMBRE` por una expresión que arme
  "primera palabra de `EMPLEADOS.APELLIDO`" + "primera palabra de `EMPLEADOS.NOMBRE`" (misma
  expresión ya usada en `PROC_GET_SALIDAS_FUN_DIA_INST`), manteniendo el fallback
  `'Sin empleado'` cuando no hay empleado asociado.
- No se toca `PROC_GET_SALIDAS_FUN_DIA_INST` (ya truncado) ni `NOMBRE_EXTINTO`/`EXTINTOS.APELLIDO_NOMBRE`.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `salidas_funeraria/vehiculo-empleado-filtrado-por-operacion-destino-final`: el nombre del empleado
  dentro de `VEHICULO_EMPLEADO` pasa a mostrarse truncado (primer apellido + primer nombre) en vez
  del `APELLIDO_NOMBRE` completo.

## Impact

- **Código/formulario afectado**: `abm/salidasFuneraria` (`JK3-ADA/Forms/1125813951-salidasFuneraria/`)
  no cambia de estructura ni JS — el cambio es puramente de stored procedure.
- **Tools MCP**: ninguna (no hay cambio estructural de controles/eventos del formulario).
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_GET_SALIDAS_FUN_DIA` — script a escribir en
  `db-scripts/salidas_funeraria/pendientes/` y aplicar solo con confirmación explícita del
  desarrollador (ver tasks.md).
- **Dependencias nuevas**: ninguna — `PROC_GET_SALIDAS_FUN_DIA` ya está linkeado como webservice del
  formulario.
- **Consumidores existentes** (`JKMT_DONDE_SE_USA('PROC_GET_SALIDAS_FUN_DIA', NULL, NULL, NULL)`):
  - `abm/salidasFuneraria` (`FORM_SCRIPTS`), riesgo **MEDIO**: único consumidor real — el cambio es
    solo de lógica interna de `VEHICULO_EMPLEADO`, mismos parámetros y columnas de salida.
  - Las dos coincidencias que además menciona `abm/salidasFunerariaInstalacion` son falso positivo de
    la búsqueda `CONTAINING`: `PROC_GET_SALIDAS_FUN_DIA` es substring literal de
    `PROC_GET_SALIDAS_FUN_DIA_INST`, que es el procedure que ese formulario realmente usa (y que este
    change no toca).
