## Why

Coordinación de tickets necesita una pantalla para agendarle un evento a alguien (solo personal
`DE_CREAR`), y para que el cliente del ticket vea sus propios eventos en solo lectura. Se intentó
resolver esto extendiendo el formulario compartido `agendaEvento` (`JK3-ADA/Forms/1123910234-agendaEvento`)
con lógica condicional según quién lo abre, pero `agendaEvento` es usado por muchos otros
negocios/clientes de la plataforma JK3 para su propia agenda personal, sin ninguna relación con el
sistema de tickets — y no existe ninguna señal confiable (ni `DE_CREAR`, ni `CLIENTES_USUARIOS`,
usada también por funciones ajenas como `PROC_LOGIN_TELEMED`, ni la presencia de `nroTicket` en la
URL, que un botón "Mi Agenda" no siempre manda) para distinguir "esto es del sistema de tickets" de
"uso normal de otro negocio" dentro del mismo formulario compartido, sin riesgo de romper a los demás.
Un formulario nuevo y dedicado, exclusivo para este flujo, elimina el problema de raíz: nadie más lo
usa, así que el filtro por `DE_CREAR` y el modo solo-lectura del cliente son simplemente el único
comportamiento que existe, y `agendaEvento` queda 100% intacto para todo lo demás.

## What Changes

- Formulario nuevo `agendaEventoTickets`, creado sobre la carpeta ya reservada
  `JK3-ADA/Forms/-11185-agendaEventoTickets` (hoy vacía: sin controles ni eventos).
- Vista de coordinación (usuario no vinculado a `CLIENTES_USUARIOS`): panel de selección de agenda y
  combo del modal listan solo agendas de usuarios `DE_CREAR = 1`; al cargar, preselecciona
  automáticamente la agenda propia del usuario logueado (comodidad, no restricción — puede elegir
  cualquier otra agenda `DE_CREAR` de la lista); puede crear/editar eventos con normalidad.
- Vista de cliente (usuario vinculado a `CLIENTES_USUARIOS`): sin panel de selección de agenda, carga
  automáticamente los eventos de los tickets donde es el cliente, solo lectura (no puede crear ni
  editar, solo ver el detalle de un evento).
- Soporte de múltiples asistentes por evento (hasta 3 agendas: principal + 2): cada asistente recibe
  su propia fila-copia en `EVENTOS` (columna nueva `EVENTOS.COD_EVENTO_PRINCIPAL`, autoreferencia)
  para que el evento le aparezca en su propio calendario, con validación de disponibilidad de cada
  agenda antes de grabar.
- Columna nueva `EVENTOS.INTERNO` para marcar un evento interno; condiciona si se notifica o no al
  cliente del ticket.
- Se altera `PROC_MODIFICAR_EVENTO` (ya creado por el desarrollador con el `UPDATE` básico) y
  `PROC_GRABAR_EVENTO` para sumar el flag interno y la orquestación de asistentes.

## Capabilities

### New Capabilities
- `agenda_evento_tickets/vista-coordinacion`: panel/selector de agenda filtrado por `DE_CREAR`,
  preselección de la agenda propia, alta/edición de eventos.
- `agenda_evento_tickets/vista-cliente`: vista de solo lectura "mis eventos" para el cliente del
  ticket, sin selector de agenda, autocarga por cliente vinculado.
- `agenda_evento_tickets/asistentes-multiples`: selección y guardado de hasta 3 agendas (principal +
  2 asistentes) por evento, con fila-copia por asistente y validación de disponibilidad.
- `agenda_evento_tickets/evento-interno`: flag para marcar un evento interno y condicionar la
  notificación al cliente del ticket.

### Modified Capabilities
(ninguna — `agendaEvento` (`openspec/specs/agenda_evento/`, si llegara a sincronizarse) no se toca en
este change; este formulario es completamente independiente)

## Impact

