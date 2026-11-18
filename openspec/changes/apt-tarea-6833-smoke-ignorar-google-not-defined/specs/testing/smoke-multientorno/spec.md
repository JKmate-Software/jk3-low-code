# Spec Delta

## MODIFIED Requirements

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
