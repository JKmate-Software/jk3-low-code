## ADDED Requirements

### Requirement: Scroll contenido en el picker de etiquetas

El scroll vertical de la grilla del picker de etiquetas (`#modal-select-etiqueta`) SHALL quedar
contenido dentro de `.dataTables_scrollBody` (altura fija de `50vh`), sin que el modal
`#modal-select-etiqueta` crezca más allá de su tamaño definido.

#### Scenario: Scroll contenido dentro de la grilla
- **WHEN** el usuario hace scroll sobre el contenido de la grilla dentro de `#modal-select-etiqueta`
- **THEN** el scroll se desplaza dentro de `.dataTables_scrollBody` (altura fija `50vh`) y el modal
  completo no cambia de tamaño
