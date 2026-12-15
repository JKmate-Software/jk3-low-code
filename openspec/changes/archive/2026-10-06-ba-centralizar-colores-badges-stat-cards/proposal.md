**Tarea JKmate:** #6223 — Centralizar colores y estilos de badges y stat-cards

## Why

Los colores y estilos de badges (prioridad, estado, tipo, etc.) y de stat-cards/htmlbox se
definen hoy a mano en cada plantilla de `abm/`, hardcodeados por formulario. Cambiar un color
implica tocar múltiples archivos, hay riesgo real de que un mismo estado/prioridad se vea con
colores distintos según la pantalla, y las stat-cards en particular ya muestran inconsistencias
de formato entre sí y respecto de los badges. Centralizar esta definición en un único lugar
resuelve eso y deja la base lista para un rediseño de colores posterior (fuera de alcance de este
change).

## What Changes

- Relevamiento completo (grep global sobre `abm/`, no solo los formularios ya listados) de todos
  los badges y stat-cards en uso, con el formulario donde aparece cada uno y sus colores/estilos
  actuales — incluyendo verificar qué mecanismo de theming usa hoy `portal_de_tickets` (Portal de
  Tickets), señalado como referencia por el desarrollador porque hoy concentra la mayoría de los
  colores vía plantilla.
- Identificación explícita de duplicados, inconsistencias (mismo estado con color distinto según
  formulario) y variantes innecesarias — particularmente en stat-cards, documentando una
  propuesta de formato común (fondo/texto/borde/ícono por estado o prioridad) alineada con los
  badges, presentada para aprobación antes de aplicarse.
- Comparación de 3 alternativas de implementación (tabla en BD + ABM, archivo/variables CSS
  centralizadas, híbrido CSS+DB) con pros/contras y una recomendación, evaluada según facilidad de
  modificación sin deploy, performance/necesidad de cache, mantenibilidad y riesgo.
- Una vez aprobada la alternativa: la estructura elegida, un helper/componente único reutilizable
  (`badge(tipo, valor)` / `statCard(...)`) que las plantillas invocan sin conocer el detalle
  visual, y la migración de todos los formularios relevados a ese helper, preservando el aspecto
  visual actual salvo las inconsistencias de stat-cards ya aprobadas.
- Documentación breve de cómo agregar un nuevo estado/prioridad y cómo modificar un color desde el
  esquema centralizado.
- **Explícitamente fuera de alcance:** cambiar los colores actuales (salvo las inconsistencias de
  stat-cards aprobadas) y el rediseño de colores en sí — quedan para una etapa posterior.

## Capabilities

### New Capabilities

- `shared/centralizacion-estilos-badges-stat-cards`: mecanismo único (helper/componente +
  fuente de estilos centralizada) del que badges y stat-cards de `abm/` obtienen su color/estilo
  por estado o prioridad, en reemplazo de los mapeos hardcodeados por plantilla. Se usa el prefijo
  `shared/` porque esta capability no pertenece a un único formulario — es infraestructura
  consumida por varios (ver Impact); no hay otro change archivado en este repo que use ese
  prefijo, así que queda documentado como convención nueva para este caso.

### Modified Capabilities

(ninguna — no se identificó, hasta este punto de la planificación, una capability existente cuyo
comportamiento documentado cambie. Si el relevamiento de la fase de apply encuentra un spec ya
archivado que documente el color actual de un badge/stat-card puntual, se actualiza esta sección
antes de tocar ese formulario.)

## Impact

- **Código/formularios afectados** (rutas bajo `JK3-ADA/Forms/`, todos ya montados en esta
  instancia):
  - `abm/dashboardDesarrollo` (`170421184-dashboardDesarrollo`)
  - `abm/dashboardTicketsCliente` (`170421167-dashboardTicketsCliente`)
  - `abm/dashboardTicketsInterno` (`170421174-dashboardTicketsInterno`) — confirmado con grep:
    colores hardcodeados en `eventos/170421174-FORM_SCRIPTS.js`.
  - `abm/detalleTicket` (`170421168-detalleTicket`)
  - `abm/detalleTicketInterno` (`170421176-detalleTicketInterno`)
  - `abm/misTickets` (`170421172-misTickets`)
  - `abm/misTicketsInterno` (`170421179-misTicketsInterno`)
  - `portal_de_tickets` — **no está montado en este checkout** (no aparece en
    `JK3-ADA/Forms/` de esta instancia); existen specs archivadas (`portal_de_tickets/
    sidebar-dashboards-admin`, `portal_de_tickets/sidebar-mi-agenda`) pero no evidencia directa
    de archivo sobre su mecanismo de theming. El relevamiento debe confirmar con el desarrollador
    cómo acceder a él (otro checkout/instancia) antes de asumir su estructura actual.
  - Cualquier otro formulario bajo `abm/` que el grep global detecte con badges/stat-cards, a
    confirmar en la fase de relevamiento (no se asume que la lista anterior es exhaustiva).
- **Tools MCP:** `modificar_control`/`crear_control` para reemplazar marcado hardcodeado por el
  helper centralizado; `crear_evento_formulario`/`crear_evento_control` si el helper se expone
  como función de `SCRIPT` reutilizada entre formularios; `compilar_y_previsualizar` tras cada
  tanda de cambios (protocolo obligatorio del repo).
- **Base de datos:** sin cambios de esquema confirmados todavía — depende de qué alternativa se
  apruebe (ver `design.md`). Si se aprueba la alternativa con tabla en BD, el DDL/INSERT se
  escribe en `db-scripts/<NombreFormulario>/pendientes/` (ver sección "Seguridad de datos" de
  `CLAUDE.md`) y requiere confirmación explícita antes de ejecutarse; no se asume de antemano en
  qué formulario va ese script porque el change toca más de uno (a definir con el desarrollador
  cuando se apruebe la alternativa).
- **Dependencias nuevas:** si la alternativa elegida agrega un webservice/SP nuevo (p. ej. para
  leer la configuración de estilos desde BD), se declara en `dependencias/dependencias.json` de
  cada formulario que lo consuma, mostrando la tabla de confirmación antes de linkear (regla del
  repo) — no se linkea nada todavía en esta fase de planificación.
