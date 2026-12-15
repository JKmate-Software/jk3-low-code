## 1. Localizar el flujo real en el formulario

- [x] 1.1 Ubicar en el checkout montado de `abm/misTareas` (buscar por su `AGENTS.md`) el evento
  JS que maneja el click de `#BUTTON_ENVIAR` dentro de `#modal-adjuntar-archivos-tarea` (alta de
  adjuntos contra `SET_ARCHIVO_ASIGNACION`) y verificar que, además del alta, exista la función
  `recargarAdjuntos()` ya documentada en `misTareas/carrousel-adjuntos-detalle-tarea` (la que
  llama a `GET_ARCHIVO_ASIGNACION` para pintar el panel `CONTROL_FORM_17042421`) — verificación:
  identificar nombre de archivo/evento y confirmar que `recargarAdjuntos()` existe y es
  reutilizable sin parámetros nuevos.
- [x] 1.2 Ubicar el evento JS que maneja la eliminación de un adjunto dentro del detalle de tarea
  y la bandera de "hubo cambio" que hoy usa `misTareas/actualizacion-automatica-listado` (la que
  dispara `recargarTareas()` al cerrar `#modal-detalle-tarea`) — verificación: identificar el
  nombre de la variable/bandera y el handler de cierre del modal donde se consulta.

## 2. Refrescar el listado de adjuntos tras subir (ADDED `recarga-adjuntos-modal-tras-subir`)

- [x] 2.1 En el callback de éxito del evento de `#BUTTON_ENVIAR` (tras confirmar que
  `SET_ARCHIVO_ASIGNACION` respondió exitoso para todos los adjuntos enviados), agregar la llamada
  a `recargarAdjuntos()` sin cerrar `#modal-adjuntar-archivos-tarea` ni `#modal-detalle-tarea` —
  encapsular la llamada en una función propia si el callback existente ya tiene lógica (limpiar
  grilla de staging, actualizar contador), no inlinear — verificación: compilar y probar subiendo
  un adjunto desde el detalle de una tarea real, confirmar que aparece en
  `CONTROL_FORM_17042421` sin cerrar la modal.
- [x] 2.2 Confirmar que un error de `SET_ARCHIVO_ASIGNACION` (alguno de los adjuntos falla) NO
  dispara la recarga del listado — verificación: revisar que la llamada a `recargarAdjuntos()`
  quede dentro de la misma rama de éxito que ya usa el callback existente, no en un `finally`.

## 3. Sumar la eliminación del adjunto portada como disparador de `recargarTareas()` (MODIFIED `actualizacion-automatica-listado`)

- [x] 3.1 En el callback de éxito del evento de eliminación de adjunto, determinar si el adjunto
  eliminado era el primero del listado vigente antes del borrado (mismo criterio de "primero" —
  menor `COD_ARCHIVO_ASIGNACION_JK3` — que usa `GET_ARCHIVO_ASIGNACION`/
  `misTareas/imagen-adjunta-kanban-card`) y, de ser así, marcar la misma bandera de "hubo cambio"
  que hoy usan el alta de adjunto, la edición de descripción y la derivación — verificación:
  revisar en el handler de cierre de `#modal-detalle-tarea` que la bandera quede en `true` tras
  eliminar el adjunto portada.
- [x] 3.2 Confirmar que eliminar un adjunto que NO es el primero del listado no marca la bandera
  (salvo que, al implementar, resulte más simple marcarla siempre — en ese caso documentar la
  decisión en el PR) — verificación: eliminar un adjunto que no sea portada y confirmar que el
  cierre del detalle no dispara `recargarTareas()` si fue el único cambio de la visita.
- [x] 3.3 Confirmar que un error al eliminar el adjunto no marca la bandera — verificación: forzar
  o revisar el manejo de error del webservice de eliminación y confirmar que no se setea la
  bandera en la rama de error.

## 4. Compilación y verificación

- [x] 4.1 Como ambos cambios son edición de eventos JS ya existentes (no se crean/modifican
  controles ni columnas de grilla), igual correr `compilar_y_previsualizar` tras la tanda de
  cambios y esperar `exitoso: true`.
- [x] 4.2 Releer en frío (buscar el `ID` puntual, no listar el árbol completo) el `.js` de ambos
  eventos en `form.json`/`form.html` para confirmar que el código persistido coincide con lo
  editado.

## 5. Testing automatizado (Playwright)

- [x] 5.1 En `playwright/specs/mistareas.spec.js` (crear si no existe un spec para este formulario,
  o sumar a uno existente), agregar un caso que suba un adjunto desde el detalle de una tarea y
  verifique que el listado de adjuntos del detalle muestra el nuevo archivo sin recargar la
  página ni cerrar la modal.
- [x] 5.2 Agregar un caso que elimine el único adjunto de una tarea (portada), cierre el detalle y
  verifique que la kanban-card de esa tarea ya no muestra la imagen/portada eliminada.
- [x] 5.3 Agregar un caso que elimine un adjunto que no sea portada (tarea con 2+ adjuntos), cierre
  el detalle sin otros cambios, y verifique que la kanban-card no se repinta de forma visible con
  datos distintos a los ya vigentes (cubre el criterio de "no recargar innecesariamente" del
  requirement modificado).
