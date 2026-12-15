## 1. Detección de alta vs. modificación

- [x] 1.1 En `guardarF()` (`100384967-funeraria_des_fin/eventos/100384967-FORM_SCRIPTS.js`), antes de
      invocar `Insertar_Dest_Final`/`Insertar_Dest_Final_Futuro`, guardar en una variable local si
      `jsonData.COD_ENTIDAD_DESTINO` es `null` (alta) o no (modificación) -- capturarlo antes de que
      cualquier otra lógica de la función lo use, ya que `jsonData` refleja el estado previo al
      guardado actual.

## 2. Mensaje de alta

- [x] 2.1 Dentro del bloque `if (existePrecompilador("PRJ_SANTA_ROSA"))` del callback de éxito de
      `guardarF()`, cuando la detección de 1.1 indique alta, armar el mensaje con el nombre del
      destino final elegido (texto visible de `$("#ddlDesFin")`), la fecha de salida de compromiso
      (`$("#FecSalCom").val()`) y la fecha de logística de salida (`$("#FecLogSal").val()`).
- [x] 2.2 Si alguno de los tres valores está vacío al momento de guardar, que el mensaje lo refleje
      sin insertar `undefined`/`null` en el texto (ver design.md - Risks / Trade-offs).

## 3. Mensaje de modificación

- [x] 3.1 Cuando la detección de 1.1 indique modificación, mantener el llamado a
      `agregarMensajeModSepelio` con un mensaje equivalente al actual (`"Modificar destino final"`).

## 4. Testing automatizado (Playwright)

- [x] 4.1 En `playwright/specs/funerariaDestinoFinal.spec.js`, agregar un caso que guarde destino
      final por primera vez en un servicio sin destino final cargado y valide que el mensaje
      insertado en el servicio de sepelio incluye destino, fecha de salida de compromiso y fecha de
      logística de salida.
- [x] 4.2 Agregar un caso que modifique un destino final ya cargado y valide que el mensaje
      insertado sigue siendo el de modificación.
