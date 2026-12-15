**Tarea JKmate:** #6879 -- Rediseñar panel de cumplimiento en dashboardDetallexDesarrollador

## Why

El panel "Cumplimiento" del formulario `abm/dashboardDetallexDesarrollador` tiene un selector de
periodo que no cumple ninguna función (no recalcula nada) y usa barras de progreso para dos
métricas de conteo/alerta ("tareas vencidas hoy" y "tickets sin respuesta hace +2 días") que no
representan un avance hacia un objetivo, lo que las hace semánticamente incorrectas. El mismo
formulario ya resolvió este mismo problema en el panel "Tickets donde es responsable" con un patrón
de stat-card centralizado — conviene reutilizarlo acá en vez de mantener dos formas distintas de
mostrar el mismo tipo de dato dentro del mismo formulario.

## What Changes

- Quitar el `SELECT` de rango ("1 semana" / "30 días" / "1 año" / "todo") del panel "Cumplimiento".
- Aumentar el padding interno del panel "Cumplimiento" para que su contenido no quede pegado a los
  bordes.
- Reemplazar la barra de progreso de "tareas pendientes con fecha de compromiso vencida" por una
  stat-card, con el mismo patrón visual/markup que las stat-cards del panel "Tickets donde es
  responsable" (`data-stat-metrica` + `COLORES_METRICA_STATCARD` /
  `aplicarColoresStatCardsDesdeDataAttrs()`).
- Reemplazar la barra de progreso de "tickets donde el desarrollador es responsable, el cliente
  espera respuesta, y pasaron más de 2 días sin responder" por una stat-card, con el mismo
  mecanismo de color.
- La estadística de "% de tareas cumplidas a tiempo" (con detalle "X de Y tareas") no cambia de
  presentación — sigue fuera de alcance de este rediseño (no es una barra de progreso hoy).

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `dashboard_detallex_desarrollador/vista-detalle-desarrollador`: el Requirement "Panel
  'Cumplimiento'" cambia — ya no incluye el `SELECT` de rango, y dos de sus tres estadísticas pasan
  de barra de progreso a stat-card con color vía `COLORES_METRICA_STATCARD`.

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/abm-dashboardDetallexDesarrollador/` (ruta completa a
  confirmar contra el checkout montado de este desarrollador; el identificador de formulario es
  `abm/dashboardDetallexDesarrollador`).
- **Tools MCP:** `modificar_control` / `eliminar_control` sobre el panel "Cumplimiento" para quitar
  el `SELECT` de rango y sus stat-cards nuevas; `compilar_y_previsualizar` tras la tanda de
  cambios estructurales. El JS de evento asociado al panel (si existe) se ajusta directamente en
  `eventos/` solo si ya existe un evento para ese control.
- **Cambios de BD:** sin cambios de esquema — este change es puramente de presentación visual, no
  toca ningún stored procedure ni fuente de datos.
- **Dependencias nuevas:** ninguna — el mecanismo `COLORES_METRICA_STATCARD` /
  `aplicarColoresStatCardsDesdeDataAttrs()` ya está declarado y en uso en este mismo formulario
  (panel "Tickets donde es responsable"), proveniente de la plantilla "Portal de Tickets".