- **Código/formulario nuevo**: `JK3-ADA/Forms/-11185-agendaEventoTickets/` (carpeta ya reservada y
  montada, hoy vacía). Estructura vía tools MCP (`crear_control`, `crear_evento_formulario`,
  `crear_evento_control`, etc.) — nunca editando `form.json`/`form.html` a mano. Se reutiliza el
  patrón de calendario (FullCalendar) y el modal de evento ya resuelto en `agendaEvento` como
  referencia de implementación, pero el código se escribe de nuevo en este formulario (no hay
  mecanismo de módulos JS compartidos entre formularios en esta plataforma).
- **`agendaEvento` (1123910234)**: sin cambios de control/evento/estructura. `PROC_GET_EVENTO_X_CODIGO`
  (que `agendaEvento` también usa) sí recibió una columna nueva (`INTERNO`) al RETURNS — aditivo,
  `agendaEvento` accede por nombre de columna, sigue funcionando igual (ver `design.md`, Decisión 6).
- **Base de datos** (scripts en `db-scripts/agenda_evento_tickets/aplicados/`, prefijo `20260924-` —
  ver nota de implementación en `design.md` sobre cómo se aplicaron):
  - `ALTER TABLE EVENTOS ADD INTERNO ...` y `ALTER TABLE EVENTOS ADD COD_EVENTO_PRINCIPAL ...`
    (ambas nullable/aditivas).
  - `CREATE OR ALTER PROCEDURE PROC_MODIFICAR_EVENTO` (ya existe, creado manualmente por el
    desarrollador con el `UPDATE` básico — se altera para sumar `P_INTERNO` y la regeneración de
    filas-copia de asistentes).
  - `CREATE OR ALTER PROCEDURE PROC_GRABAR_EVENTO` (modificado: gate de notificación por el flag
    interno; la alta de asistentes queda a cargo de `PROC_INS_EVENTO_ASISTENTES`).
  - `CREATE OR ALTER PROCEDURE PROC_INS_EVENTO_ASISTENTES` (nuevo, recibe la lista de asistentes en
    un solo `BLOB` — nunca se invoca el webservice en loop, por convención del repo).
  - `CREATE OR ALTER PROCEDURE PROC_CHECK_DISPONIB_AGENDAS` (nuevo, misma razón: valida
    disponibilidad de varias agendas en una sola llamada).
  - `CREATE OR ALTER PROCEDURE PROC_GET_AGENDA_EVENT_DE_CREAR` (nuevo, exclusivo de este formulario).
  - `CREATE OR ALTER PROCEDURE PROC_GET_EVTOS_X_USU_CLIENTE` (nuevo).
  - `CREATE OR ALTER PROCEDURE PROC_GET_EVENTO_ASISTENTES` (nuevo, no contemplado en la propuesta
    original — ver `design.md`, Decisión 5).
  - `CREATE OR ALTER PROCEDURE PROC_GET_EVENTO_X_CODIGO` (alterado, no contemplado en la propuesta
    original — agrega `INTERNO` al RETURNS; ver `design.md`, Decisión 6).
- **Dependencias** a declarar en `dependencias/dependencias.json` del formulario nuevo: todos los
  webservices que invoque (`PROC_GRABAR_EVENTO`, `PROC_MODIFICAR_EVENTO`,
  `PROC_INS_EVENTO_ASISTENTES`, `PROC_CHECK_DISPONIB_AGENDAS`, `PROC_GET_CLIENTES_USUARIO`,
  `PROC_GET_EVTOS_X_USU_CLIENTE`, `PROC_GET_EVENTO_ASISTENTES`, `PROC_GET_EVENTO_X_CODIGO`,
  `PROC_GET_INFO_TICKET_PORTAL`, y `PROC_GET_AGENDA_EVENT_DE_CREAR`).
- **`EVENTOS`** es tabla de uso compartido por decenas de procedures de otros módulos (créditos,
  cobranzas, prospectos, servicios funerarios) — las columnas nuevas deben ser estrictamente
  aditivas (mismo cuidado que en el intento anterior, no cambia por ser un formulario distinto).
