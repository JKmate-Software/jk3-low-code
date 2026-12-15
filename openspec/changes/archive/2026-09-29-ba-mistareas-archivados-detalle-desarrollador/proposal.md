**Tarea JKmate:** #6133 -- misTareas: boton "ver detalle" en modal Archivados + columna Desarrollador solo-admin

## Why

En el modal "Archivados" de `misTareas`, cada fila de `GRID_ARCHIVADOS` solo permite "Desarchivar" -- no
hay forma de ver el detalle de una tarea archivada sin desarchivarla primero. Además, cuando un
administrador usa el filtro de desarrollador para ver tareas de todos, dentro de Archivados no hay
ninguna columna que indique a quién pertenece cada fila, dificultando la identificación.

## What Changes

- Agregar un botón "Ver detalle" en `BTN_ACCIONES` de `GRID_ARCHIVADOS`, ubicado a la izquierda del
  botón "Desarchivar" existente, que reutiliza la función ya existente `verDetalleTarea(codAsignacion)`
  (sin lógica nueva de carga de datos, ya que `window.tareasMap` ya incluye las tareas archivadas).
  El estilo/markup del botón reutiliza el patrón visual ya usado por el botón de ver detalle de
  `GRID_MISTICKETS` en `abm/misTicketsInterno` (`<div class="icon-ellipsis"></div>`, sin el
  comportamiento de abrir en nueva pestaña, que es específico de tickets).
- Agregar una columna nueva "Desarrollador" en `GRID_ARCHIVADOS`, visible únicamente para usuarios
  administradores (`_usuario.ES_ADMIN === 1`), siguiendo el mismo patrón de ocultamiento ya usado para
  `BTN_FILTROS`.

## Capabilities

### New Capabilities
- `misTareas/ver-detalle-archivados`: botón para ver el detalle de una tarea archivada directamente
  desde `GRID_ARCHIVADOS`, reutilizando el modal de detalle ya existente.
- `misTareas/columna-desarrollador-archivados`: columna "Desarrollador" en `GRID_ARCHIVADOS`, visible
  solo para usuarios administradores.

### Modified Capabilities
(ninguna -- no cambia el comportamiento de capabilities ya documentadas, como
`misTareas/filtro-desarrollador-admin`)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`
  (forEach sobre `tareasArchivadas`, líneas ~789-803, dentro de `recargarTareas()`).
- **Tools MCP para el cambio estructural**: `agregar_columna_grilla` sobre `GRID_ARCHIVADOS`
  (`COD_PROCESO_SISTEMA_CONTROL` 170422486) para la columna "Desarrollador"; luego
  `compilar_y_previsualizar` obligatorio. El botón "Ver detalle" es un cambio de JS puro dentro de un
  string HTML ya existente en `FORM_SCRIPTS.js` (columna `BTN_ACCIONES`), no requiere una tool de
  estructura de columna nueva.
- **Cambios de BD**: sin cambios de esquema -- el dato de desarrollador ya lo devuelve
  `GET_ASIGNACION_DESARROLLADORES` (webservice ya linkeado y ya usado por `recargarTareas()`); falta
  confirmar el nombre exacto del campo (ver design.md).
- **Dependencias nuevas**: ninguna -- no se linkea ningún webservice/browser/reporte nuevo, se reusan
  `verDetalleTarea` y `GET_ASIGNACION_DESARROLLADORES`, ya declarados en
  `dependencias/dependencias.json`.
