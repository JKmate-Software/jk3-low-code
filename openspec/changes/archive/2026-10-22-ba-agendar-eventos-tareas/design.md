## Context

Ver `proposal.md` - Why. Hoy `EVENTOS` solo se liga a un origen externo vía `COD_RECLAMO`
(nullable, FK a `RECLAMOS`), y `PROC_GRABAR_EVENTO` dispara lógica específica de tickets
(macros `TICKAGEND`/`CATMENTICK`, `MENSAJES_CLIENTES`/`DET_RECLAMOS_CLIENTES`) cuando ese campo
viene seteado. `abm/agendaEventoTickets` ya soporta embeberse como iframe vía `modoabm`
(`agendaEventoTickets/vista-embebida-modoabm`) y leer `nroTicket` por querystring.

## Goals / Non-Goals

**Goals:**
- Reusar el mismo mecanismo de agenda (`EVENTOS`, `PROC_GRABAR_EVENTO`/`PROC_MODIFICAR_EVENTO`,
  calendario de `agendaEventoTickets`) para eventos de tarea, sin duplicar tabla/procedures.
- Mantener el comportamiento de ticket 100% intacto (ver
  `misTareas/agendar-evento-tarea` - Requirement: Agendar un ticket desde detalleTicketInterno no cambia).

**Non-Goals:**
- No se define una vista cruzada de "todos los eventos" fuera del calendario de
  `agendaEventoTickets` (ver proposal.md - Fuera de alcance).
- No se resuelve en este change ningún registro de auditoría/comentario equivalente a
  `MENSAJES_CLIENTES` para tareas (ver Open Questions).

## Decisions

### Nombre de la columna/parámetro nuevo: `COD_ASIGNACION_JK3`, no `COD_ASIGNACION`

La tarea de desarrollador que originó este change usa informalmente "COD_ASIGNACION" al
describir el pedido, pero la entidad referenciada (`ASIGNACION_JK3`, la misma que expone
`misTareas` vía `SET_ASIGNACION_JK3`/`UDP_ASIGNACION_JK3`/`GET_ASIGNACION_DESARROLLADORES`, con
PK `COD_ASIGNACION_JK3`) ya fija el nombre de FK por convención (`COD_[TABLA_REFERENCIADA]`, ver
`firebird-conventions`). Se usa `COD_ASIGNACION_JK3` en la columna de `EVENTOS`, en el parámetro
nuevo de `PROC_GRABAR_EVENTO`/`PROC_MODIFICAR_EVENTO`, y en el campo de salida nuevo de
`PROC_GET_EVTOS_X_USUARIO` — consistente con el resto del ecosistema y dentro del límite de 31
caracteres de Firebird 3. Las specs de este change ya se escribieron con `COD_ASIGNACION`
como nombre informal del concepto; al implementar, el nombre real de columna/parámetro/campo es
`COD_ASIGNACION_JK3` en todos los casos — no hace falta reabrir las specs por este alias.

**Alternativa descartada**: usar literalmente `COD_ASIGNACION` (como aparece en la tarea
original) — se descarta por romper la convención de naming de FK y por quedar ambiguo frente a
otras columnas `COD_ASIGNACION_*` que puedan existir en el esquema.

### Rama ticket/tarea en PROC_GRABAR_EVENTO / PROC_MODIFICAR_EVENTO: mutuamente excluyente por valor, no por parámetro separado

Ambos parámetros (`COD_RECLAMO`, `COD_ASIGNACION_JK3`) son opcionales e independientes a nivel de
esquema (ninguno excluye al otro por constraint), pero la lógica de negocio solo dispara la rama
de tickets cuando `COD_RECLAMO` no es nulo, y nunca dispara esa rama por `COD_ASIGNACION_JK3`. No
se agrega un parámetro de "tipo de evento" separado: el procedure decide la rama mirando cuál de
los dos campos vino seteado, igual que ya decide hoy con `COD_RECLAMO` solo.

**Alternativa descartada**: agregar un parámetro `TIPO_ORIGEN_EVENTO` explícito — se descarta por
redundante; el valor de `COD_RECLAMO`/`COD_ASIGNACION_JK3` ya determina el origen sin
ambigüedad, y agregar un tercer parámetro obligaría a mantenerlo sincronizado con los otros dos.

### Identificación de tarea por querystring en agendaEventoTickets: parámetro nuevo `nroTarea`, no sobrecargar `nroTicket`

Se agrega un parámetro de querystring nuevo (`nroTarea`) análogo a `nroTicket`, en vez de
reinterpretar `nroTicket` según algún otro flag. Mantiene el parseo de querystring existente
intacto (sin tocar la lectura de `nroTicket`) y dos ramas claramente separadas en
`FORM_SCRIPTS.js` (una por cada origen), en vez de una condición que infiera el tipo a partir de
un único parámetro compartido.

