**Tarea JKmate:** #6310 -- Pintar fila de grilla con presupuesto pendiente en misTicketsInterno

## Why

Hoy, si un ticket tiene un presupuesto pendiente de aprobación, esa información solo es visible
entrando al detalle del ticket (`abm/detalleTicket`). En la grilla de `abm/misTicketsInterno` el
usuario interno no tiene ninguna señal de que un ticket listado (en cualquier estado: agendado, en
curso, etc.) tiene un presupuesto esperando aprobación, por lo que debe abrir cada ticket uno por
uno para descubrirlo. Se necesita que esa señal sea visible de un vistazo en la grilla.

## What Changes

- `PROC_GET_TICKETS_ADMIN_PORTAL` devuelve un nuevo campo booleano (`TIENE_PRESUPUESTO_PENDIENTE`)
  por cada fila, calculado contra `PRESUPUESTOS`/`DET_PRESUPUESTOS` con el mismo criterio de
  "pendiente" que ya usa `abm/detalleTicket`.
- La grilla de tickets de `abm/misTicketsInterno` pinta el fondo de la fila con `#fffdf0` cuando
  `TIENE_PRESUPUESTO_PENDIENTE` es verdadero, sin importar el `ESTADO` del ticket.

## Capabilities

### New Capabilities
- `misTicketsInterno/fila-presupuesto-pendiente`: pintado de fondo de fila en la grilla de tickets
  cuando el ticket tiene al menos un presupuesto pendiente de aprobación.

### Modified Capabilities
(ninguna -- las capabilities existentes de `misTicketsInterno` no definen requisitos sobre esta
señal visual; esta es una capability nueva)

## Impact

- **Formulario afectado**: `misTicketsInterno` (`170421179-misTicketsInterno`,
  `abm/misTicketsInterno`) -- ruta `JK3-ADA/Forms/170421179-misTicketsInterno/`.
- **Tools MCP para el cambio estructural**: evento de grilla (`ONPINTARCELDA`/`FuncionesGrillas`)
  del browser que alimenta la grilla de tickets -- si el evento ya existe, se edita el `.js` en
  `eventos/` directamente (igual se requiere `compilar_y_previsualizar` después); si no existe, se
  crea con `crear_evento_columna_grilla`/`crear_evento_control` según corresponda.
- **Cambios de BD**: modificación del stored procedure `PROC_GET_TICKETS_ADMIN_PORTAL` para sumar
  el campo `TIENE_PRESUPUESTO_PENDIENTE` -- es DDL (ALTER PROCEDURE), va a
  `db-scripts/misTicketsInterno/pendientes/` según el protocolo del repo, no se ejecuta directo.
- **Dependencias nuevas**: ninguna -- el webservice que ya expone `PROC_GET_TICKETS_ADMIN_PORTAL` a
  la grilla sigue siendo el mismo, solo cambia su contrato de salida (columna nueva).
