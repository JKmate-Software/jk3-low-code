## 1. Relevamiento de otras copias del componente

- [x] 1.1 Buscar, entre los formularios ya montados en esta instancia (`JK3-ADA/Forms/`), otras
  copias del bloque CSS `.selector-mostrar-grupo` / `.selector-mostrar-btn` además de
  `misTicketsInterno` y `dashboardDocumentacionProcesos` (búsqueda puntual acotada, ver
  `design.md` - Risks/Trade-offs). Si aparece alguna, agregar sus tareas de implementación a esta
  misma sección antes de continuar. Si la búsqueda no es concluyente, dejarlo anotado como
  pendiente de confirmar con el desarrollador en el resumen final, en vez de asumir que no hay más.

## 2. Implementación en misTicketsInterno

- [x] 2.1 En `eventos/170421179-FORM_SCRIPTS.js`, agregar al bloque CSS existente de
  `.selector-mostrar-grupo` un elemento indicador posicionado en `absolute` (nueva regla CSS) con
  `transition` sobre `transform`/`left` y `width`, dejando intacto el fondo gris del contenedor y
  sin modificar `.selector-mostrar-btn.active` más que lo necesario para dejar de depender solo del
  `background` para marcar el estado activo.
- [x] 2.2 En la misma edición, declarar (en `SCRIPT`, siguiendo la convención de que los eventos solo
  llaman funciones) una función camelCase que recalcule `left`/`width` del indicador en base a
  `offsetLeft`/`offsetWidth` del `.selector-mostrar-btn` con clase `active`, usando jQuery para el
  acceso al DOM (prohibido `document.getElementById`/`querySelector` por convención JK3), e
  invocarla desde el handler de click existente que cambia la clase `active` (una sola línea de
  llamada, sin inlinear la lógica de posicionamiento en el handler).
- [x] 2.3 Verificar manualmente en el navegador que, al hacer click entre tabs de
  `.selector-mostrar-grupo` en `misTicketsInterno`, el indicador se desliza en vez de aparecer de
  golpe, y que el aspecto general (fondo gris, tipografía, colores) no cambió.
- [x] 2.4 Compilar el formulario con `compilar_y_previsualizar` y releer en frío el `ID` del evento
  modificado en `form.json`/`form.html` para confirmar que el cambio persistió.

## 3. Implementación en dashboardDocumentacionProcesos

- [x] 3.1 En `eventos/170771186-FORM_onLoad.js`, replicar el mismo ajuste de CSS (indicador absoluto +
  transition) hecho en la tarea 2.1, aplicándolo de forma que cubra ambas instancias del selector
  (`selector-vistas-dashd`, `selector-periodo-motivo-tickets`).
- [x] 3.2 Replicar la función de recálculo de posición de la tarea 2.2 (misma lógica, duplicada según
  decisión de `design.md`) e invocarla desde los handlers de click de cada una de las dos instancias
  del selector.
- [x] 3.3 Verificar manualmente en el navegador que el indicador se desliza correctamente en ambas
  instancias del selector (`selector-vistas-dashd` y `selector-periodo-motivo-tickets`) y que el
  resto del dashboard (breadcrumb, título, estilo general) no cambió.
- [x] 3.4 Compilar el formulario con `compilar_y_previsualizar` y releer en frío el `ID` del evento
  modificado en `form.json`/`form.html` para confirmar que el cambio persistió.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar o crear `playwright/specs/misTicketsInterno.spec.js` con un caso que, tras hacer
  click en un tab distinto de `.selector-mostrar-grupo`, verifique que el indicador activo quedó
  posicionado sobre el nuevo tab (por ejemplo, comparando `left`/`offsetLeft` del indicador contra
  el del botón recién activado) y que la clase `active` se movió al botón correcto.
- [x] 4.2 Actualizar o crear `playwright/specs/dashboardDocumentacionProcesos.spec.js` con el mismo
  tipo de caso para `selector-vistas-dashd` y `selector-periodo-motivo-tickets`.

## 5. Verificación manual

- [x] 5.1 Confirmación del desarrollador (con captura o grabación corta) de que el deslizamiento se
  ve correcto en ambos formularios y en las tres instancias del selector en total (una en
  `misTicketsInterno`, dos en `dashboardDocumentacionProcesos`) antes de cerrar la tarea 6778.
