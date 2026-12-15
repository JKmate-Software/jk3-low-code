**Tarea JKmate:** #6195 — Filtro "Agendado a" (desarrollador) en listado interno de tickets

## Why

En `abm/misTicketsInterno` no existe forma de acotar el listado a "todos los tickets que tengo
agendados", solo se puede ver/ordenar por la última agenda de cada ticket (columna AGENDA y las
opciones de orden por agenda, ya resueltas en el change `ba-agenda-mis-tickets-interno`). Un ticket
puede tener varias agendas históricas con distintos desarrolladores, y un desarrollador necesita
filtrar por CUALQUIER agenda propia del ticket, no solo por la última.

## What Changes

- Nuevo control de filtro "Agendado a" en `abm/misTicketsInterno`, mismo patrón que el filtro
  "Responsable" (`select-responsable`): SELECT AJAX (`COD_TIPO_CONTROL` 17) sobre
  `PROC_GET_USUARIOS_CREAR`, ubicado en el contenedor de filtros `17042357`.
- Nuevo parámetro de entrada opcional en `PROC_GET_TICKETS_ADMIN_PORTAL` (`P_AGENDADO_A INTEGER`,
  default `NULL`) que, cuando viene informado, filtra los tickets con al menos una fila en `EVENTOS`
  (vía `EVENTO=R.COD_RECLAMO`) cuya agenda (`EVENTOS.COD_AGENDA -> AGENDA_EVENTOS`) pertenece a ese
  desarrollador (`AGENDA_EVENTOS.COD_USUARIO`) — patrón `EXISTS`, no limitado a la última agenda del
  ticket (a diferencia de `AGENDA_EVENTO`/`AGENDA_FECHA`, que sí usan la última).
- Integración del filtro nuevo con el mecanismo ya existente: persistencia en URL, `filtrosActivos`,
  contador de filtros activos y limpieza de filtros (`BTN_LIMPIAR_CLICK`).

## Capabilities

### New Capabilities
- `misTicketsInterno/filtro-agendado-a-desarrollador`: filtrar el listado interno de tickets por
  desarrollador con al menos una agenda (histórica, no solo la última) asignada en el ticket.

### Modified Capabilities
(ninguna — no hay spec archivada aún para `misTicketsInterno`; el change `ba-agenda-mis-tickets-interno`
que introduce `misTicketsInterno/listado-agenda-tickets` todavía no fue sincronizado/archivado a
`openspec/specs/`.)

## Impact

- **Formulario**: `JK3-ADA/Forms/170421179-misTicketsInterno` (path `abm/misTicketsInterno`,
  `COD_PROCESO_SISTEMA` 170421179).
  - Nuevo control de filtro (SELECT AJAX, tipo 17) vía tool MCP `crear_control`, dentro del
    contenedor `17042357`, mismo patrón que `select-responsable`
    (`COD_PROCESO_SISTEMA_CONTROL` 17042219).
  - JS de evento existente a editar directamente: evento de carga/filtros (arma `filtrosActivos`,
    persistencia en URL, contador de filtros activos, `params` del webservice) y
    `eventos/170421179-17042224-BTN_LIMPIAR_CLICK.js` (limpieza de filtros).
  - Tras los cambios de estructura: `compilar_y_previsualizar`.
- **Base de datos**: modificación del procedure `PROC_GET_TICKETS_ADMIN_PORTAL` (nuevo parámetro de
  entrada opcional `P_AGENDADO_A`, filtro `EXISTS` sobre `EVENTOS`/`AGENDA_EVENTOS`). Script SQL a
  dejar en `db-scripts/misTicketsInterno/pendientes/` para confirmación del desarrollador antes de
  aplicar — no se ejecuta DDL directo contra la base.
- **Webservice**: `PROC_GET_TICKETS_ADMIN_PORTAL` ya está linkeado en
  `dependencias/dependencias.json` de este formulario; no se agrega uno nuevo, se actualiza su `.md`
  de dependencia tras modificar el procedure (mismo nombre, nueva firma).
- **Consumidores existentes del procedure modificado** (confirmado con
  `JKMT_DONDE_SE_USA('PROC_GET_TICKETS_ADMIN_PORTAL', NULL, NULL, NULL)`), todos vía
  `WebserviceJKMT.Ejecutar` — el cambio agrega un parámetro de entrada nuevo, por lo que se
  clasifican riesgo **ALTO** (agregar parámetro de entrada) por regla de este repo, aunque sea
  opcional con default que preserva el comportamiento actual para los que no lo usan:
  - `abm/dashboardTicketsCliente` (FORM_SCRIPTS)
  - `abm/dashboardTicketsInterno` (FORM_SCRIPTS)
  - `abm/misTareas` (FORM_ONLOAD y FORM_SCRIPTS)
  - `abm/misTicketsInterno` (FORM_SCRIPTS) — el propio formulario de este change, es el único que
    pasa a usar el parámetro nuevo
  - `abm/pruebaAdjuntos` (FORM_SCRIPTS)
