## ADDED Requirements

### Requirement: Cobertura completa del mapeo valor → clase de badge
El mapeo de la Plantilla SHALL tener una clase `badge-*` asignada para cada valor vigente de
`ESTADOS_RECLAMOS` y de `RESULTADOS_RECLAMOS` (activos e inactivos/legacy que puedan seguir
apareciendo en tickets históricos), sin excepciones.

#### Scenario: Badge de un valor sin mapeo previo
- **WHEN** se pinta un badge para un valor de `ESTADOS_RECLAMOS` o `RESULTADOS_RECLAMOS` que antes
  de este change no tenía clase `badge-*` asignada
- **THEN** el mapeo SHALL devolver una clase `badge-*` definida para ese valor, no el fallback
  genérico (`_default`)

#### Scenario: Badge de un valor legacy/inactivo
- **WHEN** un ticket histórico muestra un badge de un valor marcado inactivo en su catálogo
- **THEN** el mapeo SHALL seguir devolviendo la clase `badge-*` asignada a ese valor

### Requirement: Contraste mínimo legible en las clases badge-*
Ninguna clase `badge-*` usada por badges de estado/prioridad/resultado SHALL tener un contraste tan
bajo entre el texto y su fondo que dificulte la lectura.

#### Scenario: Badge con clase de bajo contraste detectada en el relevamiento
- **WHEN** un badge usa una de las clases `badge-*` identificadas como de bajo contraste durante el
  relevamiento de este change
- **THEN** la clase SHALL quedar, tras este change, con un color de fondo que dé contraste
  suficiente para leer el texto

### Requirement: Badges sin efecto hover
Los badges que usan clases `badge-*` SHALL NOT cambiar de apariencia (color, fondo, borde) al
posicionar el cursor sobre ellos.

#### Scenario: Cursor sobre un badge
- **WHEN** el usuario posiciona el cursor sobre un badge en un listado de tickets
- **THEN** la apariencia del badge SHALL permanecer igual a su estado sin cursor encima
