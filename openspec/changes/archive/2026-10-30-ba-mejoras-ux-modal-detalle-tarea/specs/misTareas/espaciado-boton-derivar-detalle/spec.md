## Purpose

Corrige el espaciado visual del botón "Derivar a otro desarrollador" en el panel de Acciones del
modal de detalle de tarea, que hoy se choca con el borde superior del panel.

## ADDED Requirements

### Requirement: Espaciado superior del botón derivar

El botón `#CONTROL_FORM_17042393` ("Derivar a otro desarrollador"), dentro del panel
`CONTROL_FORM_17042385` ("Acciones"), SHALL tener un margen/padding superior que lo separe
visualmente del borde superior del panel, sin chocar ni quedar pegado a él.

#### Scenario: Ver el panel de Acciones
- **WHEN** se abre `#modal-detalle-tarea` y se visualiza el panel "Acciones"
- **THEN** el botón "Derivar a otro desarrollador" muestra un espacio superior consistente con el
  resto de los botones del panel, sin tocar el borde del card
