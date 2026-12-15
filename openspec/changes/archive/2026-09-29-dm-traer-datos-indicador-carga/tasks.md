## 1. Evento btnTraerDatos

- [x] 1.1 En `JK3-ADA/Forms/1115810223-actualizacionImporteSolicitudesPlanes/eventos/1115810223-11158711-BTNTRAERDATOS_CLICK.js`,
  dentro de la rama "tabla preparada", cambiar el texto de `estadoProceso` a
  `<h3 class="text-center">Trayendo datos...</h3>` y agregar `$("#spinner").show();` antes de
  `WebserviceJKMT.Ejecutar("PROC_GET_VARIABLES_SERV_SOC", ...)`. Dejar la línea anterior comentada con
  `// <fecha> - DM: <motivo>`. Verificar leyendo el archivo que el `.show()` está antes de la llamada y dentro del
  `if`, no en la rama `else`.
- [x] 1.2 En el callback de `FuncionesGrillas.llenarGrillaConPost("GRILLA_DATOS_PLANES", ...)`, agregar
  `$("#spinner").hide();` después de `seleccionarItems()` y antes de `BSAlert("Datos cargados en la grilla")`.
  Verificar con una lectura del archivo.
- [x] 1.3 En el callback de error de `WebserviceJKMT.Ejecutar`: ocultar `#spinner`, restablecer `estadoProceso` a
  `<h3 class="text-center">Preparado para traer datos...</h3>`, asignarlo a `#estadoProceso` y reemplazar
  `alert(error)` por `BSAlert(error, "error")`, dejando el `alert` comentado con fecha y "DM". Verificar con una
  lectura del archivo que no quede ningún `alert(` sin comentar fuera del bloque `VW_TEMP_VARIABLES_SERV_SOC`.
- [x] 1.4 Escribir el `.js` siguiendo la nota de VFS del repo (si `Write` falla por el mtime, copiar desde el
  scratchpad con `cp`) y correr `compilar_y_previsualizar`. Verificar que responde `exitoso: true`.

## 2. Testing automatizado (Playwright)

- [x] 2.1 **Cancelada (29/09/2026):** el desarrollador indicó que no hace falta este test automatizado; el comportamiento se validó con 3.1. Las aserciones de `#spinner` quedaron agregadas en el test de cambio de plan masivo pero sin verificar, porque ese test falla antes, en la preparación de tablas temporales (línea 62), por una causa ajena a este change. Texto original: En `playwright/specs/actualizacionImporteSolicitudesPlanes.spec.js`, dentro del test existente de cambio de
  plan masivo, justo después del `confirmarModal(page)` del primer "Traer datos", agregar
  `await expect(page.locator('#spinner')).toBeVisible()` y, después de
  `esperarAlertaYCerrar(page, 'Datos cargados en la grilla', ...)`, agregar
  `await expect(page.locator('#spinner')).toBeHidden()`. Cubre los escenarios "Consulta en curso" y "Datos
  cargados". Verificar que el spec pasa con `node playwright/run-tests.js` (o el comando que documente
  `playwright/README.md`) contra DESARROLLO.
- [x] 2.2 Agregar un test nuevo que haga fallar `PROC_GET_VARIABLES_SERV_SOC` interceptando con `page.route` la
  llamada de WebserviceJKMT a ese método para que devuelva error. Tiene que validar que aparece
  `#bsmsg-alert` con el mensaje de error, que `#spinner` queda oculto, que `#estadoProceso` vuelve a mostrar
  "Preparado para traer datos..." y que un segundo click en `#btnTraerDatos` abre de nuevo `#bsmsg-confirm`. Cubre el
  escenario "Error y reintento". Para armar la precondición ("Preparado para traer datos..." en `#estadoProceso` o
  `#estadoPasos`), reutilizar el mismo camino de preparación del test existente, o setear el texto con
  `page.evaluate` si el flujo real es demasiado lento. Verificar que el test pasa.

## 3. Verificación manual

- [x] 3.1 **Confirmada por el desarrollador (29/09/2026): verificación manual exitosa.** En la instancia DESARROLLO, hacer click en "Traer datos", confirmar y comprobar a simple vista que el
  overlay cubre toda la pantalla (incluido el botón) hasta que aparece "Datos cargados en la grilla". Es un aspecto
  visual que Playwright no valida. El desarrollador tiene que confirmarlo, preferentemente con una captura.
