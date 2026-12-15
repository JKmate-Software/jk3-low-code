## 1. Validación de campos obligatorios

- [x] 1.1 En `eventos/170421183-170422472-CONTROL_FORM_170422472_CLICK.js`, editar
      `validacionesIniciales()` para quitar los bloques de validación de `selDesResAEA`
      (Responsable), `selPrioridadAEA` (Prioridad) y `horasEstimadasAEA` (Horas estimadas),
      dejando solo las validaciones de `txtNombreAEA`, `descripcionAEA`, `selDesAEA` y
      `selTipoAEA`. Verificar releyendo el archivo que los 4 `if` restantes son exactamente esos
      campos y que no quedó código muerto (variables `respDesarrollador`/`prioridad`/
      `horasEstimadas` ya sin uso en la función).

## 2. Labels y asterisco en rojo

- [x] 2.1 Con `modificar_control`, actualizar la propiedad `TITULO` de `txtNombreAEA`,
      `descripcionAEA`, `selDesAEA` y `selTipoAEA` en `modal-agregar-tarea` para que el asterisco
      se renderice en rojo (ej. envolviendo el `*` en un `<span style="color:red">*</span>`
      dentro del propio `TITULO`, siguiendo el mismo mecanismo de HTML embebido ya usado en otros
      labels del formulario). Verificar con `compilar_y_previsualizar` + lectura fresca de
      `form.html` buscando el `ID` de cada control, confirmando que el `*` queda dentro de un
      elemento con estilo/clase de color rojo.
- [x] 2.2 Con `modificar_control`, actualizar `TITULO` de `selPrioridadAEA` (quitar "Prioridad *"
      → "Prioridad"), `selDesResAEA` (quitar "Responsable *" → "Responsable") y
      `horasEstimadasAEA` (quitar "Horas estimadas *" → "Horas estimadas") para que dejen de
      mostrar el asterisco. Verificar con `compilar_y_previsualizar` + lectura fresca de
      `form.html` confirmando que el label de esos 3 controles ya no contiene `*`.

## 3. Compilación y verificación final

- [x] 3.1 Ejecutar `compilar_y_previsualizar` una vez aplicados los cambios de las secciones 1 y
      2, confirmar `exitoso: true`, y revisar en frío `form.json`/`form.html` que los 7 controles
      (`txtNombreAEA`, `descripcionAEA`, `selDesAEA`, `selTipoAEA`, `selPrioridadAEA`,
      `selDesResAEA`, `horasEstimadasAEA`) de `modal-agregar-tarea` quedaron con el `TITULO`
      esperado.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): crear/actualizar
      `playwright/specs/misTareas.spec.js` cubriendo: (a) intentar guardar desde
      `modal-agregar-tarea` sin completar Nombre, Descripción, Desarrollador o Tipo y verificar
      que el guardado se bloquea; (b) completar solo esos 4 campos, dejar vacíos Prioridad,
      Responsable, Horas estimadas, Fecha de compromiso, Empresa y Ticket, y verificar que la
      tarea se guarda correctamente; (c) repetir el caso (b) editando una tarea ya existente desde
      el mismo modal.
- [x] 4.2 Verificación manual: confirmar visualmente (captura o descripción explícita) que el
      asterisco de Nombre/Descripción/Desarrollador/Tipo se ve en color rojo y que
      Prioridad/Responsable/Horas estimadas ya no muestran asterisco — requiere confirmación
      explícita del desarrollador, ya que es un criterio visual no cubierto por Playwright.
