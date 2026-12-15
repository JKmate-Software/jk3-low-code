**Tarea JKmate:** #6164 -- Ocultar icono de perfil en cards del kanban de abm/misTareas salvo admin viendo todos los desarrolladores

## Why

En el tablero Kanban de `abm/misTareas`, cada card muestra siempre el avatar/icono de perfil del
desarrollador responsable (`construirTarea`), incluso cuando el tablero solo contiene tareas de una
única persona (caso normal: usuario no admin, o admin filtrando por un desarrollador puntual). En
esos casos el icono es ruido visual porque todas las cards ya pertenecen al mismo desarrollador; solo
aporta información cuando el tablero mezcla tareas de varios desarrolladores a la vez, algo que solo
ocurre hoy cuando un admin busca con el filtro "Desarrollador" (`CONTROL_FORM_17042370`) vacío.

## What Changes

- El avatar/icono de perfil de cada card del kanban deja de mostrarse por defecto.
- El icono se muestra únicamente cuando se cumplen ambas condiciones a la vez: `_usuario.ES_ADMIN
  === 1` Y la última búsqueda del tablero se hizo con el filtro de desarrollador vacío (trayendo
  tareas de todos los desarrolladores, ver `misTareas/filtro-desarrollador-admin`).
- No cambia qué desarrollador identifica el icono cuando se muestra (eso ya lo cubre
  `misTareas/responsable-consistente-tarea`), solo si se muestra o no.

## Capabilities

### New Capabilities
- `misTareas/icono-perfil-condicional-admin`: visibilidad condicional del icono de perfil en las
  cards del kanban, mostrándose solo para admin viendo todos los desarrolladores.

### Modified Capabilities

(ninguna -- no cambia ningún requirement existente de `filtro-desarrollador-admin` ni de
`responsable-consistente-tarea`, solo se agrega un requirement nuevo que consume el estado que esas
capabilities ya exponen)

## Impact

- **Código/formulario afectado**: `abm/misTareas` (`JK3-ADA/Forms/170421183-misTareas`) -- evento de
  pintado/template de la card del tablero (`construirTarea`, el mismo punto que ya describe
  `misTareas/responsable-consistente-tarea` y `misTareas/aviso-compromiso-proximo-card`).
- **Tools MCP para el cambio estructural**: ninguna -- es edición de JS de un evento ya existente
  (`eventos/*.js`), no requiere `crear_control`/`modificar_control` ni nuevos controles.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna -- no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`.
