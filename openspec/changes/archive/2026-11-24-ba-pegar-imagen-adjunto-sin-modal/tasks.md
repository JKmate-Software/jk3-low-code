## 1. misTareas (170421183)

- [x] 1.1 En `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`, en
  `manejarPasteComentario`, comentar (con fecha + autor, sin borrar) las líneas
  `$("#modal-adjuntar-archivos-tarea").insertAfter(...)` y
  `$("#modal-adjuntar-archivos-tarea").show();` -- verificar pegando una imagen (Ctrl+V) en
  `#textarea-comentario` del modal de detalle de tarea: el adjunto aparece en
  `CONTROL_FORM_17042422` y `#modal-adjuntar-archivos-tarea` no se abre
- [x] 1.2 Antes de llamar a `agregarArchivoDesdeAdjunto` en `manejarPasteComentario`, comparar
  `itemImagen.getAsFile().name` contra la columna `NOMBRE_REAL` de las filas ya cargadas en
  `CONTROL_FORM_17042422` (`FuncionesGrillas.data("CONTROL_FORM_17042422").filas`) -- verificar que,
  sin nombre duplicado, el flujo de 1.1 sigue intacto
- [x] 1.3 Si 1.2 detecta duplicado, mostrar la confirmación con `BSConfirm` (global, `site.js` --
  ver design.md) y solo llamar a `agregarArchivoDesdeAdjunto` si el usuario confirma; si cancela, no
  hacer nada -- verificar pegando dos veces una imagen con el mismo nombre de archivo: la segunda vez
  aparece la confirmación, y confirmar agrega una segunda fila mientras que cancelar no agrega nada

## 2. detalleTicket (170421168)

- [x] 2.1 En `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`, en
  `manejarPasteComentario`, comentar (con fecha + autor, sin borrar) la línea
  `$("#modal-adjuntar-archivos").show();` -- verificar pegando una imagen (Ctrl+V) en
  `#textarea-comentario`: el adjunto aparece en `CONTROL_FORM_1704290` y
  `#modal-adjuntar-archivos` no se abre
- [x] 2.2 En `agregarArchivoDesdeAdjunto` (mismo archivo), agregar el campo `NOMBRE_REAL: archivo.name`
  al objeto que se pasa a `FuncionesGrillas.agregarFila("CONTROL_FORM_1704290", ...)` -- verificar
  que un adjunto cargado manualmente (no por paste) sigue funcionando igual que antes
- [x] 2.3 Antes de llamar a `agregarArchivoDesdeAdjunto` en `manejarPasteComentario`, comparar
  `itemImagen.getAsFile().name` contra `NOMBRE_REAL` de las filas ya cargadas en
  `CONTROL_FORM_1704290` (`FuncionesGrillas.data("CONTROL_FORM_1704290").filas`) -- verificar que,
  sin nombre duplicado, el flujo de 2.1 sigue intacto
- [x] 2.4 Igual que 1.3: si 2.3 detecta duplicado, mostrar la confirmación con `BSConfirm` y solo
  llamar a `agregarArchivoDesdeAdjunto` si el usuario confirma -- verificar pegando dos veces una
  imagen con el mismo nombre de archivo: la segunda vez aparece la confirmación, y confirmar
  agrega una segunda fila mientras que cancelar no agrega nada

## 3. detalleTicketInterno (170421176)

- [x] 3.1 En `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`, en
  `manejarPasteComentario`, comentar (con fecha + autor, sin borrar) la línea
  `$("#modal-adjuntar-archivos").show();` -- verificar pegando una imagen (Ctrl+V) tanto en
  `#textarea-comentario` como en `#textarea-comentario-interno`: el adjunto aparece en
  `CONTROL_FORM_17042289` y `#modal-adjuntar-archivos` no se abre en ninguno de los dos casos
- [x] 3.2 En `agregarArchivoDesdeAdjunto` (mismo archivo), agregar el campo `NOMBRE_REAL: archivo.name`
  al objeto que se pasa a `FuncionesGrillas.agregarFila("CONTROL_FORM_17042289", ...)` -- verificar
  que un adjunto cargado manualmente (no por paste) sigue funcionando igual que antes
- [x] 3.3 Antes de llamar a `agregarArchivoDesdeAdjunto` en `manejarPasteComentario`, comparar
  `itemImagen.getAsFile().name` contra `NOMBRE_REAL` de las filas ya cargadas en
  `CONTROL_FORM_17042289` (`FuncionesGrillas.data("CONTROL_FORM_17042289").filas`) -- verificar que,
  sin nombre duplicado, el flujo de 3.1 sigue intacto desde ambos textareas
- [x] 3.4 Igual que 1.3/2.4: si 3.3 detecta duplicado, mostrar la confirmación con `BSConfirm` y solo
  llamar a `agregarArchivoDesdeAdjunto` si el usuario confirma, válido desde ambos textareas --
  verificar pegando dos veces una imagen con el mismo nombre de archivo desde cada textarea: la
  segunda vez aparece la confirmación, y confirmar agrega una segunda fila mientras que cancelar no
  agrega nada

## 4. Testing automatizado (Playwright)

- [x] 4.1 Actualizar/crear casos en `playwright/specs/misTareas.spec.js`,
  `playwright/specs/detalleTicket.spec.js` y `playwright/specs/detalleTicketInterno.spec.js`
  cubriendo: pegar una imagen no abre el modal de adjuntos; pegar una imagen con nombre duplicado
  muestra la confirmación; confirmar agrega el adjunto duplicado; cancelar no lo agrega -- verificar
  que los specs nuevos/actualizados pasan corriendo solo esos tests (`-g` con el título del test, no
  la suite completa)

## 5. Verificación manual

- [x] 5.1 Confirmar con el desarrollador, mediante captura o descripción explícita de lo visto en
  cada uno de los tres formularios, que el modal de adjuntos ya no se abre al pegar una imagen y que
  la confirmación de nombre duplicado se ve y se comporta como se espera
