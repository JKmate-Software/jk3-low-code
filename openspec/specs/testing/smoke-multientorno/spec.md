# smoke-multientorno Specification

## Purpose

Define cómo se configuran, seleccionan y ejecutan los tests automatizados de formularios de JK3 contra varios entornos (bases de datos) heterogéneos, de modo que un mismo test escrito en un entorno valga en todos los demás sin edición, y que un fallo de infraestructura o un formulario no disponible nunca se confunda con una regresión del formulario bajo prueba.

## Requirements

### Requirement: El entorno no se declara en el spec

Un archivo de test SHALL definir únicamente qué formulario ejercita, nunca contra qué entorno corre. El helper `abrirFormulario` SHALL recibir `{ page, formulario }` y obtener `baseUrl` y credenciales del project de Playwright activo. El parámetro `instancia` SHALL desaparecer de la firma de `abrirFormulario` y de todos los archivos de `playwright/specs/`.

#### Scenario: Un spec corre en un entorno distinto sin editarlo

- **WHEN** un desarrollador con `playwright/local/DESARROLLO.json` y `playwright/local/HONDURAS.json` ejecuta el mismo archivo de spec contra ambos entornos
- **THEN** el spec se ejecuta en los dos sin que su código se modifique, logueando en cada uno con las credenciales de su propio archivo de entorno

#### Scenario: Un spec no puede fijar el entorno

- **WHEN** se revisa cualquier archivo de `playwright/specs/`
- **THEN** ninguno pasa un nombre de entorno literal (DESARROLLO, HONDURAS, PLENITEST, LOCAL, PLENITUD) como argumento de `abrirFormulario`

### Requirement: Los entornos disponibles se derivan de los archivos presentes en la máquina

`playwright.config.js` SHALL generar un project de Playwright por cada archivo `playwright/local/<Entorno>.json` presente, nombrando el project igual que el archivo. Agregar o quitar un entorno SHALL requerir únicamente agregar o quitar ese archivo, sin editar código ni configuración versionada.

#### Scenario: Corrida sin selección explícita de entorno

- **WHEN** un desarrollador con `DESARROLLO.json`, `HONDURAS.json` y `LOCAL.json` corre la suite sin pasar `--project`
- **THEN** la suite se ejecuta contra los tres entornos, y el reporte identifica a qué entorno pertenece cada resultado

#### Scenario: Corrida acotada a un entorno

- **WHEN** un desarrollador corre la suite con `--project=HONDURAS`
- **THEN** solo se ejecutan tests contra el entorno HONDURAS y ninguno contra los demás

#### Scenario: Sumar un entorno de testing

- **WHEN** se agrega `playwright/local/TESTING1.json` con su `baseUrl` y credenciales
- **THEN** la siguiente corrida sin `--project` incluye ese entorno, sin ningún cambio en archivos versionados del repo

### Requirement: El ritual smoke es portable entre bases

El ritual smoke SHALL verificar únicamente comportamiento, no datos: que el formulario abra, que cada combo se despliegue sin error, que cada check cambie de estado, que cada campo de fecha y de texto acepte un valor, que cada grilla renderice sus columnas, que la consola del browser no registre errores de JavaScript y que ninguna respuesta HTTP de la página sea 500. El ritual SHALL NOT assertear cantidades de opciones, identificadores de registros ni valores concretos de datos.

Por "error de JavaScript" se entiende una excepción no capturada (`pageerror`) o un `console.error` emitido por el código del formulario. Los mensajes con que el browser reporta en consola una descarga de recurso fallida (`Failed to load resource: ... 404`) SHALL NOT contar como error: medidos contra un entorno real son idénticos en todos los formularios y provienen de assets de la plataforma ausentes en el servidor, así que no dicen nada del formulario bajo prueba. Un error del servidor se detecta por la vía de las respuestas HTTP 5xx.

Tampoco SHALL contar como error, se registren como `console.error` o como `pageerror`, los mensajes que emite la propia plataforma y no el formulario: el aviso de versión de CKEditor 4 (`This CKEditor <versión> version is not secure...`) y la excepción `google is not defined` del helper de mapas de la plataforma cuando el script de Google Maps no está cargado. El filtro SHALL reconocer esos mensajes exactos: cualquier otra excepción, incluido cualquier otro `ReferenceError`, sigue contando como error.

El ritual SHALL contabilizar, por tipo de control, cuántos encontró y cuántos llegó a accionar, y SHALL fallar si un formulario abrió correctamente y no se encontró ningún control de ningún tipo. El corte SHALL ser sobre los controles encontrados, no sobre los accionados: un ABM abre en modo consulta con sus controles deshabilitados, y accionar cero ahí es el comportamiento correcto.

