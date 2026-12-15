# mostrar-anio-fecha-agenda-no-actual Specification

## Purpose

Evita la ambigüedad de fecha en el panel "Agenda / planificación" de `abm/misTareas` cuando una
agenda corresponde a un año distinto al actual, mostrando el año junto al día y mes en ese caso.

## Requirements

### Requirement: Año visible en fecha de agenda de año distinto al actual
En `abm/misTareas`, la función `cargarInformacionAgenda(datos)` (evento
`eventos/170421183-FORM_SCRIPTS.js`) SHALL incluir el año en el texto de fecha mostrado para
`FECHA_EVENTO` y `FECHA_HASTA` cuando el año de esa fecha sea distinto al año actual, y SHALL
mantener el formato sin año cuando el año coincide con el actual.

#### Scenario: Agenda del año actual
- **WHEN** `cargarInformacionAgenda(datos)` procesa una agenda cuya `FECHA_EVENTO` pertenece al año
  en curso
- **THEN** el texto de fecha mostrado no incluye el año (ej: "mié 18 nov")

#### Scenario: Agenda de un año distinto al actual
- **WHEN** `cargarInformacionAgenda(datos)` procesa una agenda cuya `FECHA_EVENTO` o `FECHA_HASTA`
  pertenece a un año distinto al año en curso
- **THEN** el texto de fecha mostrado para esa fecha incluye el año (ej: "mar 20 oct 2025")

#### Scenario: Rango de fecha mismo día con año distinto al actual
- **WHEN** `cargarInformacionAgenda(datos)` procesa una agenda cuya `FECHA_EVENTO` y `FECHA_HASTA`
  son el mismo día de un año distinto al actual, y por lo tanto `FECHA_HASTA` se muestra solo como
  hora (`formatearHora`)
- **THEN** `FECHA_EVENTO` igual incluye el año en su texto, sin alterar el texto de hora de
  `FECHA_HASTA`

#### Scenario: Contador y estado vacío del panel no se ven afectados
- **WHEN** se agrega el año al texto de fecha de una o más agendas listadas
- **THEN** el contador de agendas (`#agenda-contador`) y el estado vacío del panel (ver
  `estado-vacio-agenda-planificacion-detalle`) se comportan igual que antes del cambio
