## 1. Estructura del formulario

- [x] 1.1 Con `crear_control`, crear el control BUTTON dentro del contenedor `CONTROL_FORM_10020273`
      (panel "Propuesta, Parcelas"), título "Ver Parcela". **Desviación de diseño**: el `ID` pedido
      originalmente (`BotonVerDetalleParcela`) está ocupado por un control homónimo inactivo
      (`COD_PROCESO_SISTEMA_CONTROL 10020271`, `ACTIVO: 0`, el mismo que el `proposal.md` menciona
      como "eliminado en algún momento") — la unicidad de `ID` aplica sin importar `ACTIVO`, y
      `eliminar_control` solo hace soft-delete, no libera el `ID`. Se resolvió con un `ID` distinto,
      `BotonVerParcela` (controlId real `1117412230`), confirmado con el desarrollador en vez de
      tocar la tabla de metadata de controles directo.
- [x] 1.2 Con `crear_control`, crear un control MODAL a nivel raíz del formulario (mismo patrón que
      `MODA_INFO_PARCELAS` en `abm/mapaManzanas`, control `100204182`): `ID: MODAL_INFO_PARCELA`,
      `COD_TIPO_CONTROL` 33, `CLASE: "modal-lg modal-xl"`, título "Info Parcela". controlId real:
      `1117412231`.
- [x] 1.3 Con `crear_control`, crear un control HTMLBOX (`COD_TIPO_CONTROL` 29) como hijo del MODAL
      creado en 1.2, con `TEXTO`:
      ```html
      <iframe id="FrameInfoParcela" src="" style="height:500px; width:100%;"></iframe>
      ```
      (mismo patrón que el control `100204183` en `abm/mapaManzanas`). controlId real: `1117412232`.
- [x] 1.4 Con `crear_evento_control`, crear el evento CLICK del botón creado en 1.1. **Desviación de
      diseño (corrección de bug, confirmada con el desarrollador)**: el código originalmente
      especificado (`FuncionesGrillas.seleccionado('GRILLAHOJA2')` usado directo como
      `COD_PARCELA`) es incorrecto para esta grilla — `GRILLAHOJA2` no tiene ninguna columna
      `CLAVE_PRIMARIA`, así que `seleccionado()` devuelve el **índice de fila** (`0`, `1`, ...), no
      `COD_PARCELA`. Verificado en vivo contra DESARROLLO (cliente `28785`): con la fila de la
      propuesta `490` (parcela real `93297335`) seleccionada, `seleccionado()` devolvía `0` — el
      iframe habría cargado `COD_PARCELA=0` en vez de `93297335`. Código final, persistido en
      `eventos/1002011519-1117412230-BotonVerParcela_CLICK.js`:
      ```js
      var indexSeleccionado = FuncionesGrillas.seleccionado('GRILLAHOJA2');
      if (indexSeleccionado !== null && indexSeleccionado !== undefined && indexSeleccionado !== '') {
          var fila = FuncionesGrillas.obtenerFila('GRILLAHOJA2', indexSeleccionado);
          if (fila && fila.COD_PARCELA) {
              $("#FrameInfoParcela").attr("src", "about:blank");
              $("#FrameInfoParcela").attr("src", "/abm/infoparcelas?COD_PARCELA=" + fila.COD_PARCELA);
              $("#MODAL_INFO_PARCELA").modal('show');
          }
      }
      ```
- [x] 1.5 Llamar `compilar_y_previsualizar` y esperar `exitoso: true` antes de seguir. Confirmado
      (`exitoso: true` / `compiladoExitosamente: true`).
- [x] 1.6 Releer en frío `form.json` y `form.html`: confirmado que `BotonVerParcela`,
      `MODAL_INFO_PARCELA` y el HTMLBOX con el iframe `FrameInfoParcela` aparecen con los `ID` reales
      esperados, que el evento CLICK (`BotonVerParcela_CLICK`) quedó asociado al botón en
      `EVENTOS`, y que `form.html` renderiza `<button id="BotonVerParcela">` y
      `<div class="modal ..." ID="MODAL_INFO_PARCELA">` con el iframe adentro.

## 2. Ajuste de comportamiento: botón siempre visible + validación al click

