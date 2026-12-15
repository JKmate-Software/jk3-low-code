## REMOVED Requirements

### Requirement: Año visible en badge de fecha del chat de año distinto al actual
**Reason**: El badge flotante `#badge-fecha-chat` generaba confusión; se reemplaza por mostrar el
año directamente en la fecha inline de cada hito del chat.
**Migration**: Ver la nueva capability `detalle_ticket_interno/anio-fecha-inline-hito-chat`
(`ADDED`) — el año de un hito de otro año ahora se ve en su propia fecha inline, no en un badge
flotante aparte.

En `abm/detalleTicketInterno`, la función `formatearFechaBadge(fechaRaw)` (evento
`eventos/170421176-FORM_SCRIPTS.js`), invocada desde `actualizarBadgeFechaSegunScroll()` para
actualizar `#badge-fecha-chat`, SHALL incluir el año en el texto devuelto cuando la fecha
procesada pertenezca a un año distinto al año en curso, y SHALL mantener el formato sin año cuando
el año coincide con el actual.

#### Scenario: Mensaje visible del año actual
- **WHEN** `actualizarBadgeFechaSegunScroll()` determina que el mensaje visible del chat tiene una
  `data-fecha-hito` perteneciente al año en curso
- **THEN** `#badge-fecha-chat` muestra la fecha sin el año (ej: "18 de noviembre")

#### Scenario: Mensaje visible de un año distinto al actual
- **WHEN** `actualizarBadgeFechaSegunScroll()` determina que el mensaje visible del chat tiene una
  `data-fecha-hito` perteneciente a un año distinto al año en curso
- **THEN** `#badge-fecha-chat` muestra la fecha con el año incluido al final (ej: "18 de noviembre
  2025")
