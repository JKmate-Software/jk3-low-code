## Why

En `abm/solicitudes_posibles_editar` se puede corregir la fecha de nacimiento de un integrante de una
renovación pendiente de confirmar, pero `PRE_CONFIG_CLIENTE.EDAD` no se actualiza: queda la edad que
se calculó al armar la configuración, inconsistente con la fecha nueva. La edad se usa después en la
sincronización de cuotas y en la cotización (`PROC_SYNC_PRE_CONFIG_CUOTAS`,
`PROC_COTIZAR_DESDE_CONFIG`), así que no es solo un dato visual.

## What Changes

- `PROC_SET_CLIENTE_PRECONFIG` pasa a guardar también `PRE_CONFIG_CLIENTE.EDAD`, calculada con el SP
  existente `PROC_CALC_EDAD(FECHA_NACIMIENTO, CURRENT_DATE)` (años cumplidos a la fecha actual).
- Se mantiene la firma del SP (8 parámetros de entrada, salida `RESULTADO`/`MENSAJE`): el webservice
  `PROC_SET_CLIENTE_PRECONFIG` y el JS del formulario (`guardarCliente()` en `FORM_SCRIPTS`) no cambian.
- Fuera de alcance: recalcular cuota o plan de la renovación, y corregir la `EDAD` de filas ya
  existentes (en `PRE_CONFIG_CLIENTE` la edad es histórica: es la del momento en que se armó cada
  configuración).

## Capabilities

### New Capabilities
- `solicitudes_posibles_editar/edad-integrante-renovacion`: edición de los datos del integrante de una renovación pendiente de
  confirmar (nombre, apellido, categoría y fecha de nacimiento), con la edad derivada de la fecha.

### Modified Capabilities

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/111741667-solicitudes_posibles_editar/` — sin cambios
  de estructura ni de eventos. Consumidores del SP según `JKMT_DONDE_SE_USA`:
  - `abm/solicitudes_posibles_editar` · `FORM_SCRIPTS` (riesgo MEDIO): llama al webservice
    `PROC_SET_CLIENTE_PRECONFIG`, que cambia solo su lógica interna con la misma firma. Es el único
    consumidor.
- **Tools MCP para cambios estructurales**: ninguna (`compilar_y_previsualizar` no hace falta porque
  no se toca el formulario).
- **Cambios de BD**: sin cambios de esquema. `CREATE OR ALTER` de `PROC_SET_CLIENTE_PRECONFIG` en
  `db-scripts/solicitudes_posibles_editar/pendientes/proc_set_cliente_preconfig_edad.sql`, con
  respaldo previo en `db-scripts/solicitudes_posibles_editar/rollback/`. Usa `PROC_CALC_EDAD`, que ya
  existe.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
