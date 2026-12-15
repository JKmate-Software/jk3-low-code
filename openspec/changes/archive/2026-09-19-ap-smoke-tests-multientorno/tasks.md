## 1. Resolución de entorno por project

- [x] 1.1 Reescribir `playwright/playwright.config.js` para que lea `playwright/local/*.json` y emita un project por archivo: `name` = nombre del archivo sin extensión, `use.baseURL` = su `baseUrl`, credenciales en `metadata` del project (design D1).
- [x] 1.2 Manejar el caso borde de `playwright/local/` vacío o inexistente: la corrida debe terminar con un mensaje explicando que hay que crear un `playwright/local/<Entorno>.json` (ver `docs/testing/playwright-config.md`), no con un error opaco de Playwright.
- [x] 1.3 Cambiar la firma de `abrirFormulario` en `playwright/helpers/login.js` a `{ page, formulario, escenario? }`, resolviendo `baseUrl` y credenciales desde el project activo (`testInfo.project`) en vez de `loadConfig(instancia)` (design D2).
- [x] 1.4 Conservar `credenciales.porFormulario` y `credenciales.porEscenario` como overrides de usuario dentro del entorno resuelto (design D2).
- [x] 1.5 Quitar el argumento `instancia` de los 35 archivos de `playwright/specs/` sin tocar todavía sus aserciones, y verificar que la suite sigue corriendo contra `DESARROLLO` igual que antes (migración paso 1).

## 2. Sesión reutilizada y preflight de entorno

- [x] 2.1 Agregar un `globalSetup` que, por cada project, verifique con una petición liviana y timeout corto que su `baseUrl` responde, y registre el resultado en un archivo de estado de la corrida (design D8).
- [x] 2.2 En el mismo `globalSetup`, autenticar una vez por dupla (entorno, usuario) y persistir el `storageState` resultante; los tests parten de esa sesión en vez de loguearse cada uno (design D7).
- [x] 2.3 Hacer que `abrirFormulario` detecte una sesión vencida (la navegación termina en `/account/login`) y rehaga el login en lugar de fallar (design D7).
- [x] 2.4 Omitir con motivo "entorno inalcanzable" los tests de un project marcado como caído en 2.1, sin intentar navegar, y dejar que los demás projects corran normalmente (design D8).
- [x] 2.5 Hacer que `playwright/run-tests.js` lea el reporte JSON de la corrida y salga con un código propio cuando hubo entornos inalcanzables sin fallas de aserción, distinto del código de éxito y del de fallas de tests (design D8).
- [x] 2.6 Verificar que el modal obligatorio "Cajas" que hoy maneja `abrirFormulario` siga contemplado en el login de `globalSetup`, ya que ahora ocurre una sola vez por sesión y no por test.

## 3. Ritual smoke

- [x] 3.1 Crear `playwright/helpers/smoke.js` con el ritual: abrir el formulario, desplegar cada combo, togglear cada check, cargar un valor en cada campo de fecha y verificar que cada grilla renderice sus columnas, descubriendo los controles desde el DOM renderizado (design D3).
- [x] 3.2 Registrar en el ritual los errores de consola del browser y las respuestas HTTP 500 de la página, y fallar el test informando el mensaje de consola o la URL + código de respuesta.
- [x] 3.3 Garantizar que ninguna aserción del ritual dependa de datos: un combo sin opciones no falla mientras se haya desplegado sin error.
- [x] 3.4 Contabilizar cuántos controles de cada tipo ejercitó el ritual y fallar el test si un formulario abrió correctamente pero no se encontró ningún control de ningún tipo (mitigación del riesgo R2 de `design.md`).

## 4. Manifiesto de formularios

- [x] 4.1 Ejecutar `SELECT * FROM PROC_GET_PROCESOS_SISTEMAS_WEB` con la tool `query_database` del MCP `jk3-<Instancia>` (consulta de solo lectura, sin DDL ni INSERT) y determinar con el resultado real qué columna arma la URL `/abm/<...>` (Open Question de `design.md`).
- [x] 4.2 Definir el formato del manifiesto versionado (`playwright/formularios.json` o equivalente) con, por formulario: `COD_PROCESO_SISTEMA`, `NOMBRE`, el identificador de URL resuelto en 4.1, los flags `MODULO_*` y una marca opcional de exclusión del ritual genérico (design D4, D5).
- [x] 4.3 Documentar el procedimiento de regeneración del manifiesto vía MCP, de modo que el diff resultante sea revisable antes de commitear (design D4).
- [x] 4.4 Crear el spec genérico (`playwright/specs/_smoke.spec.js` o equivalente) que itere el manifiesto y emita un test por formulario, nombrado de forma que el filtro por formulario del punto 6.1 lo alcance.
- [x] 4.5 Validar el spec genérico con un manifiesto reducido (un puñado de formularios) antes de generar el completo (migración paso 2).

## 5. Disponibilidad de un formulario por entorno

