# estilo-boton-ver-mas-detalle Specification

## Purpose

Rediseña visualmente el botón "Ver más" del modal de detalle de tarea para que se vea más
minimalista, sin alterar su comportamiento de expandir/colapsar.

## Requirements

### Requirement: Estilo minimalista del botón "Ver más"

Los botones con clase `.btn-vermas` (usados en `#descripcion-ticket` y
`#contenedor-adjuntos-ticket`, invocando `verMas(this)`) SHALL usar un estilo visual más
minimalista (`btn btn-link btn-sm text-secondary w-100`) que el anterior
`btn btn-outline-secondary w-100`, manteniendo exactamente el mismo comportamiento de
expandir/colapsar provisto por `verMas()`/`actualizarBotonesVerMas()`.

#### Scenario: Expandir contenido con el nuevo estilo
- **WHEN** el usuario hace click en un botón `.btn-vermas`
- **THEN** el contenido asociado (`data-target`) se expande o colapsa exactamente igual que antes
  del cambio de estilo, sin ningún cambio funcional
