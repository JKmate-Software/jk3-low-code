## MODIFIED Requirements

### Requirement: Toggle de dos vistas
El formulario SHALL ofrecer un selector de dos vistas tipo toggle ("Prioridad por tickets" /
"Consultar documentación"), con un botón activo resaltado, replicando el mismo patrón de marcado y
clases de botón activo/inactivo que usa `misTicketsInterno` para su selector de vistas. El indicador
de botón activo SHALL desplazarse con una animación de deslizamiento desde la posición del botón
previamente activo hasta la del botón recién seleccionado, replicando el mismo comportamiento de
animación que `misTicketsInterno`, en cada una de las dos instancias del selector presentes en el
formulario (`selector-vistas-dashd`, `selector-periodo-motivo-tickets`).

#### Scenario: Cambio de vista sin recarga
- **WHEN** el usuario hace click en el botón "Consultar documentación" estando en la vista "Prioridad
  por tickets"
- **THEN** se muestra el contenido de la vista "Consultar documentación", el botón
  "Consultar documentación" queda marcado como activo, y la página no recarga

#### Scenario: Vista inicial por defecto
- **WHEN** el usuario abre el formulario por primera vez
- **THEN** la vista "Prioridad por tickets" se muestra activa por defecto

#### Scenario: Animación del indicador en cada instancia del selector
- **WHEN** el usuario hace click en un tab distinto dentro de `selector-vistas-dashd` o dentro de
  `selector-periodo-motivo-tickets`
- **THEN** el indicador de tab activo de esa instancia se desplaza visualmente desde la posición del
  tab previamente activo hasta la del tab recién seleccionado, en vez de aparecer de golpe
