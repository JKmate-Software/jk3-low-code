# contraste-fila-presupuesto Specification

## Purpose

Garantiza que todo elemento con color propio de una fila de `GRID_MISTICKETS` que no pertenece a
ninguna otra capability de este formulario (badge de `ESTADO`, texto de `PRIORIDAD`, número de
ticket, etiquetas genéricas "SIN ASIGNAR") mantenga contraste legible sobre cualquiera de los 4
fondos de fila que puede tomar la grilla según el estado del presupuesto del ticket.

## Requirements

### Requirement: Variante de color del badge de ESTADO y del texto de PRIORIDAD por fondo de fila
El badge de `ESTADO` (color resuelto por el helper global de plataforma `getEstiloEstado`) y el texto
de `PRIORIDAD` (color resuelto por el helper global de plataforma `getEstiloPrioridad`) de cada fila
de `GRID_MISTICKETS` SHALL mostrarse con un color en formato hex (`#rrggbb`) que mantenga contraste
legible contra el fondo de esa fila (`#fffdf0` pendiente, naranja combinado, `#D7FFE5` aprobado,
`#FFE6E5` rechazado, o sin fondo especial), en vez de depender únicamente del color que ya resuelven
esos helpers para un fondo blanco. Cuando el color ya resuelto ofrezca contraste suficiente sobre un
fondo puntual, SHALL conservarse sin introducir una variante innecesaria.

#### Scenario: Badge de ESTADO o texto de PRIORIDAD sin contraste suficiente sobre un fondo recibe variante
- **WHEN** `armarFilasGrilla` arma una fila cuyo fondo resultante hace que el color de `ESTADO` o de
  `PRIORIDAD` resuelto por `getEstiloEstado`/`getEstiloPrioridad` no mantenga contraste legible
- **THEN** ese elemento se muestra con un color en hex distinto, definido para ese fondo puntual y
  documentado en comentario junto al tono de referencia del que se reusa

#### Scenario: Badge de ESTADO o texto de PRIORIDAD con contraste ya adecuado no cambia
- **WHEN** `armarFilasGrilla` arma una fila cuyo fondo resultante no afecta el contraste del color ya
  resuelto por `getEstiloEstado`/`getEstiloPrioridad` (por ejemplo, fondo crema `#fffdf0`)
- **THEN** ese elemento conserva el color que ya resuelve el helper, sin variante adicional

### Requirement: Variante de color del número de ticket por fondo de fila
El número de ticket (`COD_RECLAMO`, hoy con color fijo inline `#1C6EBF`) SHALL mostrarse con un color
en formato hex que mantenga contraste legible contra el fondo de la fila en la que cae, conservando el
color actual cuando ese fondo ya ofrezca contraste suficiente.

#### Scenario: Número de ticket sin contraste suficiente sobre un fondo recibe variante
- **WHEN** una fila de `GRID_MISTICKETS` tiene un fondo donde el color fijo `#1C6EBF` del número de
  ticket no mantiene contraste legible
- **THEN** el número de ticket se muestra con un color en hex distinto, definido para ese fondo
  puntual y documentado en comentario

#### Scenario: Número de ticket con contraste ya adecuado no cambia
- **WHEN** una fila de `GRID_MISTICKETS` tiene un fondo donde el color fijo `#1C6EBF` ya mantiene
  contraste legible
- **THEN** el número de ticket conserva ese color, sin variante adicional

### Requirement: Variante de color de las etiquetas "SIN ASIGNAR" genéricas por fondo de fila
Las etiquetas "SIN ASIGNAR" de las columnas `RESPONSABLE`, `CLIENTE` y `TIPO_SISTEMA` (hoy en clase
`text-primary`, sin relación con ninguna otra capability de este formulario) SHALL mostrarse con un
color en formato hex que mantenga contraste legible contra el fondo de la fila en la que caen,
conservando el color actual cuando ese fondo ya ofrezca contraste suficiente.

#### Scenario: Etiqueta "SIN ASIGNAR" sin contraste suficiente sobre un fondo recibe variante
- **WHEN** una fila de `GRID_MISTICKETS` tiene `RESPONSABLE`, `CLIENTE` o `TIPO_SISTEMA` sin asignar
  sobre un fondo donde el color `text-primary` no mantiene contraste legible
- **THEN** esa etiqueta se muestra con un color en hex distinto, definido para ese fondo puntual y
  documentado en comentario

#### Scenario: Etiqueta "SIN ASIGNAR" con contraste ya adecuado no cambia
- **WHEN** una fila de `GRID_MISTICKETS` tiene `RESPONSABLE`, `CLIENTE` o `TIPO_SISTEMA` sin asignar
  sobre un fondo donde el color `text-primary` ya mantiene contraste legible
- **THEN** esa etiqueta conserva el color `text-primary`, sin variante adicional

### Requirement: Revisión de columnas sin color explícito
Las columnas de `GRID_MISTICKETS` que hoy no tienen ninguna clase ni estilo de color propio (por
ejemplo `ASUNTO`, fechas, `ULTIMA_ACTUALIZACION`) SHALL revisarse visualmente sobre los 4 fondos de
fila. Cuando el color de texto por defecto del tema no mantenga contraste legible sobre alguno de
esos fondos, esa columna SHALL recibir una variante de color en hex para ese fondo puntual,
documentada en comentario.

#### Scenario: Columna sin color explícito pierde contraste en algún fondo
- **WHEN** la revisión visual de una columna sin color explícito muestra que el texto por defecto no
  mantiene contraste legible sobre alguno de los 4 fondos de fila
- **THEN** esa columna recibe, para ese fondo puntual, un color en hex definido y documentado en
  comentario

#### Scenario: Ninguna columna sin color explícito pierde contraste
- **WHEN** la revisión visual de todas las columnas sin color explícito, sobre los 4 fondos de fila,
  no encuentra ninguna combinación con contraste insuficiente
- **THEN** ninguna de esas columnas recibe una variante, y esa revisión queda documentada como hecha
