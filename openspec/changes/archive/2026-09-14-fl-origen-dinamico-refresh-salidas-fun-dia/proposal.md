**Tarea JKmate:** #6000 -- Origen dinámico (localidad/sala) y refresh 1 min en salidasFuneraria

## Why

En el dashboard de salidas del día (`1125813951-salidasFuneraria`), la columna Origen hoy muestra
el nombre de la **sucursal** dueña de la sala del servicio, no el nombre de la sala en sí -- y
cuando la sala es "DOMICILIO PARTICULAR" ese dato no tiene sentido para quien mira el TV, porque
no identifica una localidad. Además, el auto-refresh del dashboard cada 5 minutos deja información
desactualizada por más tiempo del que el operador necesita para reaccionar a una salida próxima.

## What Changes

- `PROC_GET_SALIDAS_FUN_DIA` (branch "Cierre") deja de resolver `ORIGEN` contra `SUCURSALES.NOMBRE`
  y pasa a resolverlo así:
  - Si `SALAS_SEPELIO.NOMBRE` de la sala del servicio es `'DOMICILIO PARTICULAR'`: `ORIGEN` es el
    nombre de la localidad (`LOCALIDADES.NOMBRE`) resuelta vía
    `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP`.
  - En cualquier otro caso: `ORIGEN` es el nombre de la sala de sepelio (`SALAS_SEPELIO.NOMBRE`).
- El auto-refresh periódico del dashboard (`eventos/1125813951-FORM_SCRIPTS.js`, lógica de
  `sfCargarSalidas`) pasa de 5 a 1 minuto.

## Capabilities

### New Capabilities
- `salidas_funeraria/origen-domicilio-particular-listado-dia`: cómo se resuelve el campo Origen del
  listado (sala de sepelio vs. localidad cuando la sala es domicilio particular).

### Modified Capabilities
- `salidas_funeraria/listado-salidas-dia-agrupado-responsive`: agrega el requirement de intervalo de
  auto-refresh (pasa de 5 a 1 minuto).

## Impact

- **Formulario/código**: `JK3-ADA/Forms/1125813951-salidasFuneraria/eventos/1125813951-FORM_SCRIPTS.js`
  (constante/valor del `setInterval` de `sfCargarSalidas`).
- **Tools MCP para el cambio estructural**: ninguna -- el cambio de intervalo es una edición directa
  del `.js` de un evento ya existente (permitido por `CLAUDE.md`); no hay controles/columnas de
  grilla nuevos.
- **Cambios de BD**: sí -- `PROC_GET_SALIDAS_FUN_DIA` (subquery de `ORIGEN` en el branch "Cierre").
  El script correspondiente va a `db-scripts/salidas_funeraria/pendientes/` (ver tasks.md), pendiente
  de confirmación explícita del desarrollador antes de aplicarse.
- **Dependencias nuevas**: ninguna -- `LOCALIDADES` y `SERVICIO_SEPELIO.COD_LOCALIDAD_SALA_SEP` ya
  son accesibles desde el mismo procedure, no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`.
- **Consumidores de `PROC_GET_SALIDAS_FUN_DIA`** (`JKMT_DONDE_SE_USA`): el único consumidor es
  `abm/salidasFuneraria` (`FORM_SCRIPTS`, el mismo formulario ya alcanzado por este change) --
  riesgo MEDIO (cambia solo la lógica interna del subquery de `ORIGEN`, la firma de parámetros y
  campos de salida del SP no cambia). No hay otros formularios/webservices/reportes que consuman
  este procedure.
