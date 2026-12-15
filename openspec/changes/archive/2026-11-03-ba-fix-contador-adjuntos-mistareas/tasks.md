## 1. Localizar la lógica actual del contador

- [x] 1.1 Abrir `AGENTS.md` del formulario `misTareas` (`JK3-ADA/Forms/<codProceso>-misTareas/AGENTS.md`)
      y confirmar el catálogo de eventos/controles vigente antes de tocar nada.
- [x] 1.2 Localizar en `eventos/` el/los evento(s) JS que calculan `#adjuntos-contador` dentro de
      `#modal-adjuntar-archivos-tarea` (candidatos: evento de apertura del modal, evento de
      agregar/quitar adjunto en la grilla `CONTROL_FORM_17042422`, evento post-`GET_ARCHIVO_ASIGNACION`)
      y verificar con `grep`/lectura directa que efectivamente suman el total de
      `GET_ARCHIVO_ASIGNACION` junto con los staged — confirma la causa raíz antes de editar.

## 2. Corregir el cálculo del contador

- [x] 2.1 Editar el/los `.js` de evento(s) ya existente(s) identificados en 1.2 para que
      `#adjuntos-contador` cuente únicamente los registros de la grilla de staging
      (`CONTROL_FORM_17042422`, vía `FuncionesGrillas.data(id).filas`), excluyendo el total
      devuelto por `GET_ARCHIVO_ASIGNACION`. Encapsular el cálculo en una función propia declarada
      en `SCRIPT` (convención del formulario: eventos solo llaman funciones, sin lógica extensa
      inline) en vez de inlinear la lógica en el handler del evento.
- [x] 2.2 Verificar que el evento que corre tras `BUTTON_ENVIAR` (limpieza de la grilla de staging)
      deje el contador en 0 en vez de recalcularlo contra el total persistido.
- [x] 2.3 No modificar el listado de adjuntos persistidos (`#contenedor-adjuntos-ticket` / panel
      `CONTROL_FORM_17042421`) ni la lógica de carga/envío de adjuntos nuevos — solo el cálculo del
      contador.

## 3. Compilar y verificar

- [x] 3.1 Correr `compilar_y_previsualizar` (obligatorio aunque el cambio sea edición directa de un
      `.js` de evento ya existente) y esperar `exitoso: true`.
- [x] 3.2 Releer en frío `form.json`/`form.html` buscando el `ID` puntual del/los evento(s)
      modificado(s) y confirmar que el código compilado coincide con lo editado.

## 4. Testing automatizado (Playwright)

- [x] 4.1 En `playwright/specs/mistareas.spec.js` (crear si no existe, o sumar un caso al spec
      existente del formulario), agregar un caso que abra `#modal-detalle-tarea` de una tarea con
      adjuntos ya persistidos y verifique que `#adjuntos-contador` muestra 0 al abrir
      `#modal-adjuntar-archivos-tarea` sin agregar nada nuevo.
- [x] 4.2 Agregar un caso que agregue un adjunto nuevo en el modal y verifique que el contador pasa
      a 1 (independientemente de cuántos adjuntos ya persistidos tenga la tarea).
- [x] 4.3 Agregar un caso que, tras agregar y luego quitar ese adjunto staged, verifique que el
      contador vuelve a 0.
- [x] 4.4 Agregar un caso que envíe los adjuntos staged (`BUTTON_ENVIAR`) y verifique que el
      contador vuelve a 0 tras el envío.
