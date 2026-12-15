## 1. Función compartida de mensaje "sin resultados"

- [x] 1.1 En `eventos/170771186-FORM_onLoad.js`, portar una función `camelCase` (p.ej.
  `mostrarMensajeSinResultadosGrilla(cantResultados, grid, mensaje)`) basada en `mostrarMensajeVacio`
  de `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` (líneas ~908-953), usando jQuery
  exclusivamente (`$('#' + grid)`, nunca `document.getElementById`/selectores globales como
  `.dataTables_scroll` suelto). Verificar leyendo el `.js` resultante que la función: limpia
  `.mensaje-sin-resultados` existente antes de reevaluar, pinta de inmediato si `.dataTables_scroll`
  ya existe en el DOM, y solo si no existe espera una vez `.one('draw.dt', ...)`.

## 2. Integración en GRID_PRIORIDAD_DOC_PROC

- [x] 2.1 Invocar la función del paso 1.1 con `'GRID_PRIORIDAD_DOC_PROC'` y el texto "No se
  encontraron procesos." en el callback de éxito de `PROC_GET_PROCESOS_DASHD`, inmediatamente
  después de `FuncionesGrillas.llenarGrilla(...)`. Verificar que el mensaje de error existente
  (`BSAlert('Error al cargar...')`) no se modifica.
- [x] 2.2 Bindear `search.dt` sobre `GRID_PRIORIDAD_DOC_PROC` para reevaluar el mensaje al filtrar con
  `BUSCAR_PRIORIDAD_DASHD` (mismo patrón que `plantilla.js` líneas ~984-994). Verificar manualmente
  que al tipear un filtro sin coincidencias aparece el mensaje y al borrarlo desaparece.

## 3. Integración en GRID_CONSULTAR_DOC_PROC

- [x] 3.1 Invocar la función del paso 1.1 con `'GRID_CONSULTAR_DOC_PROC'` y el texto "No se
  encontraron procesos." en el callback de éxito de `PROC_GET_DOC_PROCESOS_DASHD`, dentro de
  `cargarGrillaConsultarDocSiHaceFalta`, inmediatamente después de
  `FuncionesGrillas.llenarGrilla(...)`.
- [x] 3.2 Bindear `search.dt` sobre `GRID_CONSULTAR_DOC_PROC` para reevaluar el mensaje al filtrar con
  `BUSCAR_CONSULTAR_DOC_DASHD`. Verificar manualmente que al tipear un filtro sin coincidencias
  aparece el mensaje y al borrarlo desaparece.

## 4. Compilación y verificación cruzada

- [x] 4.1 Ejecutar `compilar_y_previsualizar` tras los cambios del `.js` (obligatorio según protocolo
  del repo, aunque sea edición de un evento ya existente) y confirmar `exitoso: true`.
- [x] 4.2 Verificación manual: con ambas grillas visibles/cargadas a la vez, confirmar que forzar 0
  filas en una (vía filtro) no hace aparecer ni desaparecer el mensaje de la otra — pedir
  confirmación del desarrollador (captura o descripción explícita de lo visto).

## 5. Testing automatizado (Playwright)

- [x] 5.1 En `playwright/specs/dashboardDocumentacionProcesos.spec.js` (crear si no existe), agregar
  casos: `GRID_PRIORIDAD_DOC_PROC` muestra "No se encontraron procesos." cuando el filtro de
  `BUSCAR_PRIORIDAD_DASHD` no matchea ninguna fila, y el mensaje desaparece al limpiar el filtro.
- [x] 5.2 Agregar el mismo par de casos para `GRID_CONSULTAR_DOC_PROC` con `BUSCAR_CONSULTAR_DOC_DASHD`.
- [x] 5.3 Agregar un caso que confirme que, con ambas grillas con datos, ningún mensaje de sin
  resultados está presente en el DOM.
