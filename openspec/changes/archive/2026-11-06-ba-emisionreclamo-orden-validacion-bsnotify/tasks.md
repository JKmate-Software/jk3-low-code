## 1. Orden de validación al guardar

- [x] 1.1 En `eventos/170421171-FORM_SCRIPTS.js`, mover el bloque que llama a
      `hayAdjuntoPendiente()` / abre `#modal-adjunto-pendiente` al final de
      `validarparamentrada()`, después de las validaciones de título, descripción, categoría de
      mensaje, cliente, usuario y tipo de sistema. Verificar manualmente guardando un reclamo sin
      título pero con un archivo cargado sin agregar: debe aparecer el error de título, no el
      modal de adjunto.
- [x] 1.2 Verificar que, con todos los campos obligatorios completos y un archivo cargado sin
      agregar, el modal `#modal-adjunto-pendiente` se siga abriendo igual que antes. (Confirmado
      corriendo el spec existente "archivo seleccionado sin presionar Agregar" contra la instancia
      real: pasa.)
- [x] 1.3 Verificar que, con todos los campos obligatorios completos y sin archivo pendiente, el
      reclamo se guarda sin mostrar el modal de adjunto ni ningún error (sin regresión). (Confirmado
      por el nuevo caso de 5.3 y por el spec existente "input vacío al guardar...", ambos corridos
      contra la instancia real.)

## 2. Reemplazo de BSAlert por BSNotify

- [x] 2.1 Confirmar la firma real de `BSNotify` disponible en el proyecto (grep de su definición
      o de usos ya existentes en otros formularios) y si soporta algún callback post-cierre
      equivalente al `onClose` de `BSAlert` (ver Open Question en design.md).
- [x] 2.2 Reemplazar cada llamada a `BSAlert(...)` en `eventos/170421171-FORM_SCRIPTS.js` por
      `BSNotify(mensaje, "warning")` en `validarparamentrada`, `hayAdjuntoPendiente`,
      `agregarArchivoDesdeAdjunto`, `verAdjuntoEnGrilla`, `borrarAdjuntoEnGrilla`,
      `guardarAdjuntosReclamo` y `obtenerCodResultadoReclamoObligatorio`. Verificar con un grep de
      `BSAlert` sobre el archivo que no queden ocurrencias.
- [x] 2.3 En `guardarProcesoTicketCliente()` (líneas ~32 y ~37), reemplazar el `BSAlert` de éxito
      por `BSNotify` y preservar la navegación a `misTickets`/`dashboardTicketsCliente` usando el
      callback de `BSNotify` si 2.1 confirmó que existe, o con `setTimeout` según lo decidido en
      design.md si no. Verificar guardando un reclamo completo: debe navegar a la misma URL que
      navegaba antes del cambio. (Confirmado por el caso de 5.3 contra la instancia real: navega a
      `misTickets`.)

## 3. Mensaje del reclamo con título y descripción separados

- [x] 3.1 En `obtenerparametrada(codResultadoReclamo)`, anteponer el prefijo `Descripcion: ` a la
      variable `descripcion` antes de agregarla al array `mensaje`. Verificar grabando un reclamo
      con título "abc" y descripción "123": el mensaje grabado debe mostrar `Titulo: abc` y
      `Descripcion: 123` en líneas separadas. (Confirmado por el caso de 5.3 contra la instancia real.)

## 4. Compilación y verificación final

- [x] 4.1 Correr `compilar_y_previsualizar` sobre el formulario `170421171-emisionreclamo` tras
      aplicar los cambios de las secciones 1 a 3, y confirmar `exitoso: true`.
- [x] 4.2 Releer en frío (buscando el `ID` puntual, no listando el árbol completo) el
      `eventos/170421171-FORM_SCRIPTS.js` resultante para confirmar que los tres cambios quedaron
      aplicados tal como se verificaron en sus tareas respectivas.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Crear/actualizar `playwright/specs/emisionreclamo.spec.js` con un caso que guarde sin
      título y con un archivo cargado sin agregar, y verifique que aparece el error de título
      antes que el modal de adjunto pendiente.
- [x] 5.2 Agregar un caso que guarde con todos los campos obligatorios completos y un archivo
      cargado sin agregar, y verifique que se abre el modal de confirmación de adjunto. (Ya cubierto
      por el caso existente "archivo seleccionado sin presionar Agregar" de la suite de alerta de
      adjunto pendiente -- no se duplica.)
- [x] 5.3 Agregar un caso que guarde un reclamo completo sin adjunto pendiente y verifique que
      navega correctamente (sin `BSAlert` bloqueante) y que el mensaje grabado muestra `Titulo:` y
      `Descripcion:` en líneas separadas con los valores ingresados.
