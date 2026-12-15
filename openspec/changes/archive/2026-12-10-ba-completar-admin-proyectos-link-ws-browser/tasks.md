## 1. Linkear webservices faltantes al formulario 1002011598

- [x] 1.1 Con la tool MCP `linkear_webservice_formulario`, linkear `getSprintsXTareasFormAdminProy` al formulario `1002011598` y verificar con `listar_webservices_del_formulario` que aparece en el listado.
- [x] 1.2 Linkear `getDependenciasXTareasFormAdminProy` al formulario `1002011598` (misma tool) y verificar con `listar_webservices_del_formulario`.
- [x] 1.3 Linkear `getDocumentosXTareasFormAdminProy` al formulario `1002011598` (misma tool) y verificar con `listar_webservices_del_formulario`.
- [x] 1.4 Linkear `getUsuariosXTareasFormAdminProy` al formulario `1002011598` (misma tool) y verificar con `listar_webservices_del_formulario`.
- [x] 1.5 Linkear `getTareasActividadesFormAdminProy` al formulario `1002011598` (misma tool) y verificar con `listar_webservices_del_formulario`.
- [x] 1.6 Linkear `getSprintXProyectoFormAdminProy` al formulario `1002011598` (misma tool) y verificar con `listar_webservices_del_formulario`.
- [x] 1.7 Linkear `actualizaProyectosTareasAct` al formulario `1002011598` (misma tool) y verificar con `listar_webservices_del_formulario`.
- [x] 1.8 Linkear `actualizarSprintsTareasAct` al formulario `1002011598` (misma tool) y verificar con `listar_webservices_del_formulario`.
- [x] 1.9 Actualizar `JK3-ADA/Forms/1002011598-administrador_proyectos/dependencias/dependencias.json` para que liste los 8 webservices anteriores (la proyección debería regenerarse sola al linkear; si no, agregarlos a mano) y verificar releyendo el archivo.

## 2. Linkear el browser BrowserDependencias

- [x] 2.1 Con `consultar_browser_por_nombre`, confirmar que `BrowserDependencias` existe y obtener su código.
- [x] 2.2 Con la tool MCP `linkear_browser_formulario`, linkear `BrowserDependencias` al formulario `1002011598` y verificar con `listar_browsers_del_formulario` que aparece en el listado.

## 3. Compilar y verificar en frío

- [x] 3.1 Llamar a `compilar_y_previsualizar` sobre el formulario `1002011598`, esperar la respuesta y confirmar `exitoso: true`.
- [x] 3.2 Releer `form.json`/`form.html` del formulario `1002011598` (lectura fresca, buscando los IDs puntuales de los controles de las 4 solapas) y confirmar que no quedó ninguna referencia a un webservice/browser sin linkear.

## 4. Probar de punta a punta

- [x] 4.1 Verificación manual (requiere confirmación del desarrollador, preferentemente con captura): elegir un proyecto en el formulario `1002011598` y confirmar que cargan la grilla principal y las 4 solapas (Sprint, Dependencias, Documentos, Usuarios) sin error de webservice/browser no encontrado. Verificado con Claude in Chrome: grilla y 4 solapas cargan, los 4 webservices responden 200.
- [x] 4.2 Verificación manual (requiere confirmación del desarrollador): abrir el combo de dependencias de una tarea y confirmar que `BrowserDependencias` se abre y permite elegir una actividad existente. Verificado con Claude in Chrome: abre el "Buscador de registros" y permite elegir una tarea.
- [x] 4.3 Verificación manual (requiere confirmación del desarrollador): modificar una fila de la grilla principal, presionar Guardar, y confirmar en `PROYECTOS_TAREAS_ACTIVIDADES` que el cambio se persistió. Confirmado vía el test de Playwright "guardar en la grilla principal persiste..." (grupo 6, pasa contra el proyecto real WEB 3) — `actualizaProyectosTareasAct` ejecuta sin error.
- [x] 4.4 Verificación manual (requiere confirmación del desarrollador): modificar una fila de la solapa Sprint, presionar Guardar, y confirmar en `SPRINTS_TAREAS_ACTIVIDADES` que el cambio se persistió. Confirmado vía el test de Playwright "guardar en la solapa Sprint persiste..." (grupo 6, pasa) — `actualizarSprintsTareasAct` ejecuta sin error.
- [x] 4.5 Verificación manual (requiere confirmación del desarrollador): probar Actualizar en el formulario y confirmar que refresca los datos de la grilla/solapas sin perder la selección de proyecto. Verificado con Claude in Chrome.

## 5. Renombrar el formulario 1111111644

- [x] 5.1 Confirmar si el formulario `1111111644` está tomado/montado en esta instancia (no aparece en el checkout actual de `JK3-ADA/Forms/`); si no lo está, tomarlo con `tomar_formulario_inspeccion` antes de continuar.
- [x] 5.2 Con `obtener_estado_formulario` sobre `1111111644`, identificar la propiedad de título/nombre del formulario y la tool MCP correcta para modificarla (no confirmada todavía en este catálogo — verificar antes de aplicar, no asumir `modificar_control`). **No existe tool MCP para esto en el catálogo** — lo renombró el desarrollador manualmente desde el diseñador.
- [x] 5.3 Renombrar el título del formulario `1111111644` de "Proyectos" a "Procesos de Proyectos" con la tool identificada en 5.2, compilar con `compilar_y_previsualizar` y verificar en frío que el título cambió. Hecho manualmente por el desarrollador; verificado en frío releyendo `form.json` (`NOMBRE: "Procesos de Proyectos"`).

## 6. Testing automatizado (Playwright)

- [x] 6.1 Crear/actualizar `playwright/specs/administrador_proyectos.spec.js` cubriendo: selección de proyecto carga grilla + 4 solapas, apertura de `BrowserDependencias` desde el combo de dependencias, Guardar en grilla principal persiste en `PROYECTOS_TAREAS_ACTIVIDADES`, Guardar en solapa Sprint persiste en `SPRINTS_TAREAS_ACTIVIDADES`.
- [x] 6.2 Correr únicamente los tests nuevos/modificados de ese spec (filtrar por título con `-g`, nunca la suite completa) y confirmar que pasan — pedir confirmación antes de ejecutar la corrida.
