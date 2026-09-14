## 1. Crear y linkear el webservice PROC_RENOVAR_CONFIG_USU

- [x] 1.1 Invocar la tool MCP `crear_webservice_desde_procedure` con `nombreProcedure: PROC_RENOVAR_CONFIG_USU` sobre el formulario `abm/generacion_servicios_sociales` (COD_PROCESO_SISTEMA 111161007), y verificar en la respuesta que el webservice quedó creado (o reutilizado) y linkeado al formulario.
- [x] 1.2 Consultar los parámetros registrados del webservice recién creado (`consultar_parametros_webservice`) y confirmar que se llaman exactamente `COD_CONFIGURACION` y `COD_USUARIO` (mismo nombre que en la firma del procedure) — el nombre de un parámetro de webservice no siempre coincide con el del SP; si difiere (por ejemplo con un prefijo), anotar el nombre real para usarlo tal cual en la tarea 2.1.
- [x] 1.3 Releer `dependencias/dependencias.json` del formulario y verificar que quedó agregada la entrada `webservices/PROC_RENOVAR_CONFIG_USU.md`, manteniendo también la entrada existente de `PROC_RENOVAR_CONFIG`.

## 2. Modificar el evento BTNRENOVACION_CLICK

- [x] 2.1 Editar directamente `eventos/111161007-100841065-BTNRENOVACION_CLICK.js`: cambiar el nombre del webservice invocado en `WebserviceJKMT.Ejecutar` de `PROC_RENOVAR_CONFIG` a `PROC_RENOVAR_CONFIG_USU`, agregando al objeto de parámetros `COD_USUARIO: _cod_usuario` (con el/los nombre(s) de parámetro confirmado(s) en 1.2), y verificar releyendo el archivo que el cambio quedó como se espera.
- [x] 2.2 Verificar (por lectura del archivo) que el resto del handler no cambió: la validación de `txtCodConfiguracion` vacío, el spinner, el callback de éxito ("Contrato renovado") y el callback de error se mantienen igual que antes.

## 3. Compilar y verificar en frío

- [x] 3.1 Ejecutar `compilar_y_previsualizar` sobre el formulario 111161007 y esperar `exitoso: true`.
- [x] 3.2 Releer en frío `form.json`/`form.html` buscando el control `100841065`/`btnRenovacion` para confirmar que la compilación no alteró la estructura existente del formulario.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Agregar o actualizar `playwright/specs/generacion_servicios_sociales.spec.js` con un caso que seleccione un contrato válido, haga click en `btnRenovacion`, y verifique que se muestra el mensaje "Contrato renovado" (comportamiento observable sin cambios para el usuario final).
- [x] 4.2 Agregar un caso en el mismo spec para el escenario sin contrato seleccionado: click en `btnRenovacion` sin valor en `txtCodConfiguracion` debe mostrar "Debe seleccionar un contrato para renovar" y no invocar ningún webservice.

## 5. Testing con Claude in Chrome

- [x] 5.1 Contra la instancia DESARROLLO real, ejercitar el flujo completo (seleccionar contrato, click en Renovar) y usar `query_database` para confirmar que `CONFIG_CUOTA_PER_RENOVA.COD_USUARIO` quedó con el usuario de la sesión de prueba tras la renovación, antes de dar por cerrado el caso feliz fijado en el spec de Playwright del punto 4.1.

## 6. Verificación manual

- [x] 6.1 Confirmar (con captura o descripción explícita de lo visto) que tras una renovación se generan los mensajes esperados en `MENSAJES_CLIENTES`/`MENSAJES_USUARIOS` mencionando al usuario que renovó — no hay spec de Playwright que cubra esas pantallas de notificaciones en este change, requiere confirmación explícita del desarrollador.
