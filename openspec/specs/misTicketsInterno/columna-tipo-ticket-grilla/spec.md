# columna-tipo-ticket-grilla Specification

## Purpose

Muestra el Tipo de Ticket (catálogo `TIPOS_TICKET`, vía `RECLAMOS.COD_TIPO_TICKET`) como una segunda
línea dentro de la columna "Tipo" de la grilla principal de `abm/misTicketsInterno`, sin reemplazar
el Tipo Sistema que ya se muestra ahí.

## Requirements

### Requirement: El procedure expone el Tipo de Ticket
`PROC_GET_TICKETS_ADMIN_PORTAL` SHALL devolver, además de `TIPO_SISTEMA`, un campo `TIPO_TICKET`
con la descripción del Tipo de Ticket (`TIPOS_TICKET.DESCRIPCION`, obtenida vía
`RECLAMOS.COD_TIPO_TICKET`) para cada fila, en sus 5 variantes de `SELECT`/`INTO` (orden ascendente,
descendente, por agenda ascendente/descendente y por fecha de evento).

#### Scenario: Ticket con Tipo de Ticket cargado
- **WHEN** se ejecuta `PROC_GET_TICKETS_ADMIN_PORTAL` para un ticket cuyo `RECLAMOS.COD_TIPO_TICKET`
  referencia una fila de `TIPOS_TICKET` (ej. `DESCRIPCION = 'CONSULTA DE USO'`)
- **THEN** la fila devuelta trae `TIPO_TICKET = 'CONSULTA DE USO'`, junto con el `TIPO_SISTEMA`
  existente sin cambios

#### Scenario: Todas las variantes de orden exponen el campo
- **WHEN** se invoca `PROC_GET_TICKETS_ADMIN_PORTAL` con cualquier combinación de
  `P_ORDEN_POR_AGENDA`/`P_ORDEN_DESC` (las 5 ramas de `SELECT` del procedure)
- **THEN** todas las ramas devuelven el campo `TIPO_TICKET` con el mismo criterio de obtención

### Requirement: El webservice propaga el Tipo de Ticket
El webservice `PROC_GET_TICKETS_ADMIN_PORTAL` SHALL incluir el campo `TIPO_TICKET` en el dataset de
salida que consume `abm/misTicketsInterno`.

#### Scenario: Dataset incluye el campo nuevo
- **WHEN** `abm/misTicketsInterno` ejecuta el webservice `PROC_GET_TICKETS_ADMIN_PORTAL`
- **THEN** cada registro del dataset de respuesta incluye `TIPO_TICKET` junto al resto de los
  campos ya existentes (`TIPO_SISTEMA`, `ESTADO`, etc.)

### Requirement: La columna "Tipo" muestra Tipo Sistema y Tipo de Ticket en dos líneas
La columna "Tipo" (`CONTROL_GRID_17042216_3`, campo `TIPO_SISTEMA`) de la grilla `GRID_MISTICKETS`
en `abm/misTicketsInterno` SHALL mostrar el Tipo Sistema en una primera línea (como hoy, sin cambios
de formato) y el Tipo de Ticket (`TIPO_TICKET`) en una segunda línea, con una clase CSS de texto
secundario (`small`/`text-muted` o equivalente ya usado en el formulario).

#### Scenario: Fila con Tipo de Ticket cargado
- **WHEN** la grilla `GRID_MISTICKETS` pinta una fila cuyo `item.TIPO_TICKET` tiene un valor no nulo
- **THEN** la celda de la columna "Tipo" muestra el Tipo Sistema en la línea superior y el Tipo de
  Ticket en una segunda línea con estilo secundario

#### Scenario: Fila sin Tipo de Ticket cargado (dato histórico o nulo)
- **WHEN** `item.TIPO_TICKET` es nulo o vacío
- **THEN** la celda muestra únicamente el Tipo Sistema, sin una segunda línea vacía ni un texto de
  placeholder que no aporte información

### Requirement: La grilla mantiene su comportamiento existente
La incorporación del Tipo de Ticket a la columna "Tipo" SHALL convivir con el resto del
comportamiento ya existente de `GRID_MISTICKETS` (filtros, ordenamientos, pintado de fila por
presupuesto de `misTicketsInterno/fila-presupuesto-pendiente`, paginado) sin alterarlo.

#### Scenario: Pintado de fila por presupuesto no afectado
- **WHEN** una fila tiene `TIENE_PRESUPUESTO_PENDIENTE = 1` (o cualquier otra combinación ya cubierta
  por `GRID_MISTICKETS_ONPINTARCELDA`)
- **THEN** el color de fondo de fila se sigue aplicando exactamente igual que antes de este cambio,
  independientemente del valor de `TIPO_TICKET`
