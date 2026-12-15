# ver-tarea-asociada-pestana-nueva Specification

## Purpose

Permitir que el usuario consulte el detalle de una tarea asociada sin perder el contexto de la ficha
de ticket interno que está viendo.

## Requirements

### Requirement: Botón ver tarea abre en pestaña nueva
El botón/link "ver" de una tarea asociada en `abm/detalleTicketInterno` SHALL abrir el detalle de la
tarea en una pestaña nueva del navegador (`target="_blank"`), sin reemplazar ni modificar la página
de `detalleTicketInterno` en la pestaña original.

#### Scenario: Click en "ver" de una tarea asociada
- **WHEN** el usuario hace clic en el botón "ver" de una tarea listada en el panel de tareas
  asociadas de `detalleTicketInterno`
- **THEN** se abre una pestaña nueva del navegador con el detalle de esa tarea
- **AND** la página de `detalleTicketInterno` permanece intacta en la pestaña original
