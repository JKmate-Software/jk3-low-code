## 1. Panel de detalle de tarea

- [x] 1.1 Con `modificar_control` sobre `CONTROL_FORM_17042392` (propiedad `TEXTO`), insertar una
      nueva fila entre el bloque "Desarrollador modifica" y el bloque "Responsable" con el mismo
      patrón HTML existente (`<div class="d-flex justify-content-between align-items-center px-3
      py-2 border-bottom"><span class="text-secondary">Desarrollador</span><span
      id="desarrollador-ticket">-</span></div>`). Verificar con `compilar_y_previsualizar` y luego
      releer `form.html` buscando `id="desarrollador-ticket"` (lectura en frío, no reutilizar
      contenido previo).
- [x] 1.2 En `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`, función
      `verDetalleTarea`, agregar `$('#desarrollador-ticket').text(tarea.DESARROLLADOR_ACTUAL ||
      '-');` junto a las líneas existentes de `desarrollador-mod-ticket`/`desarrollador-crea-ticket`.
      Verificar leyendo el archivo guardado y confirmando que la línea quedó presente.

## 2. Modal de editar/crear tarea

- [x] 2.1 En la misma función `verDetalleTarea`, corregir la línea
      `$("#selDesAEA_JKSEARCH").val(tarea.DESARROLLADOR_MOD);` para que use
      `tarea.DESARROLLADOR_ACTUAL` en vez de `tarea.DESARROLLADOR_MOD`. No tocar
      `$("#selDesAEA").val(tarea.COD_DESARROLLADOR);` (el valor persistido ya es correcto).
      Verificar leyendo el archivo guardado y confirmando el cambio puntual de esa línea.

## 3. Compilación y verificación en frío

- [x] 3.1 Llamar a `compilar_y_previsualizar` una vez aplicados 1.1, 1.2 y 2.1, esperar
      `exitoso: true`, y releer en frío `form.json`/`form.html` buscando `CONTROL_FORM_17042392`
      para confirmar que el HTML nuevo quedó compilado.

## 4. Testing automatizado (Playwright)

- [x] 4.1 En `playwright/specs/misTareas.spec.js` (crear el archivo si todavía no existe), agregar un
      caso que abra el detalle de una tarea cuyo `COD_DESARROLLADOR_ACTUAL` sea distinto del
      `COD_DESARROLLADOR_RESP` y del desarrollador que la modificó por última vez, y verifique:
      - el panel muestra un campo "Desarrollador" con el nombre de `DESARROLLADOR_ACTUAL`,
      - "Desarrollador creador" y "Desarrollador modifica" no cambian su valor esperado,
      - el texto visible del select "Desarrollador *" (`#selDesAEA_JKSEARCH`) coincide con
        `DESARROLLADOR_ACTUAL`, no con `DESARROLLADOR_MOD`,
      - "Responsable" en el panel y el select "Responsable *" siguen mostrando
        `DESARROLLADOR_RESP` sin cambios (regresión de `misTareas/responsable-consistente-tarea`).

## 5. Verificación manual

- [x] 5.1 Pedirle al desarrollador que confirme visualmente (preferentemente con captura) que el
      nuevo campo "Desarrollador" aparece en el orden correcto del panel (entre "Desarrollador
      modifica" y "Responsable") y que el select "Desarrollador *" del modal de editar muestra el
      nombre esperado al abrir una tarea real.
