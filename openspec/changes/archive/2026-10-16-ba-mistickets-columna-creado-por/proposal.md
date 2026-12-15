**Tarea JKmate:** #6352 -- Agregar columna "Creado por" en grilla de misTickets (vista cliente)

## Why

La grilla de tickets de la vista cliente del formulario `misTickets` no muestra quién creó el
ticket. El dato ya existe en `RECLAMOS.CONTACTO`, pero el procedure que alimenta la grilla
(`PROC_GET_TICKETS_CLIENTE_PORTAL`) no lo expone, así que el cliente no puede distinguir quién
originó cada reclamo cuando varios contactos de la misma empresa cargan tickets.

## What Changes

- Agregar una columna de salida al `RETURNS` del procedure Firebird
  `PROC_GET_TICKETS_CLIENTE_PORTAL` con el contacto que creó el ticket (`RECLAMOS.CONTACTO`).
- Agregar la columna correspondiente ("Responsable") a la grilla de la vista cliente del
  formulario `170421172-misTickets` (`abm/misTickets`), mapeada al nuevo campo del webservice
  `DATASET_SQL` que consume ese procedure.
- Sin cambios en la vista interna (`dashboardTicketsInterno` / `detalleTicketInterno`) ni en la
  posibilidad de editar este dato: es solo visualización.

## Capabilities

### New Capabilities
- `misTickets/columna-creado-por-grilla-cliente`: la grilla de tickets de la vista cliente de
  `misTickets` muestra quién creó cada ticket, tomado de `RECLAMOS.CONTACTO`.

### Modified Capabilities
(ninguna -- no se modifica el comportamiento de ninguna capability ya documentada, se agrega una
columna nueva a una grilla existente)

## Impact

- **Formulario:** `JK3-ADA/Forms/170421172-misTickets/` (`abm/misTickets`, vista cliente) --
  agregar columna a la grilla vía tools MCP `agregar_columna_grilla` /
  `modificar_columna_grilla` (según corresponda) y mapearla al nuevo campo del webservice.
- **Webservice:** el `DATASET_SQL` que ejecuta `PROC_GET_TICKETS_CLIENTE_PORTAL` -- agregar la
  columna de salida nueva con la tool MCP `agregar_columna_salida_browser` o la que corresponda
  según el tipo de webservice, y linkear si hace falta.
- **Base de datos:** `ALTER PROCEDURE PROC_GET_TICKETS_CLIENTE_PORTAL` para agregar `CONTACTO`
  (u otro nombre de columna) al `RETURNS`, tomado de `RECLAMOS.CONTACTO`. Es un cambio de
  esquema -- el script correspondiente se escribe en
  `db-scripts/misTickets/pendientes/<nombre>.sql` y requiere confirmación explícita del
  desarrollador antes de ejecutarse.
- **Dependencias:** no se detectan dependencias nuevas a declarar en
  `dependencias/dependencias.json` -- el webservice ya está linkeado al formulario, solo cambia
  su contrato de salida.
- **Otros consumidores de `PROC_GET_TICKETS_CLIENTE_PORTAL`** (detectados vía
  `JKMT_DONDE_SE_USA`, no contemplados originalmente en el alcance del pedido): el procedure se
  invoca también desde `abm/dashboardTicketsCliente` (`FORM_ONLOAD`, `FORM_SCRIPTS`),
  `abm/dashboardTicketsInterno` (`FORM_SCRIPTS`) y `abm/misTicketsInterno` (`FORM_SCRIPTS`),
  además de `abm/misTickets`. Riesgo **BAJO** para los cuatro: el cambio solo agrega una columna
  nueva al final del `RETURNS` (no quita, renombra ni cambia tipo de ninguna existente), así que
  ningún consumidor que lea por nombre de columna se ve afectado. Verificar igual, al implementar,
  que ninguno de estos cuatro lea el resultado por posición en vez de por nombre (ver
  `design.md` - Risks / Trade-offs).
