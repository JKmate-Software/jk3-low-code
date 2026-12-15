**Tarea JKmate:** #6143 — Color de perfil fijo por usuario, propagado a chats/avatares de tickets y tareas

## Why

Hoy el sistema no distingue visualmente a los usuarios: en varios puntos de tickets y tareas se
muestra un círculo azul genérico en vez de un indicador propio de cada usuario, lo que dificulta
reconocer de un vistazo quién es quién en chats y listados.

## What Changes

- Nueva regla de asignación automática de color de perfil por usuario, tomada de una paleta fija de
  32 colores mediante un mecanismo de "rondas": dentro de una ronda se sortea entre los colores aún
  no usados en esa ronda; al agotarse los 32 colores se abre una ronda nueva con los 32 disponibles
  de nuevo, repitiendo el mecanismo — esto mantiene el reparto parejo entre usuarios a medida que se
  suman más usuarios que colores.
- La asignación ocurre al crearse el usuario, o al detectar un usuario existente sin color cargado
  (backfill / primer uso, a definir en design.md).
- El color, una vez asignado, es inmutable: no se reasigna aunque se vuelva a correr el proceso de
  asignación para otros usuarios, y no hay edición manual por parte del usuario (fuera de alcance).
- Dónde persistir el color queda abierto para design.md — el solicitante sugirió un campo nuevo en
  la tabla de usuarios, pero deja la decisión final al análisis técnico (ver Impact).
- Reemplazo del indicador azul genérico por el color propio del usuario en 6 puntos de UI:
  - ABM / detalle de ticket.
  - Chat de ticket interno.
  - Chat de la tarea.
  - Círculo de "pendientes por responsable".
  - Card de usuario en "Mis tareas".
  - Indicador de usuario en "Otras tareas del ticket".

## Capabilities

### New Capabilities
- `usuarios/color-perfil-fijo-usuario`: asignación automática, inmutable y pareja (por rondas sobre
  una paleta fija de 32 colores) de un color de perfil por usuario, y su propagación como indicador
  visual en los 6 puntos de tickets/tareas que hoy muestran un círculo azul genérico.

### Modified Capabilities
<!-- Ninguna: no hay spec existente que ya describa el indicador de usuario como círculo azul
     genérico, así que este cambio no modifica un requirement ya spec'eado — es comportamiento
     nuevo. -->

## Impact

- **Código/app afectada:** la app de tickets/tareas de JKMate (chats, ABM de tickets, "Mis tareas",
  "pendientes por responsable") **sí es un conjunto de formularios Low-Code de `JK3-ADA/Forms/`**
  (corrección durante la implementación — esta sección decía lo contrario, ver design.md):
  `170421174-dashboardTicketsInterno`, `170421176-detalleTicketInterno`, `170421168-detalleTicket`,
  `170421183-misTareas`.
- **Tools MCP:** sí aplica para la sección 2 (frontend) — `modificar_control`/edición directa de
  `eventos/*.js` sobre los 4 formularios de arriba, con `compilar_y_previsualizar` tras cada tanda.
- **Cambios de BD:** sí, probablemente requiere una columna nueva (o tabla aparte) para persistir el
  color fijo del usuario — alcance exacto a definir en design.md. Como el cambio no pertenece a un
  único formulario Low-Code sino a la tabla de usuarios compartida por toda la app de tickets/tareas,
  no hay una carpeta `db-scripts/<Formulario>/` obvia donde ubicar el script (caso "toca más de un
  formulario" de `db-scripts/README.md`) — queda pendiente de confirmar con el desarrollador dónde
  ubicarlo antes de escribirlo (ver tasks.md).
- **Dependencias nuevas:** ninguna esperada sobre `dependencias/dependencias.json` (ese catálogo es
  específico de formularios JK3-ADA; no aplica a esta app).
