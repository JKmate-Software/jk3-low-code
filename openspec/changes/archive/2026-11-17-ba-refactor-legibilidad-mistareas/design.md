## Context

Ver `proposal.md` - Why. El código a tocar es JS de eventos de JK3
(`JK3-ADA/Forms/170421183-misTareas/eventos/*.js`), sujeto a las convenciones de
`jk3-javascript-conventions`: DOM solo con jQuery, funciones camelCase declaradas en `SCRIPT`,
prohibido `eval()`/`alert()` directo, y la regla general "no borrar código — comentarlo con
fecha + desarrollador" para cambios de lógica de negocio.

La convención de estilo vigente lista `let`/`var` como formas válidas de declaración (lo que
prohíbe es la variable implícita, sin `let`/`var`/`const`) — no dice que `var` esté prohibido.
La tarea #6817 pide igual modernizar a `let`/`const` por legibilidad/alcance de bloque, lo cual
no contradice la convención, solo va más allá de su mínimo.

## Goals / Non-Goals

**Goals:**
- Dejar `eventos/*.js` de `misTareas` con naming consistente, sin abreviaturas sin documentar,
  sin `var`/estado global implícito salvo casos justificados, y sin debug logging.
- Mantener el comportamiento observable idéntico al actual en cada paso.

**Non-Goals:**
- No se renombra ningún objeto de BD (columnas, parámetros de SP, generadores).
- No se cambia el patrón de callbacks de `WebserviceJKMT.Ejecutar` a promesas/async-await.
- No se amplía el refactor a otros formularios aunque compartan patrones similares.

## Decisions

- **Orden de ejecución**: primero el renombre de las 4 funciones de etiquetas (alcance acotado,
  call-sites ya identificados en la tarea), después la investigación + renombre del sufijo
  `AEA`, y recién al final el barrido general (`var`, `window.*`, `console.log`, resto de
  `eventos/*.js`). Motivo: los dos primeros tienen alcance y verificación conocidos; el barrido
  general es exploratorio y puede ampliar la lista de archivos tocados — conviene que los cambios
  de alcance cerrado ya estén compilados y probados antes de abrir el barrido más amplio.
- **`console.log` de debug → se eliminan directamente, no se comentan.** La convención general
  del repo pide no borrar código sino comentarlo con fecha+desarrollador, pensada para lógica de
  negocio que podría necesitarse después. Un `console.log` de debug no es lógica de negocio: no
  tiene valor de referencia futura y dejarlo comentado solo agrega ruido. Alternativa considerada
  (comentarlos con fecha+autor) descartada por ese motivo.
- **`var` → `let`/`const`, caso por caso**: se reemplaza salvo que el desarrollador encuentre un
  caso real donde el scope de función de `var` sea necesario (p. ej. uso intencional de hoisting
  o reasignación cross-bloque) — en ese caso se documenta con un comentario corto en vez de
  forzar el cambio. No se asume de antemano que exista ningún caso así.
- **Investigación del sufijo `AEA`**: antes de renombrar, confirmar la hipótesis (modal de
  Alta/Edición de Asignación/tarea) leyendo el HTML/controles del formulario vía
  `obtener_estado_formulario` o el `form.html` regenerado, no solo inferir por el nombre de
  variable. Si la hipótesis no se confirma, dejarlo como pregunta abierta para el reportante
  antes de renombrar con un significado incorrecto.
- **Validación de alcance final antes de los cambios de código**: como pide la tarea, el barrido
  general primero se resume en una lista de malas prácticas y se postea como comentario en la
  tarea JKmate #6817 (`agregar_comentario_tarea`, en Markdown). Recién con esa lista confirmada
  (explícita o implícitamente, dando continuidad) se tocan los archivos del barrido general — los
  dos primeros puntos (funciones de etiquetas, AEA) no depende de esa confirmación porque ya
  están acotados en la tarea original.

## Risks / Trade-offs

- [Riesgo] Renombrar variables/IDs de control (`AEA`) sin verificar bien el HTML podría romper un
  selector jQuery que dependa del nombre exacto de un ID → Mitigación: confirmar cada ID contra
  el `form.html` regenerado (post `compilar_y_previsualizar`) antes y después del renombre, y
  probar manualmente el modal afectado.
- [Riesgo] El barrido de `var`→`let`/`const` puede exponer un bug de scope preexistente oculto
  por el hoisting de `var` (p. ej. una variable reutilizada entre dos bloques que dependía de
  compartir scope de función) → Mitigación: revisar cada reemplazo en contexto, no aplicar
  find-and-replace masivo sin lectura, y probar el flujo asociado después de cada archivo tocado.
- [Riesgo] Tocar `eventos/*.js` no listados explícitamente en la tarea (el "resto a relevar")
  puede ampliar el alcance más de lo que el reportante esperaba → Mitigación: la lista de malas
  prácticas se postea y se espera confirmación antes de tocar esos archivos adicionales (ver
  Decisions).

## Migration Plan

- Sin migración de datos ni despliegue especial: son ediciones de JS de eventos ya existentes
  (editables directamente en `eventos/*.js` por tratarse de eventos ya creados, no nuevos).
- Después de cada tanda de cambios, correr `compilar_y_previsualizar` y esperar `exitoso: true`
  antes de pasar a la siguiente tanda.
- Rollback: al ser edición directa de archivos de eventos ya versionados, revertir es un
  `git checkout` del archivo puntual si algo se prueba mal — no hay cambio de esquema ni de datos
  que revertir.
