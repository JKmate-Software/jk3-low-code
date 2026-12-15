## Context

Ver proposal.md - Why. Estado actual (2026-10-23):

- **Inputs del renglón** (`CONTROL_FORM_11208987`, dentro de `divDetallesEstudios`):
  1. `PRACTICA` (10001690, `col-md-4`)
  2. `DIAGNOSTICO` (10001691)
  3. `COD_CODIGO_CIE` (10001711)
  4. `DETALLES` (10001692)
  5. HTMLBOX `CONTROL_FORM_10001713`

  `setInsertarDetalleOrdenMedica()` lee `$("#PRACTICA").val()` y valida que no esté vacío.
  `limpiarCampos()` limpia `PRACTICA`, `DIAGNOSTICO`, `COD_CODIGO_CIE` y `DETALLES`.
- **`innovamedPracticas`** (función externa 3, C#):
  - Recibe `{numeroPagina, search, categoria, tipo}` e ignora los filtros vacíos.
  - Con `search` de menos de 2 caracteres devuelve `practicas: []` sin error.
  - Devuelve `{practicas: [{id, practica, tipo, categoria}], pageInfo: {numeroPagina,
    cantidadPaginas, cantidadMaxResultadosXPagina, tieneMasResultados}}`.
- **Modal de medicamentos del Recetario** (`CONTROL_FORM_11258123`): HTML y `<script>` en el
  `TEXTO`, con `document.getElementById`, un callback de error vacío y paginación numerada.
- **Lo que aprendimos con los modales de obra social y diagnóstico**: el `TEXTO` de un HTMLBOX pasa
  por una conversión de secuencias `\uXXXX`, y hay que copiarlo y verificarlo contra la base.

## Goals / Non-Goals

**Goals:**
- Un modal nuevo, más simple que el de medicamentos (Anterior/Siguiente), que respete las
  convenciones de JS: jQuery y errores visibles.
- No romper el alta actual del renglón mientras llega la tarea del detalle.

**Non-Goals:**
- Enviar `COD_PRACTICA` en `setInsertaDetOrMed` o reescribir `setInsertarDetalleOrdenMedica()`
  (tarea del detalle).
- Sincronizar prácticas con una tabla local.
- Combos de categoría y tipo.

## Decisions

- **El HTMLBOX trae solo el HTML. La lógica va en `FORM_SCRIPTS.js`.** Alternativa descartada:
  `<script>` dentro del HTMLBOX, como en el Recetario. Los motivos:
  - `jk3-javascript-conventions` pide las funciones en `SCRIPT` y el DOM con jQuery;
  - se evita la conversión de `\uXXXX` del `TEXTO`;
  - el JS queda en un archivo que se edita y se compara directo.

  El HTML no tiene barras invertidas ni `<script>`.
- **Prefijo `px` para todo lo del modal**, tanto IDs (`pxLookupModal`, `pxSearchField`,
  `pxCategoriaField`, `pxTipoField`, `pxBuscarBtn`, `pxNoticeMount`, `pxRowsMount`, `pxPrevBtn`,
  `pxNextBtn`, `pxPageText`) como funciones (`buscarPracticas`, `pintarPracticas`,
  `pintarPaginacionPracticas`, `avisoPracticas`) y estado (`pxPaginaActual`, `pxCantidadPaginas`,
  `pxTieneMas`, `pxPracticasActuales`). Así no choca con los modales `rs*` (obra social) y `dx*`
  (diagnóstico).
- **El modal se abre con `bootstrap.Modal.getOrCreateInstance($("#pxLookupModal")[0])`**, la misma
  API que usan los modales existentes, pero tomando el elemento con jQuery.
- **Paginación Anterior/Siguiente con "Página X de Y"**, como el mockup. No se hace la numerada del
  Recetario. Anterior se deshabilita si `numeroPagina <= 1`. Siguiente se deshabilita si
  `!tieneMasResultados` o `numeroPagina >= cantidadPaginas`. Los filtros de la última búsqueda se
  guardan, así paginar no depende de lo que el usuario siga escribiendo.
- **Errores visibles**: el `callbackError` de `FuncionExterna` muestra el error en la zona de
  mensajes del modal (`alert-danger`) y deja la grilla con "No fue posible cargar resultados".
  Cuando no hay resultados, el mensaje aclara que Buscar necesita al menos 2 caracteres si el texto
  es más corto.
- **Las filas se arman con texto escapado** (`$("<td>").text(...)`) y el botón Seleccionar con
  `.on("click", ...)` sobre el objeto de la fila. No se arma HTML con concatenación de datos
  externos.
- **`PRACTICA` queda activo pero oculto** (`$("#PRACTICA").parent().hide()` al cargar
  `FORM_SCRIPTS`), y `btn_seleccionarPractica` le carga el texto. Así `setInsertarDetalleOrdenMedica()`
  sigue funcionando sin cambios. Alternativa descartada: `ACTIVO = 0`, porque dejaría `BAGREGAR` sin
  práctica hasta la tarea del detalle.
- **Ubicación**: `search_practica` va en `CONTROL_FORM_11208987` con `col-md-4` y `ORDEN` 1. Los
  demás se corren con `modificar_control`, se relee y se ajusta hasta que queden `search_practica`,
  `PRACTICA` (oculto), `DIAGNOSTICO`, `COD_CODIGO_CIE`, `DETALLES` y el HTMLBOX. El modal va en la
  raíz con `col-md-1`. Como `search_practica` queda dentro de `divDetallesEstudios`, el flujo de
  Generar lo oculta y lo muestra junto con el resto del detalle.

## Risks / Trade-offs

- [El texto de `innovamedPracticas` puede superar los 200 caracteres de `PRACTICA`] →
  `btn_seleccionarPractica` lo recorta a 200 al guardarlo en `_PRACTICA` y en `PRACTICA`. El campo
  `search_practica` muestra el texto completo.
- [Dos fuentes para la práctica mientras no llegue la tarea del detalle (`PRACTICA` oculto y
  `_PRACTICA`)] → Las dos se cargan y se limpian juntas. La tarea del detalle tiene que pasar a usar
  `_COD_PRACTICA`/`_PRACTICA` y puede eliminar `PRACTICA`.
- [La API externa puede tardar] → Mientras busca, la grilla muestra "Buscando prácticas..." y el
  botón Buscar queda deshabilitado.

## Migration Plan

1. Crear `search_practica` y el HTMLBOX, ajustar el orden y crear los eventos.
2. Editar `FORM_SCRIPTS.js` y releerlo en frío.
3. `compilar_y_previsualizar` y verificación.
4. Prueba manual contra `innovamedPracticas`.

Rollback: `eliminar_control` de `search_practica` y del HTMLBOX, y volver `FORM_SCRIPTS.js` a la
copia previa. `PRACTICA` vuelve a verse al quitar la línea que lo oculta.
