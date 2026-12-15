**Tarea JKmate:** #6407 -- Ajustar campos de Desarrollador/Responsable en panel y modal de abm/misTareas

## Why

En el detalle de tarea de `abm/misTareas` (`170421183-misTareas`), el panel de datos no muestra el
desarrollador actualmente asignado (`COD_DESARROLLADOR_ACTUAL`) -- solo creador, modificador y
responsable -- y el select "Desarrollador *" del modal de editar/crear muestra como texto visible el
nombre de quien modificó la tarea (`DESARROLLADOR_MOD`) en lugar del desarrollador actual que
efectivamente guarda (`DESARROLLADOR_ACTUAL`), aunque el valor persistido (`COD_DESARROLLADOR`) sí es
correcto. Esto genera una etiqueta visualmente inconsistente con el dato real que se está por guardar.

## What Changes

- Panel de detalle de tarea (`verDetalleTarea`, HTML embebido en `CONTROL_FORM_17042392`): se agrega
  un nuevo campo "Desarrollador" entre "Desarrollador modifica" y "Responsable", que muestra
  `DESARROLLADOR_ACTUAL`.
- Modal de editar/crear tarea: se corrige el texto visible del select "Desarrollador *"
  (`#selDesAEA_JKSEARCH`) para que muestre `DESARROLLADOR_ACTUAL` en vez de `DESARROLLADOR_MOD`. El
  valor persistido (`#selDesAEA` -> `COD_DESARROLLADOR`, que ya corresponde a
  `COD_DESARROLLADOR_ACTUAL`) no cambia.
- El campo "Responsable" del panel (`#responsable-ticket`) y el select "Responsable *"
  (`#selDesResAEA`/`#selDesResAEA_JKSEARCH`) ya usan `COD_DESARROLLADOR_RESP`/`DESARROLLADOR_RESP`
  correctamente (capability `misTareas/responsable-consistente-tarea`, ya implementada) -- no
  requieren cambios.

## Capabilities

### New Capabilities
- `misTareas/campo-desarrollador-actual-detalle`: nuevo campo "Desarrollador" en el panel de detalle
  de tarea y corrección del texto visible del select "Desarrollador *" del modal, ambos mostrando
  consistentemente `DESARROLLADOR_ACTUAL`.

### Modified Capabilities
(ninguna -- `misTareas/responsable-consistente-tarea` ya cubre el campo "Responsable" y no cambia)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`
  (función `verDetalleTarea`, líneas ~507 y ~550-552).
- **Tools MCP para el cambio estructural**: `modificar_control` sobre `CONTROL_FORM_17042392`
  (propiedad `TEXTO`, HTMLBOX del panel de detalle) para insertar la nueva fila "Desarrollador"; el
  evento `.js` ya existente se edita directo en `/eventos/` (no requiere `crear_evento_*`).
- **Cambios de BD**: sin cambios de esquema -- `GET_ASIGNACION_DESARROLLADORES` ya devuelve
  `DESARROLLADOR_ACTUAL`/`COD_DESARROLLADOR_ACTUAL` y `DESARROLLADOR_RESP`/`COD_DESARROLLADOR_RESP`;
  `UDP_ASIGNACION_JK3`/`SET_ASIGNACION_JK3` ya reciben `COD_DESARROLLADOR_RESP`. No se necesita ningún
  script en `db-scripts/`.
- **Dependencias nuevas**: ninguna -- los webservices ya usados (`GET_ASIGNACION_DESARROLLADORES`,
  `UDP_ASIGNACION_JK3`, `SET_ASIGNACION_JK3`) ya están declarados en `dependencias/dependencias.json`.