- [x] 5.1 **Spike**: verificar contra un entorno real qué devuelve JK3 al navegar a `/abm/<formulario-inexistente>` y a un formulario sobre el que el usuario no tiene permiso; determinar si ambas señales son distinguibles entre sí y de un error real de apertura (design D6).
- [x] 5.2 Según el resultado del spike, fijar el mecanismo: detección en runtime si la señal es inequívoca, o cruce declarativo de los flags `MODULO_*` del manifiesto contra los módulos activos declarados en `playwright/local/<Entorno>.json` si es ambigua (design D6).
- [x] 5.3 Implementar el mecanismo elegido de modo que el formulario no disponible quede omitido con motivo explícito (inexistente en esa base vs. sin permiso), nunca fallido.
- [x] 5.4 Implementar la regla dura: ante una señal que no se reconoce con certeza como "no disponible", el test falla (design D6).

## 6. Migración de los specs existentes

- [x] 6.1 Definir y verificar el filtro documentado para correr solo los tests de un formulario puntual (`npm test -- -g "<formulario>"`), combinable con `--project=<Entorno>`.
- [x] 6.2 Reducir los 35 specs de `playwright/specs/` al ritual smoke: eliminar los que queden cubiertos íntegramente por el genérico (su formulario ya está en el manifiesto) y dejar como spec puntual solo los que conserven un paso que el genérico no puede inferir (design D5, D10).
- [x] 6.3 Revisar si `playwright/helpers/xlsx-builder.js` sigue usado tras 6.2 y, si ya no lo usa ningún spec, eliminarlo.
- [x] 6.4 Generar el manifiesto completo (4.1-4.3) y verificar que ningún formulario quede a la vez en el manifiesto y en un spec puntual sin que esa doble ejecución sea una decisión explícita y visible.

## 7. Documentación

- [x] 7.1 Actualizar `docs/testing/playwright-config.md`: schema del archivo de entorno, projects generados desde `playwright/local/*.json`, cómo sumar un entorno, qué significa cada resultado (fallado / omitido por no disponible / omitido por entorno inalcanzable).
- [x] 7.2 Actualizar `playwright/README.md`: el filtro por formulario reemplaza a "correr el archivo de spec del formulario", el criterio para escribir un spec puntual en vez de dejarlo al genérico (design D5), y el procedimiento de regeneración del manifiesto.
- [x] 7.3 Dejar explícito en `playwright/README.md` que la suite automatizada responde "¿el formulario abre y sus controles responden?" y nunca "¿el circuito de negocio funciona?" — un verde no es aval funcional (riesgo asumido en `design.md`).
- [x] 7.4 Actualizar la regla de ejecución acotada de `CLAUDE.md` para que refleje el filtro por formulario en lugar de la instrucción anterior por archivo de spec.

## 8. Testing automatizado (Playwright)

El objeto de este change es la propia infraestructura de Playwright, así que la verificación se hace ejecutando la suite en distintas configuraciones y contrastando el resultado esperado:

- [x] 8.1 Corrida sin `--project` en una máquina con más de un `playwright/local/*.json`: se ejecuta contra todos los entornos y el reporte identifica el entorno de cada resultado.
- [x] 8.2 Corrida con `--project=<Entorno>`: se ejecuta solo ese entorno.
- [x] 8.3 Corrida del filtro por formulario (`-g`): se ejecutan solo los tests de ese formulario, en todos sus entornos y acotado a uno.
- [ ] 8.4 Corrida contra dos entornos con bases distintas (ej. DESARROLLO y LOCAL/Chile) sobre un formulario presente en ambos: mismo resultado en los dos, confirmando que el ritual no depende de datos.
  - PENDIENTE: esta máquina solo tiene `playwright/local/DESARROLLO.json`. Queda por verificar cuando haya un segundo entorno configurado (decisión del desarrollador, 2026-09-20).
- [x] 8.5 Corrida contra un formulario no disponible en un entorno: queda omitido con motivo, no fallido, y el resto de la corrida continúa.
- [x] 8.6 Verificar en el reporte de una corrida de N tests sobre un mismo entorno que el login se ejecutó una sola vez para ese entorno.
- [x] 8.7 Simular un entorno inalcanzable (un `baseUrl` apuntando a un host/puerto que no responde en un archivo de entorno descartable): sus tests quedan omitidos con motivo "entorno inalcanzable", los otros entornos corren igual, la detección es inmediata y `run-tests.js` devuelve el exit code diferenciado.
- [x] 8.8 Provocar un error de consola o una respuesta 500 en un formulario y confirmar que el ritual lo reporta como falla con el detalle correspondiente.

## 9. Verificación manual

Solo para lo que ninguna corrida automatizada puede confirmar por sí sola:

- [x] 9.1 Confirmación del desarrollador de que el diff del manifiesto generado se corresponde con los formularios web que espera ver (el catálogo es la fuente, pero que la lista sea la correcta es criterio humano).
- [x] 9.2 Confirmación del desarrollador, con captura o descripción explícita, de que el reporte de una corrida multi-entorno distingue de un vistazo las tres causas: falla real, formulario no disponible, entorno inalcanzable.
