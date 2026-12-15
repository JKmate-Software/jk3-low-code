## Context

`abm/agendaEventoTickets` (`COD_PROCESO_SISTEMA = -11185`) se tomó en modo inspección
(`tomar_formulario_inspeccion`, montado en `JK3-ADA/Inspect/-11185-agendaEventoTickets`) para el
descubrimiento de la tarea 1 de `tasks.md`. Esa proyección de solo lectura no incluye `AGENTS.md` ni
`dependencias/dependencias.json` (son artefactos de un checkout de desarrollo real, no de inspección)
ni el JS de los eventos en disco (`eventos/eventos.json` queda vacío) — los datos de abajo se
confirmaron con `obtener_estado_formulario`, `listar_webservices_del_formulario`, `query_database` y
`extract_ddl` contra la instancia `DESARROLLO`:

- **Control real del calendario**: `CONTROL_CALENDARIO_MODAL` (`COD_PROCESO_SISTEMA_CONTROL =
  170422551`, `COD_TIPO_CONTROL = 29`, HTML embebido con FullCalendar — no es un control de calendario
  nativo de JK3). El pintado de eventos ocurre en la función `pintarEventos(dtsevento)` dentro del
  evento de formulario `FORM_SCRIPTS` (`COD_TIPO_EVENTO = 1030`); no existe un evento propio del
  control equivalente a `ONPINTARCELDA` para este tipo de control.
- **SPs que alimentan el calendario** (ambos linkeados al formulario, invocados desde
  `cargarEventos()` según el flag `_es_cliente`):
  - `PROC_GET_EVTOS_X_USUARIO` (modo agente interno — agenda/usuario seleccionado en `GRIDAGENDAS`).
  - `PROC_GET_EVTOS_X_USU_CLIENTE` (modo portal cliente — filtra por `CLIENTES_USUARIOS`, excluye
    eventos `INTERNO`).
  - Ninguno de los dos devuelve `COD_RECLAMO` ni nada del estado del ticket hoy. Ambos devuelven
    `COLOR` (viene de `AGENDA_EVENTOS.COLORWEB`, por agenda, no por evento/ticket) que `pintarEventos`
    usa tal cual como `backgroundColor`/`borderColor`.
- **Estado del ticket**: no vive en `RECLAMOS` (esa tabla no tiene columna de estado). La cadena real
  es `EVENTOS.COD_RECLAMO → RECLAMOS.COD_RECLAMO → DET_RECLAMOS_CLIENTES.COD_RESULTADO_RECLAMO →
  RESULTADOS_RECLAMOS.COD_ESTADO_RECLAMO → ESTADOS_RECLAMOS.FINALIZADO` (`SMALLINT`, 1 = finalizado).
  Ya existe un procedure canónico que resuelve exactamente esta cadena, `PROC_GET_ESTADO_RECLAMO_
  FINALIZ` — la Rama B reusa el mismo join en vez de inventar uno nuevo, para no divergir del criterio
  de "finalizado" ya establecido en el resto del sistema.

Ver `proposal.md` (`Why`/`Impact`) para la motivación; `Impact` ya está actualizado con estos nombres
reales.

## Goals / Non-Goals

**Goals:**
- Definir cómo resolver, con evidencia real (no supuesta), qué color debe tener cada evento del
  calendario según el estado del ticket asociado.
- Dejar explícito el punto de decisión que solo puede cerrarse al tomar el formulario en inspección.

**Non-Goals:**
- No rediseña el calendario ni ningún otro aspecto visual de `abm/agendaEventoTickets` fuera del color
  de los eventos de tickets finalizados.
- No modifica cómo se determina que un ticket está "finalizado" en ningún otro formulario/proceso.

## Decisions

- **Primer paso de la implementación es de descubrimiento, no de código**: tomar el formulario
  (`tomar_formulario_inspeccion`) y leer su `AGENTS.md`/`dependencias/dependencias.json` +
  `obtener_estado_formulario` para identificar (a) el control de calendario real y su tipo, (b) el
  webservice/SP que le da los datos, y (c) si ese SP ya devuelve algo del ticket (estado, o el
  `COD_RECLAMO` crudo nada más). Sin esto, cualquier nombre de control/evento sería inventado.
- **Elegida: Rama B (SP)**. Ninguno de los dos SP (`PROC_GET_EVTOS_X_USUARIO`/
  `PROC_GET_EVTOS_X_USU_CLIENTE`) devuelve `COD_RECLAMO` ni ningún dato del ticket — no hay nada en el
  cliente sobre lo cual resolver el estado, así que la Rama A (cliente) no es viable. Hay que agregar
  a ambos SP un campo de salida `TICKET_FINALIZADO` (`SMALLINT`, 0/1) resuelto con el mismo join que ya
  usa `PROC_GET_ESTADO_RECLAMO_FINALIZ` (`EVENTOS.COD_RECLAMO → RECLAMOS → DET_RECLAMOS_CLIENTES →
  RESULTADOS_RECLAMOS → ESTADOS_RECLAMOS.FINALIZADO`), vía `EXISTS`/`LEFT JOIN` para no filtrar filas
  cuando `COD_RECLAMO` es nulo o el ticket todavía no tiene un resultado cargado. Esto es una
  alteración de procedure existente y cae bajo la regla de `CLAUDE.md`/"Seguridad de datos": el script
  va a `db-scripts/agendaEventoTickets/pendientes/<nombre>.sql`, nunca se ejecuta directo, y antes de
  tocar cada SP hay que correr `JKMT_DONDE_SE_USA(PROCEDIMIENTO_IN => '<nombre_del_sp>')` para medir
  impacto en otros consumidores (ver tasks.md).
- **El color exacto a usar no está definido por el usuario** (la tarea solo pide "un color distinto").
  Se deja como detalle menor a resolver durante la implementación, no como ambigüedad de alcance —
  usar un color que ya siga alguna convención existente en el formulario (paleta de estados) si la
  hay, o uno neutro (gris) si no la hay.

## Risks / Trade-offs

- [Riesgo: el descubrimiento inicial revela que el color se resuelve completamente server-side (como
  en `PROC_GET_AGENDA_EVENTOS` para `AGENDA_EVENTOS`) y no hay ningún hook de cliente para
  sobreescribirlo por evento] → Mitigación: en ese caso la opción 2 (agregar el campo/color en el SP)
  pasa a ser la única viable; no cambia el comportamiento observable definido en el spec, solo dónde
  se implementa.
- [Riesgo: el SP que alimenta el calendario es compartido por más de un formulario/control] →
  Mitigación: correr `JKMT_DONDE_SE_USA` antes de tocarlo y documentar cada consumidor encontrado en
  `Impact` de `proposal.md`, con su riesgo (ver `jkmate-propose`, paso 5) — agregar un campo de salida
  nuevo es riesgo BAJO según esa tabla, pero igual se verifica.
- [Riesgo: los tests E2E de este formulario son conocidos por fallar por motivos ajenos, según la
  tarea] → Mitigación: no forzarlos a pasar; si fallan por algo no relacionado a este cambio, cortar y
  avisar al desarrollador en vez de seguir iterando.

## Open Questions

(ninguna — resueltas en la tarea 1 de `tasks.md`; ver `Context`/`Decisions` arriba con los nombres
reales confirmados.)
