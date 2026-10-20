**Tarea JKmate:** #6009 -- Implementar formulario abm/salidasFunerariaInstalacion (clon de salidasFuneraria, instalacion en vez de destino final)

## Why

El desarrollador pidió un ajuste sobre `abm/salidasFunerariaInstalacion` (change `fl-salidas-funeraria-instalacion`, ya archivado) antes de darlo por definitivo: la columna "Origen" no aporta información porque los servicios de instalación siempre salen del mismo lugar, y la columna "instalación" (destino) necesita la misma regla de resolución de "domicilio particular" que ya tiene `abm/salidasFuneraria` para su columna Origen.

## What Changes

- Quitar la columna "Origen" del listado: del `HTMLBOX` (label de encabezado "Origen — Instalación" pasa a solo "Instalación", grid de 5 a 4 columnas, deja de pintarse `.sf-origen`/`.sf-flecha`), del evento `SCRIPTS` (`sfPintarFilas` deja de usar `ORIGEN`), y del stored procedure `PROC_GET_SALIDAS_FUN_DIA_INST` (se quita `ORIGEN` de `RETURNS` y de la subquery que lo calculaba en ambos branches).
- Aplicar a la columna "instalación" (`DESTINO`) la misma regla de domicilio particular que ya usa `PROC_GET_SALIDAS_FUN_DIA` para `ORIGEN` (ver `openspec/specs/salidas_funeraria/origen-domicilio-particular-listado-dia/spec.md`): la condición WHEN es la misma (si `SALAS_SEPELIO.NOMBRE` vía `S.COD_SALA` es `'DOMICILIO PARTICULAR'`), reutilizada tal cual — no una condición nueva sobre `COD_ENTIDAD_RET_INSTAL`. Cuando se cumple, `DESTINO` pasa a resolver `LOCALIDADES.NOMBRE` vía `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP` (la misma columna de localidad que usa la regla de origen — no existe un `COD_LOCALIDAD_RET_INSTAL` dedicado, confirmado con el desarrollador). Caso contrario, `DESTINO` sigue resolviendo `ENTIDADES.NOMBRE` vía `COD_ENTIDAD_RET_INSTAL` como hasta ahora.

## Capabilities

### Modified Capabilities
- `salidas_funeraria_instalacion/listado-salidas-por-instalacion`: el requirement de listado deja de incluir la columna Origen y cambia la resolución de `DESTINO` para el caso de domicilio particular.

## Impact

- **Formulario afectado**: `abm/salidasFunerariaInstalacion` (`JK3-ADA/Forms/1125813954-salidasFunerariaInstalacion/`).
- **Tools MCP para el cambio estructural**: `modificar_control` (HTMLBOX `CONTROL_FORM_11258217`, propiedad `TEXTO`), edición directa de `eventos/1125813954-FORM_SCRIPTS.js` (evento `SCRIPTS` ya existente — se puede editar el `.js` directo en vez de recrear el evento), `compilar_y_previsualizar`.
- **Cambios de BD**: nueva versión de `PROC_GET_SALIDAS_FUN_DIA_INST` (`CREATE OR ALTER`) — script en `db-scripts/salidasFunerariaInstalacion/pendientes/`, no se ejecuta directo. No modifica `PROC_GET_SALIDAS_FUN_DIA` ni ningún objeto de `abm/salidasFuneraria`.
- **Dependencias nuevas a declarar**: ninguna — el webservice `PROC_GET_SALIDAS_FUN_DIA_INST` ya está linkeado y declarado en `dependencias/dependencias.json`, solo cambia su cuerpo.
- **Testing**: actualizar `playwright/specs/salidas_funeraria_instalacion.spec.js` (quitar cualquier expectativa sobre Origen, agregar cobertura de la regla domicilio particular → localidad en Destino).
- **Consumidores de `PROC_GET_SALIDAS_FUN_DIA_INST`** (verificado con `JKMT_DONDE_SE_USA('PROC_GET_SALIDAS_FUN_DIA_INST', NULL, NULL, NULL)`): un solo consumidor, `abm/salidasFunerariaInstalacion` (el propio webservice y su evento `FORM_SCRIPTS`) — riesgo ALTO por clasificación (se quita un campo de resultado, `ORIGEN`), pero sin impacto real porque el único consumidor es el mismo formulario que se actualiza en este change (tasks 2.1/2.2 lo dejan coherente con el nuevo `RETURNS`).
