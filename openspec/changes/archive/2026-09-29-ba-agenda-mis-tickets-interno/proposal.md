**Tarea JKmate:** #6183 — Agregar columna AGENDA y filtros por agenda en abm/misTicketsInterno

## Why

En `abm/misTicketsInterno` (listado interno de tickets para soporte) no hay forma de ver ni de
ordenar/filtrar por la agenda (evento de calendario) asociada a un ticket. Un responsable no puede
distinguir de un vistazo qué tickets tienen una visita/llamada coordinada, ni priorizar el listado
por la agenda más próxima o más antigua, ni acotarlo a un día puntual de agenda. Además, el select de
orden actual tiene nombres poco claros ("Mas recientes"/"Mas antiguos" sin aclarar que es por fecha
de creación).

## What Changes

- Renombrar las 2 opciones existentes del select "Ordenar por" a "Fecha creación más reciente" y
  "Fecha creación más antigua".
- Agregar 2 opciones nuevas al mismo select: "Agenda más reciente" y "Agenda más antigua", que ordenan
  el listado según la fecha de la última agenda (tabla `EVENTOS`) de cada ticket, resuelto en el
  procedure.
- Agregar una columna nueva "AGENDA" en la grilla `GRID_MISTICKETS`, mostrando el evento/título y la
  fecha+hora de la última agenda del ticket (ícono + 2 líneas de texto); vacía si el ticket no tiene
  ninguna agenda cargada.
- Agregar un filtro de tipo input date ("Fecha de agenda") que restringe el listado a tickets con al
  menos una agenda en ese día específico.
- **Modificar** el procedure existente `PROC_GET_TICKETS_ADMIN_PORTAL`: nuevo criterio de ordenamiento
  por agenda, nuevo parámetro de filtro por fecha de agenda, y nuevas columnas de salida con el
  evento/fecha de la última agenda de cada ticket.

## Capabilities

### New Capabilities
- `misTicketsInterno/listado-agenda-tickets`: ordenar, visualizar en la grilla y filtrar el listado
  interno de tickets según la última agenda (evento de calendario) asociada a cada ticket.

### Modified Capabilities
(ninguna — no existe spec previa para este formulario; el renombre de las opciones de orden existentes
es parte de la nueva capability, no una capability previa con requirements propios.)

## Impact

- **Formulario**: `JK3-ADA/Forms/170421179-misTicketsInterno` (path `abm/misTicketsInterno`).
  - Control `CONTROL_FORM_1704278` (COD_PROCESO_SISTEMA_CONTROL 17042215, "Ordenar por"): sin cambio de
    definición vía tools MCP (sigue poblado por JS), se modifica el JS que arma sus `<option>`.
  - Grilla `GRID_MISTICKETS` (COD_PROCESO_SISTEMA_CONTROL 17042216): nueva columna vía tool MCP
    `agregar_columna_grilla`.
  - Nuevo control de filtro (input date, tipo 18) vía tool MCP `crear_control`, dentro del contenedor
    `17042357` (junto a `filtro-fecha-desde`/`filtro-fecha-hasta`).
  - JS de evento existente a editar directamente: `eventos/170421179-FORM_SCRIPTS.js` (arma opciones
    del select, arma `filtrosActivos`/URL, arma `params` del webservice, renderiza la columna AGENDA).
  - Tras los cambios de estructura: `compilar_y_previsualizar`.
- **Base de datos**: modificación del procedure `PROC_GET_TICKETS_ADMIN_PORTAL` (agregar parámetro(s) de
  orden/filtro por agenda y columnas de salida con el evento/fecha de la última agenda). Script SQL a
  dejar en `db-scripts/misTicketsInterno/pendientes/` para confirmación del desarrollador antes de
  aplicar — no se ejecuta DDL directo contra la base.
- **Webservice**: `PROC_GET_TICKETS_ADMIN_PORTAL` ya está linkeado en
  `dependencias/dependencias.json` de este formulario; no se agrega uno nuevo, se actualiza su `.md` de
  dependencia tras modificar el procedure (mismo nombre, nueva firma).
- **Consumidores existentes del procedure modificado** (`JKMT_DONDE_SE_USA('PROC_GET_TICKETS_ADMIN_PORTAL', NULL, NULL, NULL)`),
  todos vía `WebserviceJKMT.Ejecutar` en `FORM_SCRIPTS`/`FORM_ONLOAD` — el cambio agrega parámetro(s)
  de entrada nuevos y columnas de salida nuevas, por lo que se clasifican riesgo **ALTO** (agregar
  parámetro de entrada) aunque sean opcionales y no rompan la firma actual si se llaman por nombre:
  - `abm/dashboardTicketsCliente` (FORM_SCRIPTS)
  - `abm/dashboardTicketsInterno` (FORM_SCRIPTS)
  - `abm/misTareas` (FORM_ONLOAD y FORM_SCRIPTS)
  - `abm/misTicketsInterno` (FORM_SCRIPTS) — el propio formulario de este change
  - `abm/pruebaAdjuntos` (FORM_SCRIPTS)

  Ninguno de estos formularios pasa parámetros posicionalmente (todos usan `WebserviceJKMT.Ejecutar`
  con un objeto de parámetros con nombre), así que agregar parámetros opcionales nuevos con default
  que preserva el comportamiento actual no debería romperlos — pero como quedan expuestos a las
  columnas de salida nuevas del mismo dataset, hay que verificar en tasks.md que ninguno de ellos
  dependa de un orden posicional de columnas de resultado.
