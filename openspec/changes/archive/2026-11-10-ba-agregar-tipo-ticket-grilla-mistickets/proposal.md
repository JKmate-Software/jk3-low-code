**Tarea JKmate:** #6688 — Agregar tipo de ticket a la grilla de misTicketsInterno

## Why

En la grilla de `abm/misTicketsInterno` la columna "Tipo" solo muestra el Tipo Sistema
(`RECLAMOS.TIPO_SISTEMA`). Desde el change archivado `2026-11-06-ba-agregar-tipo-ticket-detalle`,
`RECLAMOS` tiene una columna independiente `COD_TIPO_TICKET` (FK a `TIPOS_TICKET`) que ya se
visualiza y edita en `abm/detalleTicketInterno`, pero `PROC_GET_TICKETS_ADMIN_PORTAL` — el procedure
que alimenta esta grilla — nunca la expone. El equipo de soporte necesita ver también el Tipo de
Ticket directamente en el listado, sin tener que abrir cada ticket.

## What Changes

- `PROC_GET_TICKETS_ADMIN_PORTAL` agrega un campo de salida nuevo con la descripción del Tipo de
  Ticket (`TIPOS_TICKET.DESCRIPCION`, vía `RECLAMOS.COD_TIPO_TICKET`), replicado en sus 5 bloques
  `SELECT`/`INTO` (orden ASC/DESC, por agenda, por fecha de evento).
- El webservice `PROC_GET_TICKETS_ADMIN_PORTAL` propaga ese campo nuevo en su dataset de salida.
- La columna "Tipo" de la grilla de `abm/misTicketsInterno` muestra el Tipo Sistema en una primera
  línea (como hoy) y el Tipo de Ticket en una segunda línea, con clase CSS secundaria (small/muted).

## Capabilities

### New Capabilities
- `misTicketsInterno/columna-tipo-ticket-grilla`: segunda línea con el Tipo de Ticket en la columna
  "Tipo" de la grilla principal de tickets internos, alimentada por el campo nuevo de
  `PROC_GET_TICKETS_ADMIN_PORTAL`.

### Modified Capabilities

(ninguna — la columna "Tipo" de la grilla no tenía hasta ahora una capability propia documentada;
se cubre como capability nueva.)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421179-misTicketsInterno` (carpeta del
  formulario) — columna de grilla "Tipo" (ver su `ID` exacto en `form.json`) y el evento que pinta
  esa columna (`ONPINTARCELDA` o equivalente, según `form.json`).
- **Tools MCP para el cambio estructural**: `modificar_columna_grilla` (o `agregar_columna_grilla`
  si se decide exponer el Tipo de Ticket como columna separada en vez de una segunda línea dentro de
  la misma celda — a definir en design.md) + `compilar_y_previsualizar` al final del lote de
  cambios.
- **Cambios de BD**: `ALTER PROCEDURE PROC_GET_TICKETS_ADMIN_PORTAL` para agregar el campo nuevo al
  `RETURNS` y a los 5 `SELECT`/`INTO`. Se escribe como script en
  `db-scripts/misTicketsInterno/pendientes/` (ver tasks.md), a confirmar con el desarrollador antes
  de ejecutarse — no se ejecuta DDL directo contra la base.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — `PROC_GET_TICKETS_ADMIN_PORTAL`
  ya está linkeado al formulario.
- **Consumidores existentes de `PROC_GET_TICKETS_ADMIN_PORTAL`** (relevado con
  `JKMT_DONDE_SE_USA('PROC_GET_TICKETS_ADMIN_PORTAL', NULL, NULL, NULL)` — todos riesgo **BAJO**,
  porque el cambio solo agrega un campo de resultado nuevo, sin tocar parámetros ni campos
  existentes):
  - `abm/dashboardTicketsCliente` (`FORM_SCRIPTS`)
  - `abm/dashboardTicketsInterno` (`FORM_SCRIPTS`)
  - `abm/misTareas` (`FORM_ONLOAD`, `FORM_SCRIPTS`)
  - `abm/misTicketsInterno` (`FORM_SCRIPTS`) — el propio formulario de este change
  - `abm/pruebaAdjuntos` (`FORM_SCRIPTS`)
