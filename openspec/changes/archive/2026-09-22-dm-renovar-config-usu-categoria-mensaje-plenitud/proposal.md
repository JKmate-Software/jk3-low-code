## Why

`PROC_RENOVAR_CONFIG_USU` hardcodea `COD_CATEGORIA_MENSAJE = 0` en las notificaciones que genera
al renovar una configuración de cuotas periódicas (`MENSAJES_CLIENTES` y `MENSAJES_USUARIOS`), sin
distinguir por proyecto. El cliente Plenitud necesita que esas notificaciones queden clasificadas
bajo su propia categoría (`201`), ya cargada en su base real, en lugar de la categoría genérica
`SISTEMA` (`0`) que usan el resto de los proyectos.

## What Changes

- `PROC_RENOVAR_CONFIG_USU` deja de hardcodear `COD_CATEGORIA_MENSAJE = 0` en los dos INSERT de
  notificación (`MENSAJES_CLIENTES` y `MENSAJES_USUARIOS`).
- El procedure consulta `PROC_EXISTE_PRECOMPILADOR('PRJ_PLENITUD')` y usa `COD_CATEGORIA_MENSAJE = 201`
  cuando ese precompilador está activo; en cualquier otro caso (o si no está activo), sigue usando
  `0`, igual que hoy.
- No se modifica ningún parámetro de entrada ni la firma del procedure — misma interfaz, solo
  cambia el valor persistido en esa columna.
- No se crea ni modifica ninguna fila de `CAT_MENSAJE`: la categoría `201` ya existe en la base
  real de Plenitud (confirmado por el desarrollador); en la base compartida de desarrollo no está
  cargada porque no es una base de un proyecto puntual.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `generacion_servicios_sociales/renovacion-cuotas-periodicas-usuario`: agrega el requirement de
  que `COD_CATEGORIA_MENSAJE` en las notificaciones de renovación (`MENSAJES_CLIENTES` y
  `MENSAJES_USUARIOS`) dependa del proyecto activo (`201` para `PRJ_PLENITUD`, `0` en cualquier
  otro caso), en lugar de ser siempre `0`.

## Impact

- **Código/formulario afectado**: ninguno directamente — no se toca ningún control, evento ni JS
  de `abm/generacion_servicios_sociales`. El único artefacto modificado es el cuerpo del stored
  procedure `PROC_RENOVAR_CONFIG_USU` en la base de datos.
- **Tools MCP para el cambio estructural**: ninguna (no hay control/columna de grilla nuevos; el
  cambio es exclusivamente SQL del procedure, no de la capa Low-Code).
- **Cambios de BD**: sí — se altera el cuerpo de `PROC_RENOVAR_CONFIG_USU` (`CREATE OR ALTER
  PROCEDURE`). Es DDL: el script se escribe en
  `db-scripts/generacion_servicios_sociales/pendientes/` y se aplica solo con confirmación
  explícita del desarrollador. No se crea ni altera ninguna tabla, y no hace falta ningún `INSERT`
  (`CAT_MENSAJE.201` ya existe en el destino real).
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — `PROC_RENOVAR_CONFIG_USU`
  ya está declarado como dependencia de `abm/generacion_servicios_sociales` desde el change que lo
  introdujo; esta modificación no cambia esa relación.
- **Impacto relevado con `JKMT_DONDE_SE_USA` sobre `PROC_RENOVAR_CONFIG_USU`** (único objeto
  modificado): un solo consumidor real, `abm/generacion_servicios_sociales` (`btnRenovacion` →
  `BTNRENOVACION_CLICK`). Riesgo **MEDIO** (cambia solo lógica interna del procedure; misma firma
  de entrada, y no tiene `RETURNS`, así que no hay columnas de salida que se vean afectadas).