**Cambio de diseño post-prueba del desarrollador** (reemplaza la sección "Verificación de la lógica
de visibilidad existente" de la iteración anterior): `BotonVerParcela` deja de mostrarse/ocultarse
según `fila.COD_PARCELA` -- la validación se mueve al evento CLICK.

- [x] 2.1 Editado `eventos/1002011519-10020269-GRILLAHOJA2_SELECCIONFILA.js` (vía
      `crear_evento_control`, mismo `nombreEvento` `SELECCIONFILA` sobre el control `10020269`):
      quitadas las líneas `$("#BotonVerParcela").show()` / `.hide()`. Resto del evento intacto
      (show/hide de `BotonDeuda`/`BotonContratoSinParcela` y lógica de `obsProp`/mensajes de
      propuesta sin cambios).
- [x] 2.2 Editado `eventos/1002011519-1117412230-BotonVerParcela_CLICK.js` (vía
      `crear_evento_control`, mismo `nombreEvento` `click` sobre el control `1117412230`): agregada
      la validación de `COD_PARCELA` antes de abrir el modal. Sin fila seleccionada o
      `fila.COD_PARCELA` nulo → `BSAlert("La propuesta seleccionada no tiene una parcela asociada.")`
      y no abre el modal. Con `COD_PARCELA` → mismo flujo ya implementado (reset a `about:blank` +
      `src` real + `.modal('show')`, vía `FuncionesGrillas.obtenerFila(...)`, sin reintroducir el bug
      de la task 1.4).
- [x] 2.3 `compilar_y_previsualizar` confirmado (`exitoso: true` / `compiladoExitosamente: true`).
- [x] 2.4 Releído en frío `eventos/1002011519-10020269-GRILLAHOJA2_SELECCIONFILA.js` (sin ningún
      `show()`/`hide()` de `#BotonVerParcela`) y `eventos/1002011519-1117412230-
      BotonVerParcela_CLICK.js` (con la validación nueva antes del bloque que abre el modal).
- [x] 2.5 **Refinamiento post-prueba del desarrollador**: editado de nuevo
      `eventos/1002011519-1117412230-BotonVerParcela_CLICK.js` (vía `crear_evento_control`, mismo
      `nombreEvento` `click`). Sin ninguna fila seleccionada → `BSAlert("Seleccioná primero una fila
      de la grilla para poder ver su parcela.")`. Fila seleccionada pero `COD_PARCELA` nulo → se
      mantiene `BSAlert("La propuesta seleccionada no tiene una parcela asociada.")`. Compilado
      (`exitoso: true`) y releído en frío el archivo del evento: confirmados los dos mensajes
      distintos.

## 3. Testing automatizado (Playwright)

`playwright/specs/consultageneralcliente.spec.js` ya existe (creado en la iteración anterior) --
reemplazar los 2 casos de visibilidad condicional por el caso de "siempre visible", y agregar el
caso de validación con `BSAlert`. Mismo fixture real: cliente `28785` en DESARROLLO (propuesta `490`
con `COD_PARCELA=93297335`, propuesta `825` sin parcela).

- [x] 3.1 Reemplazado el caso: primero se selecciona la fila de la propuesta `825` (sin parcela) y
      se confirma que `BotonVerParcela` sigue visible; luego se selecciona la fila de la propuesta
      `490` (con parcela) y se confirma que sigue visible también -- en ningún momento se oculta.
- [x] 3.2 Agregado el caso: con la fila de la propuesta `825` (sin parcela) seleccionada, clic en
      `BotonVerParcela` muestra `#bsmsg-alert` (texto conteniendo "parcela") y `MODAL_INFO_PARCELA`
      NO queda visible.
- [x] 3.3 Actualizado el caso: sin ninguna fila seleccionada en `GRILLAHOJA2`, clic en
      `BotonVerParcela` muestra el `BSAlert` **distinto** ("Seleccioná primero una fila..."), ya no
      el mismo mensaje que "sin parcela asociada" -- assertion vía regex `/seleccion.*fila/i`. El
      caso "sin parcela asociada" (3.2) ahora asserta el texto específico "no tiene una parcela
      asociada" para no solaparse con el mensaje nuevo.
- [x] 3.4 Mantenido (ajustado): con la fila de la propuesta `490` seleccionada, clic en
      `BotonVerParcela` sigue mostrando el modal `MODAL_INFO_PARCELA` con el iframe apuntando a
      `/abm/infoparcelas?COD_PARCELA=93297335`.
- [x] 3.5 Corrido `specs/consultageneralcliente.spec.js` (acotado a este spec) contra DESARROLLO:
      **4 passed** (uno tuvo que reintentarse por una demora de red/login, no relacionada con este
      cambio -- pasó en la segunda corrida).

## 4. Verificación manual

- [x] 4.1 Confirmado por el desarrollador: testing manual realizado contra una instancia real,
      cubriendo botón siempre visible, click sin selección (aviso de "seleccioná una fila"), click
      con fila sin parcela (aviso de "no tiene parcela asociada") y click con parcela (abre el modal
      con la ficha correspondiente).
