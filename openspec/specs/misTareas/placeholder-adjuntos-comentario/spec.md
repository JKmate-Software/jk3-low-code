# misTareas/placeholder-adjuntos-comentario Specification

## Purpose

Deja explícito en el propio control que el textarea de comentario interno de `misTareas` acepta
pegar adjuntos con Ctrl+V, para que el usuario descubra esa funcionalidad sin depender de
documentación externa.

## Requirements

### Requirement: Placeholder de `textarea-comentario` menciona pegar adjuntos

El sistema SHALL mostrar en `#textarea-comentario` de `misTareas` (`COD_PROCESO_SISTEMA_CONTROL`
17042389) un placeholder que indique que se puede escribir una respuesta o consulta, o pegar
adjuntos con Ctrl+V.

#### Scenario: Textarea de comentario interno vacío

- **WHEN** el usuario abre el detalle de una tarea en `misTareas` y el campo
  `#textarea-comentario` está vacío
- **THEN** el placeholder visible es "Escribí tu consulta o pegá adjuntos (Ctrl+V)..."