#### Scenario: El mismo ritual pasa en bases con datos distintos

- **WHEN** el ritual smoke corre sobre un formulario que existe en DESARROLLO (Argentina) y en LOCAL (Chile), con conjuntos de datos completamente distintos
- **THEN** el resultado es el mismo en ambos entornos, porque ninguna aserción depende del contenido de los datos

#### Scenario: Un combo vacío no es una falla

- **WHEN** el ritual smoke despliega un combo que en ese entorno no tiene ninguna opción cargada
- **THEN** el test no falla, siempre que el combo se haya desplegado sin error

#### Scenario: Un error de JavaScript en el formulario falla el test

- **WHEN** al abrir el formulario o ejercitar sus controles la página lanza una excepción no capturada o el formulario emite un `console.error`
- **THEN** el test falla e informa el mensaje registrado

#### Scenario: Un asset de plataforma faltante no falla el test

- **WHEN** el browser registra en consola `Failed to load resource` por un asset estático que el servidor no tiene, sin que haya ningún error de JavaScript
- **THEN** el test no falla por ese mensaje

#### Scenario: El aviso de versión de CKEditor no falla el test

- **WHEN** un formulario que inicializa un editor con `CKEDITOR.replace` (p. ej. `1111111731-articulos`, campo `INFORMACION`) emite por `console.error` `This CKEditor 4.16.0 version is not secure...`, sin ningún otro error de JavaScript
- **THEN** el test no falla por ese mensaje

#### Scenario: La excepción "google is not defined" de la plataforma no falla el test

- **WHEN** al abrir un formulario la página lanza la excepción no capturada `google is not defined` (registrada como `pageerror: google is not defined`) porque el script de Google Maps no está cargado, sin ningún otro error de JavaScript
- **THEN** el test no falla por esa excepción

#### Scenario: Otra excepción no capturada sigue fallando el test

- **WHEN** la página lanza una excepción no capturada distinta de `google is not defined`, por ejemplo `ReferenceError: miVariable is not defined` o `google.maps is undefined`, aunque también se haya registrado `google is not defined`
- **THEN** el test falla e informa esa otra excepción

#### Scenario: Un formulario sin ningún control reconocible falla el test

- **WHEN** el formulario abre correctamente pero el ritual no encuentra ningún combo, check, campo de fecha, campo de texto ni grilla
- **THEN** el test falla indicando que o el formulario no tiene controles o los selectores que genera JK3 dejaron de reconocerse

#### Scenario: Un formulario con los controles deshabilitados no falla el test

- **WHEN** el ritual abre un ABM en modo consulta, encuentra sus controles y ninguno está habilitado para accionarse
- **THEN** el test no falla, y el resultado registra cuántos controles se encontraron y cuántos se accionaron

#### Scenario: Una respuesta 500 falla el test

- **WHEN** durante la corrida del ritual el servidor responde HTTP 500 a alguna petición de la página
- **THEN** el test falla e informa la URL y el código de respuesta

### Requirement: La lista de formularios a probar se genera desde la base de datos

El repositorio SHALL contener un manifiesto versionado de formularios a smoke-testear, generado a partir del catálogo de procesos del sistema mediante una consulta de solo lectura, y SHALL ofrecer un comando para regenerarlo. El manifiesto SHALL NOT derivarse del contenido de `JK3-ADA/Forms/`, cuyo checkout varía por desarrollador.

#### Scenario: Regenerar el manifiesto

- **WHEN** un desarrollador ejecuta el comando de regeneración del manifiesto
- **THEN** el manifiesto queda actualizado con los formularios del catálogo de la base consultada, y el diff resultante es revisable antes de commitear

#### Scenario: Un test por formulario del manifiesto

- **WHEN** se corre el spec genérico
- **THEN** se emite un test independiente por cada formulario del manifiesto, identificable por el nombre del formulario en el reporte

#### Scenario: La generación no modifica la base

- **WHEN** se ejecuta el comando de regeneración
- **THEN** no se ejecuta ningún DDL ni INSERT: la operación es de solo lectura sobre el catálogo

### Requirement: Un formulario puede tener un spec propio

Cuando el ritual genérico no alcanza para un formulario, SHALL ser posible escribir un spec puntual para ese formulario que use los mismos helpers y corra bajo los mismos projects que el spec genérico, sin mecanismo de configuración paralelo.

#### Scenario: Spec puntual multi-entorno

