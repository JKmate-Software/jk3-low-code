# detalle_ticket/placeholder-adjuntos-comentario Specification

## Purpose

Deja explícito en el propio control que el textarea de comentario de `detalleTicket` acepta pegar
adjuntos con Ctrl+V, para que el usuario descubra esa funcionalidad sin depender de documentación
externa.

## Requirements

### Requirement: Placeholder de `textarea-comentario` menciona pegar adjuntos

El sistema SHALL mostrar en `#textarea-comentario` de `detalleTicket` (`COD_PROCESO_SISTEMA_CONTROL`
17042347) un placeholder que indique que se puede escribir una respuesta o consulta, o pegar
adjuntos con Ctrl+V.

#### Scenario: Textarea de comentario vacío

- **WHEN** el usuario abre `detalleTicket` y el campo `#textarea-comentario` está vacío
- **THEN** el placeholder visible es "Escribí tu consulta o pegá adjuntos (Ctrl+V)..."
