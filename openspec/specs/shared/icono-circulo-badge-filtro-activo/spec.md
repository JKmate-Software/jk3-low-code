# shared/icono-circulo-badge-filtro-activo Specification

## Purpose

Unifica el estilo visual de selección de los badges de filtro (`.badge-filtro`) de la Plantilla
compartida `Portal de Tickets`, para que el estado seleccionado (`.badge-filtro.badge-activo`) se
reconozca también por un ícono "x" dentro de un círculo, no solo por color, de forma consistente en
todos los formularios `abm/` que filtran con estos badges. El badge no activo no lleva ícono —
mantiene el estilo que ya tenía.

## Requirements

### Requirement: Círculo de selección en badge de filtro activo

Cuando un `.badge-filtro` tiene además la clase `badge-activo`, el ícono "x" SHALL mostrarse dentro
de un círculo (`rounded-circle`) con fondo blanco, borde del mismo color que el borde actual de
`.badge-activo`, y color de ícono igual al color de texto actual de `.badge-activo`.

#### Scenario: Badge de filtro seleccionado
- **WHEN** se renderiza un `.badge-filtro.badge-activo`
- **THEN** el ícono "x" se ve dentro de un círculo con fondo blanco, borde `#7AABDE` y color de
  ícono `#1C5FAE` (mismos valores que ya usa `.badge-activo` para borde y texto)

### Requirement: Alcance limitado a badges de filtro

El nuevo tratamiento visual (ícono + círculo) SHALL aplicarse únicamente a elementos que combinen
`.badge-filtro` y `.badge-activo`, sin alterar ningún otro uso de `.badge-activo` o de badges de
color por estado/prioridad (`ESTILOS_ESTADO`/`ESTILOS_PRIORIDAD`, `badge(tipo, valor)`) fuera del
contexto de filtro.

#### Scenario: Badge de color por estado/prioridad no afectado
- **WHEN** se renderiza un badge de estado/prioridad que no participa del mecanismo de filtro
  (no tiene la clase `.badge-filtro`)
- **THEN** su estilo visual permanece idéntico al que tenía antes de este cambio
