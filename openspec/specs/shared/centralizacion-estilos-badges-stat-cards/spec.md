# centralizacion-estilos-badges-stat-cards Specification

## Purpose

Define el comportamiento observable de un mecanismo único del que badges y stat-cards de los
formularios `abm/` obtienen su color/estilo por estado o prioridad, reemplazando los mapeos de
color hardcodeados que hoy existen de forma independiente en cada plantilla.

## Requirements

### Requirement: Fuente única de color para badges y stat-cards
Los badges y stat-cards de los formularios `abm/dashboardDesarrollo`, `abm/dashboardTicketsCliente`,
`abm/dashboardTicketsInterno`, `abm/detalleTicket`, `abm/detalleTicketInterno`, `abm/misTickets`,
`abm/misTicketsInterno` (y cualquier otro formulario `abm/` relevado con badges/stat-cards) SHALL
obtener su color y estilo visual (fondo, texto, borde, ícono) invocando el helper centralizado
(`badge(tipo, valor)` / `statCard(...)`), en vez de un mapeo de color definido de forma
independiente en cada plantilla.

#### Scenario: Cambio de color se refleja en todos los formularios migrados
- **WHEN** se actualiza el color asociado a un estado o prioridad en la fuente centralizada
- **THEN** todos los formularios migrados reflejan ese color sin requerir editar la plantilla de
  cada formulario individualmente

### Requirement: Paridad visual tras la migración
El resultado visual de un badge o stat-card migrado SHALL ser idéntico al que tenía antes de la
migración, salvo que esa combinación estado/prioridad haya sido marcada explícitamente como
inconsistencia de stat-card aprobada durante el relevamiento.

#### Scenario: Badge sin cambios aprobados mantiene su apariencia
- **WHEN** un badge de estado/prioridad migrado al helper centralizado no fue marcado como
  inconsistencia aprobada en el relevamiento
- **THEN** su color y estilo SHALL ser visualmente idéntico al que tenía antes de la migración

#### Scenario: Stat-card con inconsistencia aprobada cambia según lo aprobado
- **WHEN** una stat-card fue marcada en el relevamiento como inconsistencia aprobada para
  corrección
- **THEN** su color y estilo tras la migración SHALL coincidir con el formato aprobado
  explícitamente, no con su apariencia previa

### Requirement: Consistencia de formato entre badges y stat-cards
Para un mismo estado o prioridad, la stat-card y el badge correspondientes SHALL usar la misma
identidad de color (mismo criterio de fondo, texto, borde e ícono), según el formato común
aprobado en el relevamiento.

#### Scenario: Mismo estado, misma identidad visual en badge y stat-card
- **WHEN** un estado o prioridad se representa simultáneamente en un badge (vía `badge(tipo,
  valor)`) y en una stat-card (vía `statCard(...)`) dentro del mismo formulario
- **THEN** ambos SHALL compartir la misma identidad de color para ese estado/prioridad

### Requirement: Sin mapeos de color hardcodeados remanentes
Las plantillas de los formularios migrados SHALL NOT contener colores (hex/nombre) ni mapeos
estado→color o prioridad→color definidos inline, fuera del helper centralizado `badge()`/
`statCard()`.

#### Scenario: Auditoría posterior a la migración no encuentra colores inline
- **WHEN** se audita (grep) el código de un formulario ya migrado buscando colores hex o mapeos
  estado/prioridad→color definidos fuera de `badge()`/`statCard()`
- **THEN** la auditoría SHALL no encontrar ninguna coincidencia

### Requirement: Alta o modificación de un color sin tocar plantillas
El esquema centralizado SHALL permitir agregar un nuevo estado/prioridad o modificar el color de
uno existente sin requerir cambios en el código de las plantillas de los formularios que lo
consumen.

#### Scenario: Alta de un nuevo estado siguiendo la documentación entregada
- **WHEN** se agrega un nuevo estado o prioridad al esquema centralizado siguiendo la
  documentación entregada por este change
- **THEN** los formularios que invocan `badge(tipo, valor)` / `statCard(...)` para ese tipo SHALL
  poder representarlo sin modificar su propio código de plantilla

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
