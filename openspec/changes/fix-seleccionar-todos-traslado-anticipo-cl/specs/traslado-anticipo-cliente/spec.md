## Purpose

Permite seleccionar comprobantes de pago pendientes de anticipo de un cliente y generar los comprobantes de traslado correspondientes, asegurando que la selección visible en pantalla siempre coincida con la selección persistida que efectivamente se procesa.

## ADDED Requirements

### Requirement: Sincronización de la selección "todos" con la base de datos
Cuando el usuario utiliza el control "Seleccionar todos" de la grilla de comprobantes pendientes de traslado, el sistema SHALL persistir el estado de selección (`SELECCION = 1` o `SELECCION = 0`) para todas las filas del filtro activo, de modo que quede en el mismo estado que si el usuario hubiera marcado cada fila individualmente.

#### Scenario: Marcar "Seleccionar todos" persiste la selección de cada fila
- **WHEN** el usuario tilda el checkbox "Seleccionar todos" con filas cargadas en la grilla para un filtro activo
- **THEN** el sistema marca visualmente todos los checkboxes de la grilla y además persiste `SELECCION = 1` en la base de datos para todas las filas de ese filtro

#### Scenario: Destildar "Seleccionar todos" persiste la deselección de cada fila
- **WHEN** el usuario destilda el checkbox "Seleccionar todos" estando previamente todas las filas marcadas
- **THEN** el sistema desmarca visualmente todos los checkboxes de la grilla y además persiste `SELECCION = 0` en la base de datos para todas las filas de ese filtro

### Requirement: El traslado generado incluye todas las filas seleccionadas
Al procesar el traslado, el sistema SHALL generar comprobantes de traslado que incluyan exactamente las filas que el usuario ve marcadas en la grilla al momento de presionar "Procesar", sin excluir silenciosamente ninguna fila marcada por selección individual, múltiple o "todos".

#### Scenario: Procesar traslado después de "Seleccionar todos" incluye todas las filas
- **WHEN** el usuario marca "Seleccionar todos" y luego presiona "Procesar" sin desmarcar ninguna fila
- **THEN** el sistema genera los comprobantes de traslado incluyendo todas las filas que estaban visibles y marcadas en la grilla, sin omitir ninguna
