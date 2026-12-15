## Purpose

Da visibilidad inmediata, desde la grilla de `abm/misTicketsInterno`, a los tickets que tienen un
presupuesto pendiente de aprobación, sin necesidad de abrir el detalle de cada ticket.

## ADDED Requirements

### Requirement: Indicador de presupuesto pendiente en PROC_GET_TICKETS_ADMIN_PORTAL
`PROC_GET_TICKETS_ADMIN_PORTAL` SHALL devolver, por cada fila de ticket, un campo booleano
`TIENE_PRESUPUESTO_PENDIENTE` que es verdadero cuando el ticket (`COD_RECLAMO`) tiene al menos un
comprobante de tipo "Presupuesto" asociado (vía `RECLAMOS_COMPROBANTES` → `COMPROBANTES` →
`TIPOS_COMPROBANTES`, con `TIPOS_COMPROBANTES.TIPO_COMPROBANTE = 'Presupuesto'` y
`COMPROBANTES.ANULADO` distinto de 1) cuyo campo `RECLAMOS_COMPROBANTES.APROBADO` sea `NULL`
("pendiente de aprobación"), usando el mismo criterio que ya aplica el webservice
`PROC_GET_PRES_TICKET_PORTAL` de `abm/detalleTicketInterno`.

#### Scenario: Ticket sin presupuestos asociados
- **WHEN** `PROC_GET_TICKETS_ADMIN_PORTAL` procesa un ticket que no tiene ningún comprobante de
  tipo "Presupuesto" asociado en `RECLAMOS_COMPROBANTES`
- **THEN** la fila devuelta trae `TIENE_PRESUPUESTO_PENDIENTE = false`

#### Scenario: Ticket con presupuestos pero ninguno pendiente
- **WHEN** `PROC_GET_TICKETS_ADMIN_PORTAL` procesa un ticket con uno o más presupuestos asociados y
  ninguno de ellos está en estado "pendiente" (por ejemplo, todos aprobados o rechazados)
- **THEN** la fila devuelta trae `TIENE_PRESUPUESTO_PENDIENTE = false`

#### Scenario: Ticket con al menos un presupuesto pendiente
- **WHEN** `PROC_GET_TICKETS_ADMIN_PORTAL` procesa un ticket con uno o más presupuestos asociados y
  al menos uno de ellos está en estado "pendiente"
- **THEN** la fila devuelta trae `TIENE_PRESUPUESTO_PENDIENTE = true`, sin importar el `ESTADO`
  del ticket (agendado, en curso, finalizado, etc.)

### Requirement: Pintado de fila con presupuesto pendiente en la grilla
La grilla de tickets de `abm/misTicketsInterno` SHALL pintar el fondo de cada fila con el color
`#fffdf0` cuando el valor de `TIENE_PRESUPUESTO_PENDIENTE` de esa fila sea verdadero, sin alterar
ningún otro estilo (texto, otras columnas) de la fila.

Nota de implementación (ver `design.md` - Decisions): el pintado se arma por columna, dentro del
mapeo `armarFilasGrilla` que ya construye el HTML de cada celda antes de insertar la fila -- no pinta
el `<tr>` por fuera después de insertarlo. El resultado observable es el mismo: toda la fila se ve
pintada de borde a borde.

#### Scenario: Fila con presupuesto pendiente se resalta
- **WHEN** la grilla de `abm/misTicketsInterno` pinta una fila cuyo registro trae
  `TIENE_PRESUPUESTO_PENDIENTE = true`
- **THEN** el fondo de esa fila se pinta con el color `#fffdf0`

#### Scenario: Fila sin presupuesto pendiente no se resalta
- **WHEN** la grilla de `abm/misTicketsInterno` pinta una fila cuyo registro trae
  `TIENE_PRESUPUESTO_PENDIENTE = false`
- **THEN** el fondo de esa fila no se modifica
