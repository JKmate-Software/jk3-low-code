**Tarea JKmate:** #6176 -- Avatar con iniciales en "Pendientes por responsable" (dashboardTicketsInterno)

## Why

En `abm/dashboardTicketsInterno`, la sección "Pendientes por responsable" identifica a cada
responsable con un punto de color de 10x10px, que no aporta información legible sobre quién es
esa persona. `abm/misTareas` ya resuelve este mismo problema con un avatar circular que muestra
las iniciales del responsable sobre su color de perfil (`getIniciales()` +
`.rounded-circle`). Llevar ese mismo patrón visual a `dashboardTicketsInterno` mejora la
legibilidad sin requerir ningún dato nuevo, porque el webservice `PROC_GET_PEND_X_RESP` ya
devuelve `RESPONSABLE` y `COLOR_PERFIL_JK` por fila.

## What Changes

- En `abm/dashboardTicketsInterno`, reemplazar el `div` de color (10x10px) por fila de la sección
  "Pendientes por responsable" por un avatar circular (~30-38px), con:
  - Fondo = `item.COLOR_PERFIL_JK` (fallback `#3B82F6` si viene nulo/vacío).
  - Texto blanco y en negrita con las iniciales del responsable.
  - Iniciales calculadas con la misma lógica que `getIniciales()` de `abm/misTareas`: primera
    letra de las primeras dos palabras del nombre en mayúscula; si el nombre tiene una sola
    palabra, las primeras 2 letras; `"-"` si no hay responsable o el nombre es "sin asignar".
- Agregar una función `getIniciales(nombre)` propia en
  `eventos/170421174-FORM_SCRIPTS.js` de `dashboardTicketsInterno` (copiando el criterio de
  `abm/misTareas`, sin compartir código entre formularios).
- No se modifica el resto de la fila (nombre, cantidad, botón "Ver").

## Capabilities

### New Capabilities
- `dashboardTicketsInterno/avatar-iniciales-pendientes-responsable`: la sección "Pendientes por
  responsable" muestra un avatar circular con iniciales y color de perfil por responsable, en vez
  del punto de color plano.

### Modified Capabilities
(ninguna: no se modifica el comportamiento de capabilities ya existentes de
`dashboardTicketsInterno`, solo se agrega una nueva)

## Impact

- **Código/formulario afectado**: `abm/dashboardTicketsInterno`
  (`170421174-dashboardTicketsInterno`), función `pendientesPorResponsable(datos)` en
  `eventos/170421174-FORM_SCRIPTS.js` (~línea 123). Es edición de un evento **ya existente**, por
  lo que se edita el `.js` directamente (no requiere tools MCP de estructura).
- **Tools MCP para el cambio estructural**: ninguna — no se crean/modifican controles, columnas
  de grilla ni eventos nuevos. Sí corresponde correr `compilar_y_previsualizar` después de editar
  el `.js`, para que el cambio se refleje en `form.html`.
- **Cambios de BD**: sin cambios de esquema. El webservice `PROC_GET_PEND_X_RESP` ya expone los
  campos necesarios (`RESPONSABLE`, `COLOR_PERFIL_JK`); no se toca el procedure ni el webservice.
- **Dependencias nuevas**: ninguna — no se linkea ningún webservice/browser/reporte adicional en
  `dependencias/dependencias.json`.
