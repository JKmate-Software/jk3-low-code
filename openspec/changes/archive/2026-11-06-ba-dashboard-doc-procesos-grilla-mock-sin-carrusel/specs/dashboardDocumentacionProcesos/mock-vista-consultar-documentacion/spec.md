## MODIFIED Requirements

### Requirement: Grilla mock de consulta de documentación
La vista SHALL mostrar una grilla con datos quemados/mock, sin el borde izquierdo de color por
prioridad que sí tiene la grilla de la vista "Prioridad por tickets", con las columnas: Proceso (id +
nombre, con el módulo en texto muted/small debajo, igual formato que la vista "Prioridad por
tickets"), Guía usuario, Guía técnica, Video (texto coloreado sin badge ni fondo, mismas clases
`text-success`/`text-warning`/`text-danger` que en la otra vista), Última actualización, Tickets 30 d
(mismo formato de número + flecha de tendencia que en la otra vista).

#### Scenario: Fila de la grilla mock
- **WHEN** el usuario entra a la vista "Consultar documentación"
- **THEN** la grilla muestra filas con datos mock para las 5 columnas especificadas, sin borde
  izquierdo de color, y con el estado de documentación como texto coloreado sin badge
