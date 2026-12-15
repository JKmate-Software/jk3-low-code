# limpiar-filtros-selects-ajax-editables Specification

## Purpose

Garantiza que, tras usar "Limpiar filtros" en Mis Tickets Interno, los selects AJAX queden vacíos y
listos para buscar/escribir de inmediato, sin requerir una acción manual adicional del usuario.

## Requirements

### Requirement: Limpiar filtros deja los selects AJAX editables
Al presionar `BTN_LIMPIAR` en el formulario `misTicketsInterno`, el sistema SHALL dejar cada uno de
los selects AJAX (`select-prioridad`, `select-responsable`, `select-cliente`, `select-tipo`,
`select_agendado_a`) vacío y en modo editable con foco de escritura activo, de forma equivalente al
resultado de hacer click manual en la "x" de cada select, sin requerir ninguna acción adicional del
usuario.

#### Scenario: Limpiar filtros con un select AJAX aplicado
- **WHEN** el usuario aplicó un filtro por `select-responsable` (u otro select AJAX) y presiona
  `BTN_LIMPIAR`
- **THEN** `select-responsable` queda vacío y el usuario puede escribir/buscar en él de inmediato, sin
  necesitar hacer click en la "x" del select

#### Scenario: Limpiar filtros no rompe el resto del flujo de limpieza
- **WHEN** el usuario presiona `BTN_LIMPIAR` con filtros de fecha, número de ticket, badges de estado
  y selects AJAX aplicados simultáneamente
- **THEN** además de dejar los selects AJAX editables, el sistema limpia correctamente las fechas, el
  input de número de ticket, los badges de estado y la querystring de la URL, y recarga el listado
  vía `cargarTickets`
