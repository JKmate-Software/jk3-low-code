**Tarea JKmate:** #6439 -- Orden Médica - Detalle: modal de búsqueda de prácticas (innovamedPracticas) con filtros y paginación

## Why

En el detalle del ABM Orden Médica (`1000010195-ordenmedica`), la práctica hoy es texto libre
(`PRACTICA`, 10001690, "Examen"). La nueva versión toma las prácticas de la función externa
`innovamedPracticas` y guarda su id en `DET_ORDENES_MEDICAS.COD_PRACTICA`, que ya existe. Para eso
hace falta una búsqueda con filtros y paginación, igual que el modal de medicamentos del Recetario.

## What Changes

- **Búsqueda de práctica**:
  - Nuevo INPUT SEARCH `search_practica` ("Práctica", tipo 34, `col-md-4`), primero dentro de los
    inputs del renglón (`CONTROL_FORM_11208987`).
  - Evento `ClickBuscar`: pasa el texto al campo "Buscar" del modal, busca la página 1 y abre el
    modal.
  - Evento `ClickLimpiar`: borra el texto y la práctica elegida.
- **`PRACTICA` (10001690) se oculta pero se mantiene.** No se borra ni se desactiva:
  `btn_seleccionarPractica` le carga el texto elegido, así `BAGREGAR` (`setInsertarDetalleOrdenMedica`)
  sigue grabando la práctica hasta que la tarea del detalle reescriba el alta del renglón.
- **Modal "Buscar práctica"**: un HTMLBOX nuevo en la raíz con prefijo `px`, que solo trae el HTML:
  - filtros Buscar, Categoría y Tipo, de texto libre, y un botón Buscar;
  - grilla con Práctica, Tipo, Categoría y Seleccionar;
  - paginación Anterior/Siguiente con "Página X de Y";
  - zona de mensajes.
- **Lógica del modal en `FORM_SCRIPTS.js`**, con jQuery y prefijo `px`:
  - `buscarPracticas(pagina)` llama a
    `WebserviceJKMT.FuncionExterna('innovamedPracticas', {numeroPagina, search, categoria, tipo}, ...)`.
  - Muestra la grilla y la paginación con `pageInfo` (`numeroPagina`, `cantidadPaginas`,
    `tieneMasResultados`).
  - Muestra los mensajes de sin resultados (incluido el caso de menos de 2 caracteres en
    Buscar) y de error.
  - `btn_seleccionarPractica(obj)`: pone `obj.practica` en `search_practica` y en `PRACTICA`,
    guarda `obj.id` en `_COD_PRACTICA` y el texto en `_PRACTICA`, y cierra el modal. No llama a
    ningún SP de sincronización.
  - `limpiarCampos()` (después de agregar un renglón): también limpia `search_practica`,
    `_COD_PRACTICA` y `_PRACTICA`.

## Capabilities

### New Capabilities
- `ordenmedica/detalle-busqueda-practica`: cómo el detalle del ABM Orden Médica busca y elige una
  práctica en `innovamedPracticas`, con filtros y paginación, y deja su id y su texto listos para
  grabar el renglón.

### Modified Capabilities
(ninguna)

## Impact

- **Código / formulario afectado**: `JK3-ADA/Forms/1000010195-ordenmedica/`:
  - controles `search_practica` y el HTMLBOX del modal;
  - eventos `ClickBuscar`/`ClickLimpiar` de `search_practica`;
  - `eventos/1000010195-FORM_SCRIPTS.js`: funciones del modal, `btn_seleccionarPractica`,
    variables, ocultar `PRACTICA` al cargar y `limpiarCampos()`.
- **Tools MCP para cambio estructural**: `crear_control` (x2), `modificar_control` (`ORDEN`),
  `crear_evento_control` (x2) y `compilar_y_previsualizar`.
- **Cambios de BD**: ninguno. `COD_PRACTICA` ya existe y `setInsertaDetOrMed` ya tiene el parámetro.
- **Dependencias nuevas en `dependencias.json`**: ninguna. `innovamedPracticas` es una función
  externa y no hay SP de sincronización.
- **Consumidores**: no se modifica ningún SP, webservice, browser ni reporte. No aplica
  `JKMT_DONDE_SE_USA`.
- **Fuera de este change (tarea del detalle)**: enviar `COD_PRACTICA` al agregar el renglón, junto
  con el diagnóstico, la cantidad y las observaciones del renglón.
- **Observación fuera de alcance**: el código C# de `innovamedPracticas` (función externa 3) tiene
  un token Bearer escrito en claro. Conviene revisarlo aparte.