- **WHEN** existe un spec puntual para un formulario y la suite corre sin `--project`
- **THEN** ese spec se ejecuta contra todos los entornos disponibles, igual que los tests generados desde el manifiesto

#### Scenario: Sin doble cobertura no deseada

- **WHEN** un formulario tiene un spec puntual que reemplaza al ritual genérico
- **THEN** el formulario queda excluido de la generación desde el manifiesto, o su doble ejecución es una decisión explícita y visible en el manifiesto

### Requirement: Un formulario no disponible en un entorno se reporta como omitido

Cuando un formulario del manifiesto no existe en la base de un entorno, el test SHALL quedar registrado como omitido con un motivo explícito, y SHALL NOT registrarse como fallido. Ante una señal que no se reconozca con certeza como "no disponible", el test SHALL fallar.

El permiso de un usuario sobre un proceso SHALL NOT tratarse como causa de omisión: en JK3 el permiso gobierna el menú y no la ruta `/abm/<formulario>`, así que un usuario sin permiso abre el formulario igual y no hay señal que detectar.

#### Scenario: Formulario inexistente en esa base

- **WHEN** el spec genérico intenta abrir un formulario que no existe en la base de ese entorno
- **THEN** el test queda omitido con un motivo que indica que el formulario no está disponible en ese entorno, y la corrida del resto de los formularios continúa

#### Scenario: Un error real no se disfraza de omisión

- **WHEN** el formulario existe y es accesible pero su apertura falla
- **THEN** el test falla, no queda omitido

#### Scenario: Una señal desconocida no se toma como omisión

- **WHEN** la navegación no deja al browser en un formulario y tampoco produce la señal conocida de formulario inexistente
- **THEN** el test falla en lugar de quedar omitido

### Requirement: La sesión se reutiliza dentro de un entorno

La corrida SHALL autenticarse una vez por entorno y reutilizar esa sesión en los tests de ese entorno, en vez de ejecutar el login completo en cada test.

#### Scenario: Un solo login por entorno

- **WHEN** se corren N tests contra un mismo entorno en una corrida
- **THEN** el formulario de login se completa una sola vez para ese entorno y los N tests parten de la sesión ya establecida

#### Scenario: Sesión expirada o inválida

- **WHEN** la sesión reutilizada ya no es válida al momento de abrir un formulario
- **THEN** la corrida vuelve a autenticarse en ese entorno en lugar de fallar los tests por sesión vencida

### Requirement: Un entorno inalcanzable se distingue de una regresión

Antes de ejecutar los tests de un entorno, la corrida SHALL verificar que su `baseUrl` responde. Si no responde, todos los tests de ese entorno SHALL quedar omitidos con el motivo "entorno inalcanzable", los demás entornos SHALL ejecutarse igual, y el resultado de la corrida SHALL permitir distinguir esa causa de una falla de aserciones, tanto en el reporte como en el código de salida de `run-tests.js`.

#### Scenario: Servidor de un entorno caído

- **WHEN** el `baseUrl` de un entorno no responde y el desarrollador corre la suite sin `--project`
- **THEN** ese entorno queda omitido con el motivo "entorno inalcanzable", los entornos restantes se ejecutan normalmente, y el reporte lo informa en un solo lugar en vez de repetir `net::ERR_CONNECTION_TIMED_OUT` en cada test

#### Scenario: Código de salida diferenciado

- **WHEN** la corrida termina sin fallas de aserción pero con al menos un entorno inalcanzable
- **THEN** `run-tests.js` termina con un código de salida distinto del de una corrida exitosa y distinto del de una corrida con fallas de aserción

#### Scenario: El chequeo no cuesta la corrida entera

- **WHEN** un entorno está caído
- **THEN** la corrida lo detecta en el chequeo previo, sin esperar el timeout de navegación de cada test de ese entorno

### Requirement: La ejecución se puede acotar a un formulario

SHALL existir una forma documentada de ejecutar únicamente los tests de un formulario puntual, para usarla al trabajar sobre ese formulario en lugar de correr la suite completa.

#### Scenario: Correr solo el formulario tocado

- **WHEN** un desarrollador trabaja sobre un formulario y quiere verificarlo
- **THEN** puede ejecutar solo los tests de ese formulario mediante el filtro documentado, en todos sus entornos o acotado a uno con `--project`

#### Scenario: La documentación refleja la forma vigente

- **WHEN** se consulta `playwright/README.md`, `docs/testing/playwright-config.md` o `CLAUDE.md`
- **THEN** describen el filtro por formulario vigente, y no la instrucción anterior de correr el archivo de spec del formulario
