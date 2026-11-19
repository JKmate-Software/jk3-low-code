## Why

`PROC_ADD_CREMACION_ROVIEDO` llama a `PROC_GET_ADIC_IND_DISP` con `PCOD_PLAN_SERVICIO = NULL`. Con NULL, el filtro de
`PROC_GET_ADIC_IND_DISP` sobre `PLAN_SERV_SOC_PLAN_ADIC` no excluye nada y el SP inserta, para cada integrante de la
cotización, adicionales que el plan del titular ya incluye. Pasando el plan del titular, esos adicionales quedan afuera.

## What Changes

- `PROC_ADD_CREMACION_ROVIEDO` obtiene el `COD_PLAN_SERVICIO` del titular de la cotización reutilizando
  `PROC_GET_DATOS_TIT(:COD_CONFIGURACION)` y lo pasa como segundo parámetro (`PCOD_PLAN_SERVICIO`) a
  `PROC_GET_ADIC_IND_DISP`, en lugar de `NULL`.
- Si la cotización no tiene titular (o no tiene plan), el valor queda en `NULL` y el comportamiento es el actual.
- Se mantiene la lógica vigente de insertar todos los adicionales disponibles (no solo cremación) para cada cliente
  de `CONFIG_CUOTA_PER_CLI_TEMP`, confirmada como correcta por el desarrollador.
- La firma de `PROC_ADD_CREMACION_ROVIEDO` (entrada `COD_CONFIGURACION`, salida `RESULTADO`/`MENSAJE`) no cambia.

Fuera de alcance (decisión del desarrollador):
- `RESULTADO` de `PROC_INSERT_ADIC` pisado con `RESULTADO = 0` al final del SP.
- `crm_paso2` pasando `cod_producto` como `PCOD_PLAN_SERVICIO`.
- Cualquier cambio en `PROC_GET_ADIC_IND_DISP` o `PROC_GET_DATOS_TIT`.

## Capabilities

### New Capabilities
- `crm_cotizacion_productos/adicionales-segun-plan-titular`: alta automática de adicionales individuales en la
  cotización (`PROC_ADD_CREMACION_ROVIEDO`) excluyendo los que el plan del titular ya incluye.

### Modified Capabilities
<!-- ninguna -->

## Impact

- **Código/formulario afectado**: ninguno en el JS ni en la estructura. El formulario `abm/crm_cotizacion_productos`
  consume el webservice `PROC_ADD_CREMACION_ROVIEDO` (`FORM_SCRIPTS`); no se toca.
- **Tools MCP para cambio estructural**: ninguna (sin controles, grillas ni eventos).
- **Cambios de BD**: sin cambios de esquema. `CREATE OR ALTER PROCEDURE PROC_ADD_CREMACION_ROVIEDO` en
  `db-scripts/crm_cotizacion_productos/pendientes/proc-add-cremacion-roviedo-plan-titular.sql`, con respaldo en
  `db-scripts/crm_cotizacion_productos/rollback/proc-add-cremacion-roviedo-plan-titular-rollback.sql`.
- **Consumidores (`JKMT_DONDE_SE_USA` sobre `PROC_ADD_CREMACION_ROVIEDO`)**:
  - `abm/crm_cotizacion_productos` (riesgo MEDIO): llama al webservice `PROC_ADD_CREMACION_ROVIEDO` desde
    `FORM_SCRIPTS`; cambia solo la lógica interna, misma firma.
- **Dependencias nuevas en dependencias.json**: ninguna (`PROC_GET_DATOS_TIT` se llama desde el SP, no desde el
  formulario).
