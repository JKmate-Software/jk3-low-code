**Tarea JKmate:** #6781 -- Bug: FuncionesGrillas no puede marcar filas seleccionadas por codigo (plugin Select DataTables)

## Why

`FuncionesGrillas.seleccionar(indices, id)` y `FuncionesGrillas.seleccion(idx, id, estado, evento)` tiran una
excepción no capturada (`Cannot read properties of undefined (reading 'style')`, dentro del plugin Select de
DataTables) al intentar marcar programáticamente filas como seleccionadas en una grilla con multiselección
activa, inmediatamente después de `llenarGrilla(id, data)`. La selección manual (click del usuario) funciona
bien para la misma grilla, lo que indica que el estado interno del plugin Select no está listo en el momento
en que la librería compartida invoca `.select()` por código. Esto bloquea cualquier flujo de la plataforma que
necesite precargar selecciones visuales en una grilla multiselección (caso concreto: picker de etiquetas de
`abm/misTareas`, hoy con un workaround de `try/catch` en el formulario consumidor).

## What Changes

- **Desviación respecto al plan original, confirmada por el desarrollador durante la implementación**:
  `cFuncionesGrillas.js` resultó de solo lectura en este checkout (sin tool MCP para escribirlo) -- no se
  modificó `FuncionesGrillas.seleccionar`/`seleccion`. Ver design.md - Addendum para el detalle completo.
- En su lugar, se corrigieron los dos call sites consumidores conocidos en
  `eventos/170421183-FORM_SCRIPTS.js` (`cargarGrillaSelEtiqueta`, `cargarGrillaSelEtiquetasFiltro`): pasan
  a usar `FuncionesGrillas.llenarGrillaConPost(id, data, onComplete)` (ya existente en
  `cFuncionesGrillas.js`, sin modificarlo) en vez de `llenarGrilla` + llamada síncrona a
  `marcarFilasSeleccionadasGrilla`, enganchando esa llamada al evento `init` del DataTable.
- El fix ya **no** queda a nivel de plataforma (cualquier grilla multiselección) como se buscaba
  originalmente -- queda acotado a estos dos consumidores de `misTareas`.
- No se modifica la selección manual (click del usuario), que ya funciona correctamente.

## Capabilities

### New Capabilities
- `misTareas/seleccion-programada-grillas-multiseleccion`: permite marcar filas como seleccionadas por código
  (sin interacción del usuario) en una grilla DataTables con multiselección activa, inmediatamente después de
  cargar sus datos, sin que el plugin Select de DataTables tire una excepción.

### Modified Capabilities
(ninguna -- no hay spec previa sobre selección programática de grillas)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`
  (funciones `cargarGrillaSelEtiqueta` y `cargarGrillaSelEtiquetasFiltro`) -- **no**
  `JK3-ADA/Forms/170421183-misTareas/api/cFuncionesGrillas.js`, que resultó de solo lectura en este
  checkout (ver design.md - Addendum). El try/catch existente en `marcarFilasSeleccionadasGrilla` (workaround
  temporal para JKmate #6773) queda sin uso real (ya no debería lanzar excepción) pero no se removió, por no
  formar parte del alcance de este fix.
- **Tools MCP**: ninguna -- es edición directa de un evento/archivo JS ya existente (`eventos` de JK3),
  permitido sin pasar por tools de estructura.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna -- no se agrega ningún webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`.
- **Alcance reducido respecto al plan original**: el fix no queda a nivel de plataforma
  (`cFuncionesGrillas.js`) sino acotado a los dos consumidores de `misTareas` listados arriba -- cualquier
  otro formulario/control con el mismo patrón (selección programática síncrona justo después de
  `llenarGrilla`) seguiría expuesto al bug.
