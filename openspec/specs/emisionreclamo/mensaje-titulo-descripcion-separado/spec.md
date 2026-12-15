# mensaje-titulo-descripcion-separado Specification

## Purpose

Define el formato del mensaje grabado del reclamo en `obtenerparametrada(codResultadoReclamo)`, de modo que título y descripción queden en líneas separadas y etiquetadas en vez de concatenadas en una sola línea.

## Requirements

### Requirement: Título y descripción en líneas separadas y etiquetadas
`obtenerparametrada(codResultadoReclamo)` SHALL armar la línea de descripción con el prefijo `Descripcion: ` antes de agregarla al array `mensaje`, de forma que el mensaje grabado resultante (tras `.join("\n")`) muestre `Titulo: <titulo>` y `Descripcion: <descripcion>` en líneas separadas.

#### Scenario: Título y descripción con valores de ejemplo
- **WHEN** se graba un reclamo con título "abc" y descripción "123"
- **THEN** el mensaje grabado contiene las líneas `Titulo: abc` y `Descripcion: 123` separadas por un salto de línea, y no `Titulo: abc 123` en una sola línea
