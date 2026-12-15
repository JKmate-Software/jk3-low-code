Tarea JKmate #7192

## Why

En `abm/dashboardDesarrollo` las 3 tarjetas del resumen de hoy ("Tickets Cerrados Hoy", "Tareas
Cerradas Hoy", "Tickets Creados Hoy") usan la misma lógica de color/dirección de flecha
(`pintarVariacionStat()` en `eventos/170421184-FORM_SCRIPTS.js`, líneas 29-40): diferencia >= 0 es
siempre "mejora" (verde, flecha arriba). Eso es incorrecto para "Tickets Creados Hoy" (crear más
que ayer es peor, no mejor) y no contempla el caso de igualdad, que hoy cae en la rama de "mejora" y
muestra una flecha verde hacia arriba en vez de un símbolo neutro.

## What Changes

- `pintarVariacionStat()` recibe un parámetro que indica si "hoy > ayer" es mejora o empeora para
  esa tarjeta puntual (`true` para Tickets Cerrados Hoy y Tareas Cerradas Hoy, `false` para Tickets
  Creados Hoy).
- Se agrega el caso `diferencia === 0`: símbolo "=" en vez de una flecha, sin clase de color
  success/danger.
- Se agrega la variante de color rojo (`text-danger`), hoy inexistente (solo hay
  `text-success`/`text-secondary`).
- `pintarResumenHoy()` pasa el parámetro correcto en cada una de las 3 llamadas.

## Capabilities

### New Capabilities
- `dashboard_desarrollo/variacion-tarjetas-resumen-hoy`: color y dirección de la flecha de
  variación ("X vs. ayer") de cada una de las 3 tarjetas del resumen de hoy, según si "hoy > ayer"
  es una mejora o un empeoramiento para esa tarjeta puntual, con el caso de igualdad mostrado como
  "=" sin flecha.

### Modified Capabilities
(ninguna: no se encontró ningún requirement existente en
`dashboard_desarrollo/dashboard-estadisticas-equipo` que describa la lógica de color/dirección de
`HTMLBOX_STATS_HOY` en detalle -- ese spec solo dice que el bloque "no cambia de contenido o
comportamiento" a nivel de layout, lo cual sigue siendo cierto: este change no toca layout ni los
valores mostrados, solo corrige el color/dirección del ícono de variación)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421184-dashboardDesarrollo/eventos/170421184-FORM_SCRIPTS.js`
  (funciones `pintarVariacionStat()` y `pintarResumenHoy()`).
- **Tools MCP**: ninguna -- es edición directa del `.js` de un evento ya existente
  (`FORM_SCRIPTS` del formulario `abm/dashboardDesarrollo`, codProceso `170421184`), según la regla
  de "Escritura sobre el VFS" de `CLAUDE.md`. Sí corresponde correr `compilar_y_previsualizar`
  después del cambio.
- **Cambios de BD**: sin cambios de esquema. No se toca `PROC_GET_DASH_DES_RESUMEN` ni los demás
  stored procedures del dashboard -- el fix es solo en el pintado client-side.
- **Dependencias nuevas**: ninguna.