**Alternativa descartada**: reusar `nroTicket` con un parámetro adicional `tipo=tarea` — se
descarta porque obligaría a renombrar semánticamente un parámetro ya usado en producción
(`detalleTicketInterno` ya arma URLs con `nroTicket`), aumentando el riesgo de regresión sobre el
flujo de tickets existente.

### Click-through en el calendario: resolver destino por el campo presente en `extendedProps`

`mapearEventos` ya guarda `codReclamo` en `extendedProps` para abrir
`detalleTicketInterno?nroTicket=...`. Se agrega de forma análoga `codAsignacionJk3` en
`extendedProps` cuando el evento tiene `COD_ASIGNACION_JK3`, y el handler de click revisa cuál de
los dos campos está presente para decidir si abre `detalleTicketInterno` o `misTareas` (con el
deeplink existente `misTareas/deeplink-detalle-tarea`, si esa capability ya resuelve abrir el
detalle de una tarea puntual por querystring/hash — confirmar al implementar).

## Risks / Trade-offs

- **[Riesgo] Confundir qué columna llenar al grabar un evento** (un bug podría setear
  `COD_RECLAMO` y `COD_ASIGNACION_JK3` a la vez para el mismo evento, mezclando ambas ramas de
  lógica) → **Mitigación**: el JS de `agendaEventoTickets` solo debe enviar el parámetro que
  corresponde al origen desde el que se abrió (`nroTicket` o `nroTarea`), nunca ambos; documentar
  esto como precondición en el comentario de `PROC_GRABAR_EVENTO`.
- **[Riesgo] Romper el flujo de tickets existente al tocar `mapearEventos`/`pintarEventos`**
  (funciones ya usadas en producción) → **Mitigación**: cubrir con un escenario de regresión
  explícito en las specs (ver `misTareas/agendar-evento-tarea` - Requirement: Agendar un ticket
  desde detalleTicketInterno no cambia) y, si el repo lo permite, un spec de Playwright que
  agende un ticket desde `detalleTicketInterno` antes y después del cambio.
- **[Riesgo] FK de `EVENTOS.COD_ASIGNACION_JK3` apuntando a una tabla de asignaciones con
  checkout por desarrollador** (la tabla real de `ASIGNACION_JK3` puede tener particularidades
  según instancia) → **Mitigación**: confirmar el nombre exacto de la tabla referenciada
  (`ASIGNACION_JK3` o el nombre real que usa `misTareas`) con `get_dependencies`/`extract_ddl`
  antes de escribir el script de `ALTER TABLE`.

## Migration Plan

1. Escribir el script DDL (`ALTER TABLE EVENTOS ADD COD_ASIGNACION_JK3 ...` + FK, `ALTER
   PROCEDURE` para los tres SPs) en `db-scripts/agendaEventoTickets/pendientes/`, sin ejecutarlo.
2. Confirmación explícita del desarrollador antes de aplicar el script contra la base.
3. Una vez aplicado, mover el script a `db-scripts/agendaEventoTickets/aplicados/` con prefijo
   de fecha, siguiendo el protocolo estándar del repo.
4. Implementar los cambios de frontend (`misTareas`, `agendaEventoTickets`) después de que el
   script esté aplicado, ya que dependen de las columnas/parámetros nuevos.

Rollback: si el script ya fue aplicado y hay que revertir, un `ALTER TABLE EVENTOS DROP
COD_ASIGNACION_JK3` (y restaurar la versión anterior de los tres procedures) revierte el cambio
de esquema; los eventos de tarea ya creados perderían su vínculo (pérdida de datos aceptable solo
si el desarrollador lo confirma explícitamente).

## Open Questions

- ¿Corresponde dejar algún registro equivalente a `MENSAJES_CLIENTES`/`DET_RECLAMOS_CLIENTES`
  cuando se agenda un evento de tarea (ej. un comentario automático en la tarea vía
  `PROC_INSERT_MENSAJES_ASIGNACION`), o directamente no aplica ningún registro adicional? No
  cambia los requirements ya escritos (el requirement explícitamente dice que NO debe generarse
  el registro de tickets) — es una decisión de alcance aditivo que puede resolverse en
  `tasks.md`/implementación sin reabrir las specs.
- ¿`misTareas/deeplink-detalle-tarea` ya cubre abrir el detalle de una tarea puntual desde una
  URL externa, o hay que extenderlo para este click-through? Confirmar al implementar leyendo esa
  spec existente.
