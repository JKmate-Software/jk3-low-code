# detalle_ticket_interno/placeholder-adjuntos-comentario Specification

## Purpose

Deja explícito en los propios controles que los textarea de comentario (al cliente e interno) de
`detalleTicketInterno` aceptan pegar adjuntos con Ctrl+V, para que el usuario descubra esa
funcionalidad sin depender de documentación externa.

## Requirements

### Requirement: Placeholder de `textarea-comentario` (comentario al cliente) menciona pegar adjuntos

El sistema SHALL mostrar en `#textarea-comentario` de `detalleTicketInterno`
(`COD_PROCESO_SISTEMA_CONTROL` 17042346) un placeholder que indique que se puede escribir una
respuesta o consulta, o pegar adjuntos con Ctrl+V.

#### Scenario: Textarea de comentario al cliente vacío

- **WHEN** el usuario abre `detalleTicketInterno` y el campo `#textarea-comentario` está vacío
- **THEN** el placeholder visible es "Escribí tu consulta o pegá adjuntos (Ctrl+V)..."

### Requirement: Placeholder de `textarea-comentario-interno` menciona pegar adjuntos

El sistema SHALL mostrar en `#textarea-comentario-interno` de `detalleTicketInterno`
(`COD_PROCESO_SISTEMA_CONTROL` 17042348) el mismo placeholder usado en `#textarea-comentario`,
indicando que se puede escribir una respuesta o consulta, o pegar adjuntos con Ctrl+V.

#### Scenario: Textarea de comentario interno vacío

- **WHEN** el usuario abre `detalleTicketInterno` y el campo `#textarea-comentario-interno` está
  vacío
- **THEN** el placeholder visible es "Escribí tu consulta o pegá adjuntos (Ctrl+V)..."
