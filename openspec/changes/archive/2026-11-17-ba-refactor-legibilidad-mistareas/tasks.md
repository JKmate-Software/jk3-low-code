## 1. Relevamiento y entregable previo

- [x] 1.1 Relevar `eventos/*.js` del formulario misTareas (170421183) buscando malas prácticas
      más allá de lo ya identificado en la tarea #6817 (abreviaturas, `var`, `window.*` como
      estado global, `console.log` de debug, y cualquier otra), y armar la lista completa de
      hallazgos con archivo + línea aproximada.
- [x] 1.2 Postear esa lista como comentario en la tarea JKmate #6817 vía
      `agregar_comentario_tarea`, en Markdown, y verificar (releyendo con
      `listar_comentarios_tarea`) que el comentario quedó creado.

## 2. Renombrar funciones de etiquetas (naming obsoleto "Personal")

- [x] 2.1 En `eventos/170421183-FORM_SCRIPTS.js`, renombrar `listarEtiquetasPersonales` →
      `listarEtiquetas`, `renderizarEtiquetasPersonales` → `renderizarEtiquetas`,
      `crearEtiquetaPersonal` → `crearEtiqueta`, `eliminarEtiquetaPersonal` → `eliminarEtiqueta`,
      manteniendo firma y comportamiento.
- [x] 2.2 Actualizar todos los call-sites de esas 4 funciones en el resto de `eventos/*.js`
      (incluido `eventos/170421183-170772678-BTN_CREAR_ETIQUETA_CLICK.js`) y verificar con
      búsqueda de texto que no queda ninguna referencia a los nombres viejos.
- [x] 2.3 Correr `compilar_y_previsualizar` y verificar `exitoso: true`.
- [x] 2.4 Prueba manual: alta, edición, borrado de etiquetas y filtro por etiqueta en el
      formulario — comportamiento idéntico al actual.

## 3. Investigar y renombrar el sufijo "AEA"

- [x] 3.1 Confirmar qué representa `AEA` (hipótesis: modal de Alta/Edición de Asignación/tarea)
      revisando el HTML/controles reales del formulario (`obtener_estado_formulario` o el
      `form.html` regenerado) — no asumirlo solo por el nombre de la variable. Si la hipótesis
      no se confirma, documentar el significado real encontrado.
- [x] 3.2 Para cada identificador con sufijo `AEA`, determinar si corresponde a un ID real de
      control del formulario (estructural) o solo a una variable JS/selector local. Los IDs de
      control reales se renombran con la tool MCP `modificar_control` (nunca editando
      `form.json`/`form.html` a mano); las variables JS puramente locales se renombran
      directamente en el `.js`.
- [x] 3.3 Renombrar cada variable/ID con sufijo `AEA` a un nombre autoexplicativo en español, sin
      abreviar, actualizando todas sus referencias dentro de `eventos/*.js`.
- [x] 3.4 Si hubo algún cambio estructural (control renombrado vía MCP), correr
      `compilar_y_previsualizar` y verificar `exitoso: true`, y releer el `form.html` regenerado
      buscando el ID puntual para confirmar el cambio.
- [x] 3.5 Prueba manual: abrir el modal de alta/edición de tarea, completar y guardar —
      comportamiento idéntico al actual.

## 4. Modernizar `var` a `let`/`const`

- [x] 4.1 Recorrer `eventos/170421183-FORM_SCRIPTS.js` reemplazando cada `var` por `let` o
      `const` según el uso real de la variable (reasignada o no), revisando el contexto de cada
      reemplazo (no aplicar reemplazo masivo sin lectura).
- [x] 4.2 Para cualquier caso donde deba mantenerse `var` (scope de función/hoisting
      intencional), dejar un comentario corto explicando por qué.
- [x] 4.3 Prueba manual de los flujos principales del formulario (listado, kanban, alta/edición
      de tarea) para descartar que el cambio de scope haya expuesto algún bug oculto por `var`.

## 5. Revisar estado global implícito vía `window.*`

- [x] 5.1 Relevar los usos de `window.*` como estado global implícito en `eventos/*.js` (ej.
      `window.kanbanPaginacion`, `window.kanbanObservers`).
- [x] 5.2 Para cada uno, moverlo a una variable de módulo/scope normal si no hace falta ese
      alcance global; si sí hace falta, dejarlo explícito con un comentario que documente por
      qué necesita ser global.
- [x] 5.3 Prueba manual: paginación y observers del kanban siguen funcionando igual que antes.

## 6. Eliminar `console.log` de debug

- [x] 6.1 Eliminar los 3 `console.log` detectados en
      `eventos/170421183-17042437-CONTROL_FORM_17042437_CLICK.js` y los 2 en
      `eventos/170421183-FORM_SCRIPTS.js`, sin tocar ningún `console.error` de manejo de errores
      real.
- [x] 6.2 Verificar en la consola del navegador, ejercitando los flujos tocados, que no queda
      ningún log de debug remanente.

## 7. Relevar y corregir el resto de `eventos/*.js`

- [x] 7.1 Aplicar el mismo criterio (abreviaturas, `var`, `window.*`, `console.log`, y cualquier
      otra mala práctica) al resto de `eventos/*.js` del formulario, según la lista entregada en
      la tarea 1.
- [x] 7.2 Correr `compilar_y_previsualizar` tras esta tanda y verificar `exitoso: true`.
- [x] 7.3 Prueba manual de los flujos cubiertos por estos archivos adicionales.

## 8. Testing automatizado (Playwright)

- [x] 8.1 Correr `playwright/specs/misTareas.spec.js` contra la instancia local antes de empezar
      (baseline) y de nuevo al finalizar cada grupo de cambios (2 a 7), verificando que sigue en
      verde sin necesidad de modificar ninguna aserción existente — es la evidencia de que el
      comportamiento observable no cambió.
- [x] 8.2 Si el relevamiento del punto 7 descubre un flujo del formulario sin cobertura en
      `misTareas.spec.js`, no ampliar el spec como parte de esta tarea (está fuera de alcance
      mejorar cobertura); dejarlo anotado en la lista de malas prácticas del punto 1 como gap de
      testing para que el reportante decida si amerita una tarea aparte.
