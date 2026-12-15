# ordenmedica/detalle-busqueda-practica Specification

## Purpose

Define cómo el detalle del ABM Orden Médica (`1000010195-ordenmedica`) busca y elige una práctica en
la función externa `innovamedPracticas`, con filtros y paginación, y deja su id y su texto listos
para grabar el renglón.

## Requirements

### Requirement: Búsqueda de práctica desde el detalle
Los inputs del renglón (`CONTROL_FORM_11208987`) SHALL tener el INPUT SEARCH `search_practica`
("Práctica") en primer lugar. El input de texto libre `PRACTICA` SHALL quedar oculto, sin borrarse.
El evento `ClickBuscar` de `search_practica` SHALL copiar su texto al filtro "Buscar" del modal
(`pxSearchField`), ejecutar la búsqueda en la página 1 y abrir el modal `pxLookupModal`.

#### Scenario: Buscar desde el detalle
- **WHEN** el usuario escribe "eco" en `search_practica` y presiona buscar
- **THEN** se abre `pxLookupModal` con "eco" en el filtro Buscar y la grilla muestra la página 1 que devuelve `innovamedPracticas` para `{numeroPagina: 1, search: "eco"}`

### Requirement: Filtros y llamada a innovamedPracticas
El botón Buscar del modal SHALL llamar a
`WebserviceJKMT.FuncionExterna('innovamedPracticas', {numeroPagina, search, categoria, tipo}, ...)`
con los tres filtros tal como se escribieron. Los vacíos se envían vacíos y la función los ignora.
No SHALL usarse `fetch`, `XMLHttpRequest` ni `$.ajax`.

#### Scenario: Filtrar por categoría y tipo
- **WHEN** el usuario escribe "eco" en Buscar, "Ecografía" en Categoría y "Radiología" en Tipo, y presiona Buscar
- **THEN** se llama a `innovamedPracticas` con `{numeroPagina: 1, search: "eco", categoria: "Ecografía", tipo: "Radiología"}` y la grilla muestra Práctica, Tipo, Categoría y un botón Seleccionar por fila

#### Scenario: Sin resultados
- **WHEN** la función devuelve `practicas` vacío, por ejemplo con un texto de menos de 2 caracteres en Buscar
- **THEN** la grilla muestra un mensaje de que no hay resultados (y que Buscar necesita al menos 2 caracteres si es el caso) y la paginación queda oculta

#### Scenario: Error de la función
- **WHEN** `innovamedPracticas` falla
- **THEN** el modal muestra un mensaje de error con el detalle, en lugar de quedar vacío o en "Cargando"

### Requirement: Paginación
El modal SHALL mostrar "Página X de Y" con `pageInfo.numeroPagina` y `pageInfo.cantidadPaginas`, y
botones Anterior y Siguiente que vuelven a buscar con los mismos filtros en la página anterior o
siguiente. Anterior SHALL estar deshabilitado en la página 1 y Siguiente cuando no haya más páginas
(`tieneMasResultados` falso o página igual a `cantidadPaginas`).

#### Scenario: Avanzar y retroceder
- **WHEN** la búsqueda devuelve la página 1 de 3 y el usuario presiona Siguiente y después Anterior
- **THEN** se muestran la página 2 y después la 1, con los mismos filtros, y en la página 1 Anterior está deshabilitado

#### Scenario: Última página
- **WHEN** se muestra la página 3 de 3
- **THEN** Siguiente está deshabilitado

### Requirement: Selección de práctica sin sincronización
Al presionar Seleccionar, `btn_seleccionarPractica(obj)` SHALL poner `obj.practica` en
`search_practica` y en `PRACTICA`, guardar `obj.id` en `_COD_PRACTICA` y `obj.practica` en
`_PRACTICA`, y cerrar el modal. No SHALL llamar a ningún webservice ni SP.

#### Scenario: Elegir una práctica
- **WHEN** el usuario presiona Seleccionar en "ecografía Doppler bilateral de arterias carótidas" (id 117)
- **THEN** `search_practica` muestra ese texto, `_COD_PRACTICA` vale 117, `_PRACTICA` tiene el texto, el modal se cierra y no se ejecuta ningún webservice

### Requirement: Limpiar la práctica elegida
El evento `ClickLimpiar` de `search_practica` y `limpiarCampos()` SHALL dejar vacíos
`search_practica` y `PRACTICA`, y en `null` `_COD_PRACTICA` y `_PRACTICA`.

#### Scenario: Limpiar con el botón
- **WHEN** el usuario eligió una práctica y presiona el botón limpiar de `search_practica`
- **THEN** el campo queda vacío y no queda ninguna práctica elegida
