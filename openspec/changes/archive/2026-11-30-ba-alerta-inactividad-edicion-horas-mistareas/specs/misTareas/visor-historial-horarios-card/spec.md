## ADDED Requirements

### Requirement: Distinción visual de registros editados manualmente

Cuando `GET_HORARIOS_ASIGNACION` devuelve un registro con `ES_EDITADO_MANUAL = 1`,
`visorHistorial()` SHALL distinguir ese card de los generados por inicio/pausa automáticos
(estilo/color/ícono/etiqueta "Editado") y SHALL mostrar el texto de `MOTIVO_EDICION_MANUAL` dentro
del card.

#### Scenario: Card de un registro editado manualmente

- **WHEN** un registro de horario tiene `ES_EDITADO_MANUAL` igual a `1`
- **THEN** el card correspondiente en `#contenedor-historial` muestra la etiqueta/ícono "Editado" y
  el texto de `MOTIVO_EDICION_MANUAL`, distinguible a simple vista de los cards normales

#### Scenario: Card de un registro sin edición manual

- **WHEN** un registro de horario tiene `ES_EDITADO_MANUAL` igual a `0` o nulo
- **THEN** el card se renderiza igual que hoy, sin la etiqueta/ícono "Editado" ni el bloque de motivo
  de edición
