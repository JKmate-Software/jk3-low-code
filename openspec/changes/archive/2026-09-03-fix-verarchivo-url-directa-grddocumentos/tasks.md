## 1. Corrección de `verarchivo`

- [x] 1.1 Editar directamente `JK3-ADA/Forms/1000010134-ConsultaMostradorServiciosSociales/eventos/1000010134-FORM_SCRIPTS.js`:
      al inicio de `verarchivo(ruta)`, agregar una detección genérica — si `ruta` empieza con
      `http://` o `https://`, abrirla con
      `window.open(ruta, "Reporte", "left=300,width=800,height=800,scrollbars=NO")` y salir de la
      función (`return`) antes de evaluar `existePrecompilador("PRJ_FUTURO")` /
      `existePrecompilador("PRJ_ODONTOS")`. No es un evento nuevo — se edita el `.js` directamente,
      sin usar `crear_evento_formulario` ni ninguna tool de estructura.
      Verificación: releer el archivo tras la edición y confirmar que la nueva rama queda antes de
      toda la lógica existente, y que ninguna rama existente (`PRJ_FUTURO`, `PRJ_ODONTOS`, el
      `else` final con `FOLDER: "visaciones"`) cambió de comportamiento para valores que no son URL.
- [x] 1.2 Compilar el formulario con `compilar_y_previsualizar` (`formId 1000010134`) para que el
      servidor tome el código actualizado del evento — aplica también a cambios de eventos, no solo
      a cambios estructurales que regeneran `form.json`/`form.html`.
      Verificación: la respuesta de la tool trae `exitoso: true`.

## 2. Testing automatizado (Playwright)

- [x] 2.1 Extender `playwright/specs/consulta_mostrador_servicios_sociales.spec.js` (ya existe,
      creado por el change `fix-grddocumentos-onpintarcelda-undefined`) con un caso nuevo que, sobre
      el mismo cliente `COD_CLIENTE = '66'` (cuyo `RUTA` ya es una URL absoluta real:
      `RUTA_ESPERADA`, confirmado en el spec existente), haga clic en el botón de la celda `ACCION`
      de `grddocumentos` y verifique que se abre un popup/ventana nueva navegando exactamente a
      `RUTA_ESPERADA` — usando `page.waitForEvent('popup')` (o el mecanismo equivalente de
      Playwright para `window.open`) sin pasar por ninguna llamada a `getftp` del webservice
      `archivos` (verificar, por ejemplo, que no se dispara ningún `waitForResponse` que matchee
      `controlador=archivos` / `metodo=getftp`).
- [x] 2.2 Correr el spec actualizado contra la instancia local y verificar que pasa en verde
      (incluyendo el caso ya existente de "no undefined") antes de dar la tarea por terminada.
