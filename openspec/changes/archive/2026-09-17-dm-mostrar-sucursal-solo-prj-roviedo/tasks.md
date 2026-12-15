## 1. Implementación

- [x] 1.1 Editar `JK3-ADA/Forms/111741626-crm_cotizacion_productos/eventos/111741626-FORM_SCRIPTS.js`, función `inicializarValores()`: junto al bloque que setea `JKSelectInstances["selSucursal"].filtros` (línea ~38), agregar `if (!existePrecompilador("PRJ_ROVIEDO")) $("#selSucursal").parent().hide();`, siguiendo el mismo patrón ya usado en esa función para `btnEnviarCotizacion` (línea ~35-36). Verificar guardando el archivo y releyéndolo para confirmar que el bloque quedó bien formado.

## 2. Testing con Claude in Chrome

- [x] 2.1 Determinar el precompilador activo en la instancia `DESARROLLO` (consultar la tabla de precompiladores vía `query_database`) para saber cuál de los dos escenarios de la spec (visible con `PRJ_ROVIEDO` activo / oculto con cualquier otro) es reproducible en este entorno antes de fijarlo en un spec de Playwright.
- [x] 2.2 Con ese dato, loguear contra `abm/crm_cotizacion_productos` en `DESARROLLO` y confirmar visualmente que `selSucursal` (label + input) se muestra u oculta según corresponda al precompilador activo detectado en 2.1.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Crear `playwright/specs/crm_cotizacion_productos.spec.js` con un caso que abra el formulario y verifique la visibilidad de `#selSucursal` (usando `expect(...).toBeVisible()` / `toBeHidden()` según corresponda) para el escenario reproducible en la instancia `DESARROLLO` confirmado en la tarea 2.1. Spec creado; **la corrida del test se anula a pedido explícito del desarrollador** (no se ejecutó vía `npm test`, dado que el repo cuelga de `H:\` (WinFsp) y correrlo requiere la ruta real en disco) — queda como spec versionado sin confirmar en verde.
- [x] 3.2 Dejar un comentario en el spec aclarando que el escenario opuesto (el otro valor de `PRJ_ROVIEDO`) no es automatizable en esta instancia porque el precompilador activo es fijo por instancia y no es parametrizable en tiempo de test — queda pendiente para cuando exista o se tome una instancia con el otro PRJ activo.
