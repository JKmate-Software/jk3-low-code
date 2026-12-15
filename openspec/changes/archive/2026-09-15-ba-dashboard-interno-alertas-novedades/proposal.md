**Tarea JKmate:** #5972 -- Analizar mejoras al dashboard interno de tickets (dashboardTicketsInterno)

## Why

El dashboard interno de tickets (`dashboardTicketsInterno`) tiene hoy una sección ("Alertas
operativas") completamente simulada con datos fijos en el JS, sin ningún respaldo real de base de
datos, lo que la vuelve inútil como herramienta operativa. En paralelo, la sección "Próximas
acciones" (una grilla de tickets con filtros por badge) fue evaluada en la tarea de análisis previa
(#5972) y se definió que no aporta valor suficiente para mantenerla. Además, el dashboard interno no
muestra ninguna novedad/comunicado, a diferencia del portal de clientes (`dashboardTicketsCliente`),
que ya tiene un carrusel de novedades funcionando con artículos publicados para audiencia cliente.

## What Changes

- **BREAKING** (comportamiento visible): se elimina la sección "Próximas acciones" (badges de
  filtro + grilla de tickets) del dashboard interno.
- Se reemplazan las 3 alertas operativas hoy hardcodeadas por datos reales calculados en base de
  datos: comentarios sin responder en tickets abiertos, tareas de desarrollador pendientes de
  cierre, y tickets resueltos (`FINALIZADO`) hoy. Se descarta el 4to tipo de alerta del mock actual
  ("deploy programado"), que no tiene fuente de datos y queda fuera de alcance. (La noción de
  "pendiente de confirmación del cliente" para la 3ra alerta, mencionada en el análisis inicial, se
  descartó durante la implementación al verificar que no existe tal columna en el esquema real —
  confirmado con el desarrollador, ver `design.md` Decisión 1.)
- Se agrega una sección nueva "Novedades" al dashboard interno, mostrando artículos publicados para
  audiencia administrador (`I_AUDIENCIA = 1`), reutilizando el mecanismo de carrusel que ya existe en
  `dashboardTicketsCliente` (que usa `I_AUDIENCIA = 0`).

## Capabilities

### New Capabilities
- `dashboardTicketsInterno/remocion-proximas-acciones`: el dashboard interno deja de mostrar la
  sección "Próximas acciones" (badges de filtro + grilla de tickets).
- `dashboardTicketsInterno/alertas-operativas-reales`: las alertas operativas del dashboard interno
  se calculan a partir de datos reales de tickets y tareas de desarrollador, no de un mock estático.
- `dashboardTicketsInterno/novedades-audiencia-administrador`: el dashboard interno muestra un
  carrusel de novedades/artículos publicados para audiencia administrador.

### Modified Capabilities
(ninguna -- no existe hoy ningún capability documentado en `openspec/specs/` para
`dashboardTicketsInterno`; las tres áreas de este change son capabilities nuevas.)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/170421174-dashboardTicketsInterno/` (completo).
- **Tools MCP de estructura**:
  - `eliminar_control` sobre `CONTROL_FORM_17042120` (contenedor "Proximas acciones", incluye sus
    hijos `CONTROL_FORM_17042334` y `GRID_TICKETS`).
  - `crear_control` para el nuevo contenedor HTMLBOX de "Novedades" (análogo a
    `CONTROL_FORM_1704231` de `dashboardTicketsCliente`).
  - `compilar_y_previsualizar` después de la tanda de cambios de estructura.
- **Eventos JS** (`eventos/` de `dashboardTicketsInterno`, edición directa de archivo por ser código
  de eventos ya existentes):
  - `170421174-FORM_ONLOAD.js`: quitar `cargarTickets();` y el mock `alertasOperativasMock`;
    agregar la llamada a `HD_GET_TODOS_ARTICULOS` con `I_AUDIENCIA: 1` y las llamadas a los SPs
    nuevos de alertas operativas.
  - `170421174-FORM_SCRIPTS.js`: quitar `cargarTickets(filtros)` y el listener
    `filtros:changed`; agregar (adaptada de `dashboardTicketsCliente`) la función
    `carrouselNovedades(novedades)`.
- **Cambios de BD**: sí. 1 o más stored procedures nuevos (`PROC_GET_...`, ver `design.md` para el
  agrupamiento exacto) para calcular las 3 alertas operativas -- sin DDL de tablas nuevas, se
  consultan tablas ya existentes (`RECLAMOS`, `DET_RECLAMOS_CLIENTES`, `MENSAJES_CLIENTES`,
  `ESTADOS_RECLAMOS`, `RESULTADOS_RECLAMOS`, `ASIGNACION_JK3`). El script se escribe en
  `db-scripts/dashboardTicketsInterno/pendientes/` y espera confirmación explícita del desarrollador
  antes de ejecutarse (ver `CLAUDE.md`, sección "Seguridad de datos").
- **Dependencias nuevas a declarar** en
  `JK3-ADA/Forms/170421174-dashboardTicketsInterno/dependencias/dependencias.json`:
  - Webservice `HD_GET_TODOS_ARTICULOS` (ya existe, usado hoy solo por `dashboardTicketsCliente`;
    hay que linkearlo también a `dashboardTicketsInterno`, con confirmación explícita previa).
  - Webservice(s) nuevo(s) para las alertas operativas, una vez creado el SP correspondiente.
- **Dependencia que queda sin uso**: el webservice `PROC_GET_TICKETS_ADMIN_PORTAL` deja de invocarse
  desde este formulario tras eliminar "Próximas acciones" -- evaluar en `tasks.md` si corresponde
  deslinkearlo del formulario (no se borra el webservice en sí, puede seguir usándose desde otro
  formulario).
- **Fuera de alcance**: no se crea ningún ABM para administrar `ARTICULOS_HELPDESK` /
  `ARTICULOS_HELPDESK_VERSIONES` -- este change solo consume artículos ya publicados con audiencia
  administrador; no existe hoy ningún ABM de este tipo entre los formularios montados en esta
  instancia (relevado, ver `design.md`).
