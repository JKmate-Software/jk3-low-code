## 1. misTareas

- [x] 1.1 En `170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`, dentro de
      `agregarArchivoDesdeAdjunto()`, agregar `$('#modal-adjuntar-archivos-tarea').hide();` (jQuery, no
      `document.getElementById`) al final de la función, solo si al menos un archivo del lote se agregó
      correctamente a la grilla `CONTROL_FORM_17042422` (no si todos cayeron en `erroresExtension`). Es
      edición directa del `.js` de un evento ya existente — no requiere ninguna tool MCP de estructura.
      Verificar luego con `compilar_y_previsualizar` y releer en frío el `.js` resultante.

## 2. detalleTicketInterno y detalleTicket (réplica manual en sync)

- [x] 2.1 En `170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`, dentro de
      `agregarArchivoDesdeAdjunto(input, actualizarContadorInmediato)`, agregar
      `$('#modal-adjuntar-archivos').hide();` al final de la función, solo si al menos un archivo del
      lote se agregó correctamente a la grilla `CONTROL_FORM_17042289` (no si todos cayeron en
      `erroresExtension`). Verificar con `compilar_y_previsualizar` y releer en frío el `.js`.
- [x] 2.2 Replicar exactamente el mismo cambio en
      `170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`, función `agregarArchivoDesdeAdjunto`
      (grilla `CONTROL_FORM_1704290`), manteniendo la convención de réplica manual ya existente entre
      ambos formularios (comentarios "mantener en sync"). Verificar con `compilar_y_previsualizar` y
      releer en frío el `.js`.

## 3. Grilla de adjuntos vacía al abrir el modal (detalleTicketInterno y detalleTicket)

- [x] 2.3 En `170421176-detalleTicketInterno/eventos/170421176-17042174-BUTTON_ADJ_ARCHIVOS_CLICK.js` y
      `170421176-17042178-BUTTON_ADJ_ARCHIVOS_INTERNO_CLICK.js`, agregar `actualizarContadorAdjuntos();`
      después del `$("#modal-adjuntar-archivos").show();` existente, para resincronizar la visibilidad
      del panel `PANEL - #CONTROL_FORM_17042286` (que envuelve la grilla `CONTROL_FORM_17042289`) contra
      el estado real de la grilla en cada apertura del modal, en vez de dejar el estado de la apertura
      anterior. Verificar con `compilar_y_previsualizar` y releer en frío ambos `.js`.
- [x] 2.4 Replicar el mismo cambio en
      `170421168-detalleTicket/eventos/170421168-1704283-BUTTON_ADJ_ARCHIVOS_CLICK.js` (panel
      `PANEL - #CONTROL_FORM_1704294`, grilla `CONTROL_FORM_1704290`). Verificar con
      `compilar_y_previsualizar` y releer en frío el `.js`.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): actualizar/crear specs en `playwright/specs/` —
      `misTareas.spec.js` (adjuntar archivo a una tarea desde `#modal-adjuntar-archivos-tarea` y
      verificar que el modal se oculta apenas el archivo se agrega a la grilla de staging, sin esperar
      a `SET_ARCHIVO_ASIGNACION`), `detalleTicketInterno.spec.js` y `detalleTicket.spec.js` (adjuntar
      archivo/s desde `#modal-adjuntar-archivos` y verificar cierre automático apenas se agregan a la
      grilla de staging, sin esperar al guardado/`Insertar_Archivo_SAC_Recl`). Cubrir en los tres casos
      también el camino de error: todos los archivos del lote con extensión no permitida, verificando
      que el modal permanece abierto. En `detalleTicketInterno.spec.js` y `detalleTicket.spec.js` cubrir
      además la task 2.3/2.4: abrir el modal con la grilla vacía y verificar que el panel que la envuelve
      queda oculto.
- [x] 4.2 Verificación manual: confirmar con el desarrollador (captura o descripción explícita) que en
      las tres pantallas el modal se cierra solo apenas el archivo se agrega a la grilla y permanece
      abierto si ningún archivo del lote pasa la validación de extensión, cubriendo el caso de
      layout/comportamiento visual que Playwright no asegura por sí solo. Confirmar también que en
      detalleTicketInterno/detalleTicket la grilla de adjuntos arranca oculta al abrir el modal sin
      adjuntos staged.
