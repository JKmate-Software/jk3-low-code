**Tarea JKmate:** #6922 -- Rediseñar stat cards de tareas vencidas y tickets sin respuesta en panel de cumplimiento (estilo Salud del backlog)

## Why

El panel "Cumplimiento" de `abm/dashboardDetallexDesarrollador` muestra 2 de sus 3 indicadores
("Tareas vencidas hoy" y "Tickets sin respuesta hace +2 días") como stat-cards individuales con
sombra (`stat-card shadow-sm rounded-3`), mientras que `abm/dashboardDesarrollo` ya resolvió un
layout equivalente de múltiples indicadores en una sola fila sin cards — el componente "Salud del
backlog" — usando números grandes con label chico y divisores de barra vertical
(`border-end d-none d-md-block`) en vez de cards sueltas. Unificar el estilo visual del panel de
Cumplimiento con el de Salud del backlog, sin tocar los datos ni la lógica de cálculo.

## What Changes

- Quitar las clases de card (`card stat-card shadow-sm rounded-3`) de los bloques
  `data-stat-metrica="cumplimiento-tareas-vencidas"` y
  `data-stat-metrica="cumplimiento-tickets-sin-respuesta"`, migrándolos al patrón visual de "Salud
  del backlog": número grande (`fs-2 fw-bold`) + label chico, sin fondo ni sombra propia.
- Agregar un divisor `border-end d-none d-md-block` entre los 3 bloques de la fila del panel
  Cumplimiento (% cumplimiento, tareas vencidas, tickets sin respuesta), visible solo en pantallas
  MD+, apilados sin divisor en mobile.
- Mantener sin cambios los `id`/`data-stat-metrica` existentes y toda la lógica JS que ya popula
  esos valores (`PROC_GET_CUMPLIM_DASH_X_DES` no se modifica).

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `dashboard_detallex_desarrollador/vista-detalle-desarrollador`: el requisito del panel
  "Cumplimiento" deja de pedir que las 2 stat-cards usen el patrón visual de card con color
  (`COLORES_METRICA_STATCARD` / `aplicarColoresStatCardsDesdeDataAttrs()`) y pasa a pedir el patrón
  visual de "Salud del backlog" (número grande + label, sin card, con divisores verticales entre
  los 3 indicadores de la fila).

## Impact

- **Formulario afectado**: `abm/dashboardDetallexDesarrollador`
  (`JK3-ADA/Forms/170771187-dashboardDetallexDesarrollador/`), control(es) HTMLBOX del panel
  Cumplimiento en `form.html` (solo lectura — regenerado por compilación).
- **Tools MCP**: `modificar_control` (o `crear_control` si el HTMLBOX requiere contenido nuevo)
  sobre el/los control(es) del panel Cumplimiento, seguido de `compilar_y_previsualizar`.
- **Referencia de estilo**: `abm/dashboardDesarrollo`
  (`JK3-ADA/Forms/170421184-dashboardDesarrollo/`), componente `HTMLBOX_SALUD_BACKLOG` y función
  `pintarSaludBacklog()` en `eventos/170421184-FORM_SCRIPTS.js` (solo consulta, no se modifica).
- **Cambios de BD**: sin cambios de esquema — no se toca `PROC_GET_CUMPLIM_DASH_X_DES` ni ningún
  otro objeto de base.
- **Dependencias**: sin dependencias nuevas a declarar en `dependencias/dependencias.json`.
