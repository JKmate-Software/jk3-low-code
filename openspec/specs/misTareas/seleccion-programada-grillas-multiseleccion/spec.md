# misTareas/seleccion-programada-grillas-multiseleccion Specification

## Purpose

Permite marcar filas como seleccionadas por código (sin interacción del usuario) en una grilla
DataTables con multiselección activa de JK3, inmediatamente después de cargar sus datos, sin que
el plugin Select de DataTables lance una excepción.

**Alcance real (ver design.md - Addendum)**: `cFuncionesGrillas.js` resultó de solo lectura en este
checkout, por lo que el fix no pudo aplicarse a nivel de `FuncionesGrillas.seleccionar`/`seleccion` en
general (cualquier grilla de la plataforma). Quedó acotado a los dos consumidores conocidos de
`misTareas` (`grillaSelEtiqueta`, `grillaSelEtiquetasFiltro`), vía `cargarGrillaSelEtiqueta`/
`cargarGrillaSelEtiquetasFiltro` en `eventos/170421183-FORM_SCRIPTS.js`, que ahora usan
`FuncionesGrillas.llenarGrillaConPost` en vez de `llenarGrilla` + llamada síncrona. Los escenarios de
abajo describen el comportamiento observable (sin excepción, fila reflejada en estado y visualmente) tal
como lo ejercitan esos dos consumidores -- no una garantía genérica de la API `FuncionesGrillas` para
cualquier llamador que invoque `seleccionar`/`seleccion` de forma síncrona por su cuenta.

## Requirements

### Requirement: Selección programática sin excepción en los pickers de etiquetas de `misTareas`
Al abrir el picker de etiquetas (`grillaSelEtiqueta`) o el filtro de etiquetas (`grillaSelEtiquetasFiltro`)
de `abm/misTareas` con etiquetas ya asociadas/seleccionadas, el sistema SHALL marcar esas filas como
seleccionadas (vía `cargarGrillaSelEtiqueta`/`cargarGrillaSelEtiquetasFiltro` → `marcarFilasSeleccionadasGrilla`
→ `FuncionesGrillas.seleccion`) sin lanzar ninguna excepción en consola del navegador.

#### Scenario: Abrir el picker de etiquetas con etiquetas ya asociadas
- **WHEN** se abre el picker de etiquetas (`grillaSelEtiqueta`) de una tarea que ya tiene etiquetas
  asociadas
- **THEN** no se lanza ninguna excepción (`Cannot read properties of undefined (reading 'style')` u otra)
  en la consola del navegador

#### Scenario: Abrir el filtro de etiquetas con etiquetas ya seleccionadas
- **WHEN** se abre el filtro de etiquetas (`grillaSelEtiquetasFiltro`) del panel de filtros con etiquetas
  ya seleccionadas previamente
- **THEN** no se lanza ninguna excepción en consola

### Requirement: Fila marcada queda reflejada en el estado de selección de la grilla
Después de una llamada exitosa a `FuncionesGrillas.seleccionar`/`seleccion` sobre una grilla multiselección,
el sistema SHALL reflejar esa fila como seleccionada tanto en el estado interno consultable
(`FuncionesGrillas.seleccionado(id)`) como visualmente (checkbox/clase de selección de DataTables en la fila).

#### Scenario: La fila seleccionada por código aparece en `seleccionado(id)`
- **WHEN** se selecciona por código la fila de índice `idx` en una grilla multiselección `id` mediante
  `FuncionesGrillas.seleccion(idx, id, true, false)`
- **THEN** `FuncionesGrillas.seleccionado(id)` incluye el valor de claves (`_valores`) correspondiente a esa fila

#### Scenario: La fila seleccionada por código se ve marcada visualmente
- **WHEN** se selecciona por código la fila de índice `idx` en una grilla multiselección `id` mediante
  `FuncionesGrillas.seleccion(idx, id, true, false)`
- **THEN** la fila `idx` muestra visualmente el estado de selección (check/clase `selected`) que DataTables
  aplica a una fila seleccionada manualmente

### Requirement: Selección manual no se ve afectada
El comportamiento de selección manual (click del usuario sobre una fila o sobre el checkbox de selección
de una grilla multiselección) SHALL permanecer sin cambios.

#### Scenario: Click manual sigue seleccionando una fila
- **WHEN** el usuario hace click sobre una fila o su checkbox de selección en una grilla con
  `modoMultiseleccion(true, id)` activo
- **THEN** la fila queda seleccionada igual que antes de este cambio, sin ninguna diferencia observable
