## Purpose

Da forma a la vista "Consultar documentación" del dashboard, con indicadores, filtro y grilla
mockeados, a la espera de que una tarea futura la conecte a datos reales.

## ADDED Requirements

### Requirement: Stat cards de la vista "Consultar documentación"
La vista "Consultar documentación" SHALL mostrar 4 stat cards con el estilo de
`dashboardDesarrollo`, con datos quemados/mock y los siguientes textos:
- "Con guia de usuario": valor "X / Y" + subtexto "Z% de los procesos del sistema"
- "Con guia tecnica": valor "X / Y" + subtexto "Z% de los procesos del sistema"
- "Con video": valor "X / Y" + subtexto "Z% de los procesos del sistema"
- "Sin ninguna documentacion": valor + subtexto "Ni guia publicada ni video"

#### Scenario: Carga de la vista "Consultar documentación"
- **WHEN** el usuario entra a la vista "Consultar documentación"
- **THEN** se muestran los 4 stat cards, cada uno con su título y subtexto exactos, con valores mock

### Requirement: Select de filtro vacío
La vista SHALL mostrar un select de filtro arriba de la grilla, sin opciones cargadas en esta tarea.

#### Scenario: Select sin opciones
- **WHEN** el usuario entra a la vista "Consultar documentación"
- **THEN** se muestra el control de select de filtro, sin ninguna opción cargada

### Requirement: Grilla mock de consulta de documentación
La vista SHALL mostrar una grilla con datos quemados/mock, sin el borde izquierdo de color por
prioridad que sí tiene la grilla de la vista "Prioridad por tickets", con las columnas: Proceso (id +
nombre, con el módulo en texto muted/small debajo, igual formato que la vista "Prioridad por
tickets"), Guía usuario, Guía técnica, Video (mismos badges verde/amarillo/rojo que en la otra vista),
Última actualización, Tickets 30 d (mismo formato de número + flecha de tendencia que en la otra
vista).

#### Scenario: Fila de la grilla mock
- **WHEN** el usuario entra a la vista "Consultar documentación"
- **THEN** la grilla muestra filas con datos mock para las 5 columnas especificadas, sin borde
  izquierdo de color

### Requirement: Paneles de prioridad ausentes en esta vista
La vista "Consultar documentación" SHALL NOT mostrar los paneles "Impacto de lo documentado" ni
"Motivo de los tickets".

#### Scenario: Paneles no visibles en "Consultar documentación"
- **WHEN** el usuario está en la vista "Consultar documentación"
- **THEN** no se muestran los paneles "Impacto de lo documentado" ni "Motivo de los tickets"
