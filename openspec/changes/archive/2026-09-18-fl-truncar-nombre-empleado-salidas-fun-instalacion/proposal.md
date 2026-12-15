**Tarea JKmate:** #6059 -- Truncar nombre de empleado en salidasFunerariaInstalacion a primer apellido + primer nombre

## Why

En el listado de `abm/salidasFunerariaInstalacion` la columna vehículo/empleado usa el nombre
completo del empleado (`EMPLEADOS.APELLIDO_NOMBRE`), lo que produce textos muy largos como
"DELGADO GONZALEZ CRISTHIAN NICOLAS" y dificulta la lectura del listado. Se pide acortarlo a
primer apellido + primer nombre.

## What Changes

- El procedure `PROC_GET_SALIDAS_FUN_DIA_INST` deja de usar `EMP.APELLIDO_NOMBRE` completo para
  armar la columna vehículo/empleado y en su lugar arma el nombre con solo la primera palabra de
  `EMP.APELLIDO` seguida de la primera palabra de `EMP.NOMBRE`.
- Se mantiene el fallback `'Sin empleado'` cuando el operador no tiene empleado asociado.
- Un empleado con apellido o nombre de una sola palabra sigue mostrándose igual que antes (no hay
  espacio que recortar).

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `salidas_funeraria_instalacion/listado-salidas-por-instalacion`: la resolución del nombre de
  empleado dentro de la columna vehículo/empleado pasa de "apellido y nombre completos" a "primer
  apellido + primer nombre".

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/1125813954-salidasFunerariaInstalacion` (sin
  cambios de control/grilla — la columna vehículo/empleado ya existe, solo cambia el contenido que
  arma el procedure).
- **Tools MCP:** ninguna — no hay cambio estructural de formulario, controles ni columnas de
  grilla.
- **Cambios de BD:** modificación del stored procedure `PROC_GET_SALIDAS_FUN_DIA_INST` (tabla
  `EMPLEADOS`, campos `NOMBRE`/`APELLIDO`, vía el join `EMP` en la subquery de
  `VEHICULO_EMPLEADO`). El script se deja en
  `db-scripts/salidasFunerariaInstalacion/pendientes/` para confirmación explícita del
  desarrollador antes de aplicarlo.
- **Dependencias nuevas:** ninguna.
- **Consumidores de `PROC_GET_SALIDAS_FUN_DIA_INST`** (vía `JKMT_DONDE_SE_USA`): un único
  consumidor, `abm/salidasFunerariaInstalacion` (evento `FORM_SCRIPTS`) — el propio formulario ya
  contemplado en el alcance. Riesgo **MEDIO** (cambia solo lógica interna del procedure; misma
  firma de parámetros y mismas columnas de salida).
