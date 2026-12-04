# filtro-consultas-fecha-desde Specification

## Purpose

Define desde qué fecha arranca el filtro de consultas de Historias Clínicas
(`1000010192-historias_clinicas`) en CAPS, y qué fecha recibe el webservice al actualizar.

## Requirements

### Requirement: En CAPS "Fecha desde" arranca un año atrás
Con `PRJ_CAPS`, al abrir `1000010192-historias_clinicas` el control `#fecha_desde` SHALL mostrar la
fecha de hoy menos un año, con formato `DD/MM/YYYY`. Al hacer clic en `btnActualizar`, el formulario
SHALL enviar esa fecha (o la que haya elegido el usuario) como `PFECHA_DESDE` (`YYYY-MM-DD`) a
`get_consultas_historia_clinica`, junto con `PCOD_ESPECIALIDAD` y `PCOD_PROFESIONAL` de `selEspecialidad`
y `selProfesional` si tienen valor. La primera carga del historial al abrir el formulario no cambia.

#### Scenario: Apertura en CAPS
- **WHEN** con `PRJ_CAPS` se abre Historias Clínicas el 2026-12-03
- **THEN** `#fecha_desde` muestra `03/12/2025`

#### Scenario: Actualizar sin tocar la fecha
- **WHEN** con `PRJ_CAPS` el usuario hace clic en `btnActualizar` sin cambiar `#fecha_desde`
- **THEN** `get_consultas_historia_clinica` recibe `PFECHA_DESDE` = hoy menos un año y `#datosconsultas` muestra las consultas desde esa fecha, filtradas por profesional y especialidad si están elegidos

#### Scenario: El usuario cambia la fecha
- **WHEN** con `PRJ_CAPS` el usuario elige otra fecha en `#fecha_desde` y hace clic en `btnActualizar`
- **THEN** `PFECHA_DESDE` es la fecha elegida

#### Scenario: Otro cliente
- **WHEN** se abre Historias Clínicas sin `PRJ_CAPS`
- **THEN** `#fecha_desde` no se inicializa con este valor y el comportamiento queda igual que antes del cambio
