# nombre-visible-browser-busqueda Specification

## Purpose

Permite identificar cada registro de `PROYECTOS_SPRINTS` (tabla real del proceso
`abm/sprints_tareas_actividades`, según `PROCESOS_SISTEMAS.NOMBRE_TABLA`) en el browser de
búsqueda del formulario, mostrando su `DESCRIPCION` además del `NRO_REGISTRO`, en vez de obligar
al usuario a abrir registros al azar para reconocerlos.

## Requirements

### Requirement: Columna descriptiva en el browser de búsqueda
El browser de búsqueda (tabla `#tabla-brw-abm`, pintada por `ABMForm.buscar()` dentro del panel
"Filtros"/"Registros" inline de la página — el template real de este formulario no usa el modal
`#modal-brw-abm`, que está comentado/sin uso) del proceso `abm/sprints_tareas_actividades` SHALL
mostrar una columna con el valor de `DESCRIPCION` de `PROYECTOS_SPRINTS` (etiquetada "NOMBRE"),
además de `NRO_REGISTRO`, para cada fila devuelta por el método `buscar()` de `api/cABMForm.js`.

#### Scenario: Abrir el browser de búsqueda con resultados
- **WHEN** el usuario abre el browser de búsqueda de `abm/sprints_tareas_actividades` y existen
  registros en `PROYECTOS_SPRINTS` que matchean la búsqueda
- **THEN** la tabla `#tabla-brw-abm` muestra, para cada fila, el `NRO_REGISTRO` y el valor de
  `DESCRIPCION` del registro correspondiente

#### Scenario: Registro sin descripción cargada
- **WHEN** un registro de `PROYECTOS_SPRINTS` tiene `DESCRIPCION` nula o vacía
- **THEN** la fila correspondiente se muestra igual en `#tabla-brw-abm`, con la celda de
  descripción vacía, sin romper el renderizado de la tabla ni del resto de las filas

### Requirement: Selección de registro sin cambios de comportamiento
La función `seleccionar()` de `api/cABMForm.js`, invocada desde una fila de `#tabla-brw-abm`,
SHALL seguir identificando y cargando el registro elegido por su `NRO_REGISTRO`, sin que la
columna descriptiva agregada altere ese comportamiento.

#### Scenario: Seleccionar un registro desde el browser con la columna nueva
- **WHEN** el usuario hace clic en una fila de `#tabla-brw-abm` que ahora incluye la columna de
  descripción
- **THEN** `seleccionar()` carga el mismo registro que cargaría antes del cambio, identificado por
  `NRO_REGISTRO`
