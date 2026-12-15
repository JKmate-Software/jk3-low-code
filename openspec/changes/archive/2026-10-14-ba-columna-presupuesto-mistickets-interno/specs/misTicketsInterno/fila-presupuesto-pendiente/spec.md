## ADDED Requirements

### Requirement: Indicador de presupuesto rechazado en PROC_GET_TICKETS_ADMIN_PORTAL
`PROC_GET_TICKETS_ADMIN_PORTAL` SHALL devolver, por cada fila de ticket, un campo booleano
`TIENE_PRESUPUESTO_RECHAZADO` que es verdadero cuando el ticket (`COD_RECLAMO`) tiene al menos un
comprobante de tipo "Presupuesto" asociado (vía `RECLAMOS_COMPROBANTES` → `COMPROBANTES` →
`TIPOS_COMPROBANTES`, con `TIPOS_COMPROBANTES.TIPO_COMPROBANTE = 'Presupuesto'` y
`COMPROBANTES.ANULADO` distinto de 1) cuyo campo `RECLAMOS_COMPROBANTES.APROBADO` indique estado
"rechazado/cancelado" (valor exacto a confirmar contra el modelo de datos real antes de
implementar — ver `design.md`, Open Questions).

#### Scenario: Ticket sin presupuestos asociados
- **WHEN** `PROC_GET_TICKETS_ADMIN_PORTAL` procesa un ticket que no tiene ningún comprobante de
  tipo "Presupuesto" asociado en `RECLAMOS_COMPROBANTES`
- **THEN** la fila devuelta trae `TIENE_PRESUPUESTO_RECHAZADO = false`

#### Scenario: Ticket con presupuestos pero ninguno rechazado
- **WHEN** `PROC_GET_TICKETS_ADMIN_PORTAL` procesa un ticket con uno o más presupuestos asociados y
  ninguno de ellos está en estado "rechazado/cancelado" (por ejemplo, todos pendientes o
  aprobados)
- **THEN** la fila devuelta trae `TIENE_PRESUPUESTO_RECHAZADO = false`

#### Scenario: Ticket con al menos un presupuesto rechazado
- **WHEN** `PROC_GET_TICKETS_ADMIN_PORTAL` procesa un ticket con uno o más presupuestos asociados y
  al menos uno de ellos está en estado "rechazado/cancelado"
- **THEN** la fila devuelta trae `TIENE_PRESUPUESTO_RECHAZADO = true`, sin importar el `ESTADO`
  del ticket (agendado, en curso, finalizado, etc.)

## MODIFIED Requirements

### Requirement: Pintado de fila con presupuesto pendiente en la grilla
La grilla de tickets de `abm/misTicketsInterno` SHALL pintar el fondo de cada fila según la
combinación de `TIENE_PRESUPUESTO_PENDIENTE`, `TIENE_PRESUPUESTO_APROBADO` y
`TIENE_PRESUPUESTO_RECHAZADO` de esa fila, con esta prioridad (de mayor a menor), sin alterar
ningún otro estilo (texto, otras columnas) de la fila:

1. `TIENE_PRESUPUESTO_PENDIENTE = true` (sin importar el valor de los otros dos flags): color
   `#fffdf0`.
2. `TIENE_PRESUPUESTO_PENDIENTE = false`, `TIENE_PRESUPUESTO_APROBADO = true` y
   `TIENE_PRESUPUESTO_RECHAZADO = true` (combinados): color naranja.
3. `TIENE_PRESUPUESTO_PENDIENTE = false`, `TIENE_PRESUPUESTO_APROBADO = true` y
   `TIENE_PRESUPUESTO_RECHAZADO = false`: color verde.
4. `TIENE_PRESUPUESTO_PENDIENTE = false`, `TIENE_PRESUPUESTO_APROBADO = false` y
   `TIENE_PRESUPUESTO_RECHAZADO = true`: color rojo.
5. Los tres flags en `false` (el ticket no tiene ningún presupuesto asociado): sin pintado
   especial, color por defecto de la grilla.

Nota de implementación (ver `design.md` - Decisions): el pintado se dispara desde el evento de
grilla `GRID_MISTICKETS_ONPINTARCELDA` (a nivel de grilla, no por columna puntual) llamando a
`FuncionesGrillas.pintarFila('GRID_MISTICKETS', <color>, fila)` dentro de un `setTimeout(..., 0)`,
mecanismo que sobrevive al paginado nativo de DataTables porque se re-dispara en cada redraw de
página.

#### Scenario: Fila con presupuesto pendiente se resalta
- **WHEN** la grilla de `abm/misTicketsInterno` pinta una fila cuyo registro trae
  `TIENE_PRESUPUESTO_PENDIENTE = true` (independientemente de `TIENE_PRESUPUESTO_APROBADO` y
  `TIENE_PRESUPUESTO_RECHAZADO`)
- **THEN** el fondo de esa fila se pinta con el color `#fffdf0`

#### Scenario: Fila con presupuesto aprobado y rechazado combinados, sin pendiente, se pinta naranja
- **WHEN** la grilla de `abm/misTicketsInterno` pinta una fila cuyo registro trae
  `TIENE_PRESUPUESTO_PENDIENTE = false`, `TIENE_PRESUPUESTO_APROBADO = true` y
  `TIENE_PRESUPUESTO_RECHAZADO = true`
- **THEN** el fondo de esa fila se pinta de color naranja

#### Scenario: Fila con único presupuesto aprobado se pinta verde
- **WHEN** la grilla de `abm/misTicketsInterno` pinta una fila cuyo registro trae
  `TIENE_PRESUPUESTO_PENDIENTE = false`, `TIENE_PRESUPUESTO_APROBADO = true` y
  `TIENE_PRESUPUESTO_RECHAZADO = false`
- **THEN** el fondo de esa fila se pinta de color verde

#### Scenario: Fila con único presupuesto rechazado se pinta rojo
- **WHEN** la grilla de `abm/misTicketsInterno` pinta una fila cuyo registro trae
  `TIENE_PRESUPUESTO_PENDIENTE = false`, `TIENE_PRESUPUESTO_APROBADO = false` y
  `TIENE_PRESUPUESTO_RECHAZADO = true`
- **THEN** el fondo de esa fila se pinta de color rojo

#### Scenario: Fila sin presupuesto pendiente no se resalta
- **WHEN** la grilla de `abm/misTicketsInterno` pinta una fila cuyo registro trae los tres flags
  (`TIENE_PRESUPUESTO_PENDIENTE`, `TIENE_PRESUPUESTO_APROBADO`, `TIENE_PRESUPUESTO_RECHAZADO`) en
  `false`
- **THEN** el fondo de esa fila no se modifica
