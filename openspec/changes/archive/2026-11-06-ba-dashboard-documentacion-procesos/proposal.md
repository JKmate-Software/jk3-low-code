**Tarea JKmate:** #6664 -- Dashboard de documentación de procesos (abm/dashboardDocumentacionProcesos)

## Why

El formulario `abm/dashboardDocumentacionProcesos` existe pero está vacío. El equipo no tiene forma
de ver, de un vistazo, qué procesos generan más carga de soporte y cuáles de esos procesos no tienen
documentación publicada, lo que impide priorizar qué documentar primero ni medir el impacto real de
documentar.

## What Changes

- Se arma el formulario con dos vistas (toggle superior, mismo patrón que `misTicketsInterno`):
  "Prioridad por tickets" y "Consultar documentación".
- Vista "Prioridad por tickets": 4 stat cards estilo `dashboardDesarrollo` (datos mock), una grilla
  con **datos reales** (único origen de datos real de este change) con 7 columnas (proceso, tickets
  30 días + tendencia, consultas de uso, guía usuario/técnica/video, prioridad) y borde de color por
  prioridad igual a `misTicketsInterno`, y dos paneles de datos mock ("Impacto de lo documentado",
  "Motivo de los tickets").
- Vista "Consultar documentación": 4 stat cards mock, un select de filtro vacío (sin opciones
  cargadas) y una grilla mock de 5 columnas, sin borde de color.
- Se crea un procedure Firebird nuevo y su webservice asociado para alimentar únicamente la grilla de
  la vista "Prioridad por tickets". Ningún otro dato de este change sale de BD real.

## Capabilities

### New Capabilities
- `dashboardDocumentacionProcesos/toggle-vistas-dashboard`: selector de dos vistas (toggle) igual
  al patrón de `misTicketsInterno`, con breadcrumb y título del formulario.
- `dashboardDocumentacionProcesos/grilla-prioridad-tickets`: grilla de la vista "Prioridad por
  tickets" con datos reales desde el procedure/webservice nuevo (7 columnas, borde de color por
  prioridad, tendencia e iconos lucide-react).
- `dashboardDocumentacionProcesos/mock-vista-prioridad-tickets`: stat cards y paneles
  ("Impacto de lo documentado", "Motivo de los tickets") de la vista "Prioridad por tickets", con
  datos quemados/mock.
- `dashboardDocumentacionProcesos/mock-vista-consultar-documentacion`: stat cards, select de filtro
  vacío y grilla mock de la vista "Consultar documentación".

### Modified Capabilities
(ninguna — `dashboardDesarrollo` y `misTicketsInterno` se reutilizan como referencia visual, sin
modificar sus specs ni su comportamiento)

## Impact

- **Formulario**: `JK3-ADA/Forms/<codProceso>-dashboardDocumentacionProcesos/` (confirmar
  `codProceso` real al tomar la tarea vía `obtener_estado_formulario` o `search_objects`; el
  formulario ya existe, actualmente vacío). Cambios estructurales (controles, grilla, toggle) se
  hacen con las tools MCP `crear_control`/`modificar_control`/`agregar_columna_grilla`, nunca editando
  `form.json`/`form.html` a mano.
- **Tools MCP para el cambio estructural**: `crear_control`, `agregar_columna_grilla`,
  `crear_evento_formulario`/`crear_evento_control` (toggle de vistas, carga de grilla real),
  `crear_webservice_desde_procedure`, `linkear_webservice_formulario`, `compilar_y_previsualizar`.
- **Cambios de BD**: sí — un procedure Firebird nuevo (ver Especificaciones técnicas de la tarea)
  que alimenta la grilla de "Prioridad por tickets". El script va en
  `db-scripts/dashboardDocumentacionProcesos/pendientes/` y requiere confirmación explícita del
  desarrollador antes de aplicarse (regla dura del repo). Ningún otro objeto de BD se crea en este
  change.
- **Dependencias nuevas a declarar en `dependencias/dependencias.json`**: el webservice nuevo que
  expone el procedure, una vez creado y linkeado al formulario.
- **Referencias de estilo reutilizadas sin modificar** (solo lectura/copia de patrón, no se tocan sus
  specs): `dashboardDesarrollo` (stat cards), `misTicketsInterno` (grilla + toggle + borde de
  prioridad), plantilla `portal_de_tickets` (paleta de colores de prioridad).
