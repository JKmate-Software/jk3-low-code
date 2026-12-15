## Purpose

Define el comportamiento observable de un mecanismo único del que badges y stat-cards de los
formularios `abm/` obtienen su color/estilo por estado o prioridad, reemplazando los mapeos de
color hardcodeados que hoy existen de forma independiente en cada plantilla.

## ADDED Requirements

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
