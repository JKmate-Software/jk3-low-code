## 1. Base de datos

- [x] 1.1 Escribir el script del stored procedure `PROC_GET_SALIDAS_FUN_DIA_INST` en `db-scripts/salidasFunerariaInstalacion/pendientes/PROC_GET_SALIDAS_FUN_DIA_INST.sql`, replicando la estructura UNION ALL ("Cierre" / "Sin coordinación") de `PROC_GET_SALIDAS_FUN_DIA`, con el join a `ENTIDADES` para `DESTINO` resuelto vía `SERVICIO_SEPELIO.COD_ENTIDAD_RET_INSTAL` en vez de `COD_ENTIDAD_DESTINO`.
- [x] 1.2 Pedir confirmación explícita del desarrollador antes de ejecutar el script. Si el agente puede ejecutarlo (`query_database`), hacerlo tras la confirmación y mover el archivo a `db-scripts/salidasFunerariaInstalacion/aplicados/` con prefijo `AAAAMMDD-`. Si no, esperar a que el desarrollador confirme que lo aplicó manualmente y recién entonces mover el archivo.

## 2. Formulario — estructura

- [x] 2.1 El formulario `abm/salidasFunerariaInstalacion` ya está montado/checkout para este desarrollador en `JK3-ADA/Forms/1125813954-salidasFunerariaInstalacion/` — no hace falta `tomar_formulario_inspeccion` (esa tool deja el formulario en modo solo-lectura, lo cual bloquearía las tasks de edición siguientes).
- [x] 2.2 Fijar `COD_PLANTILLA_JK3 = 1117440` en el formulario destino (hecho manualmente por el desarrollador en el IDE, no hay tool MCP para cabecera de formulario existente). `MODULO_FUNERARIA` queda **desactivado** a pedido explícito del desarrollador — activarlo haría aparecer el formulario en el menú, y no se quiere eso — divergencia intencional respecto a `abm/salidasFuneraria`.
- [x] 2.3 Con `crear_control`, creado el control HTMLBOX (`CONTROL_FORM_11258217`) en `abm/salidasFunerariaInstalacion`, clon del HTML/CSS del HTMLBOX de `abm/salidasFuneraria` con el label del encabezado "Origen — Destino" cambiado a "Origen — Instalación". Nota de entorno: `crear_control` devolvió `RESULTADO/MENSAJE: null` (falso negativo) en varios intentos — el/los control(es) sí se crearon en BD; se verificó y limpió vía `query_database`/`eliminar_control` (ver resumen final).
- [x] 2.4 Con `crear_evento_formulario`, creado el evento de formulario (nombre real `SCRIPTS`, `cod_tipo_evento` 1030 — la task lo mencionaba como `FORM_SCRIPTS`, nombre del archivo/función, no el nombre de evento que espera la tool), partiendo del JS de `eventos/1125813951-FORM_SCRIPTS.js`, cambiando el webservice invocado a `PROC_GET_SALIDAS_FUN_DIA_INST`.

## 3. Webservice y dependencias

- [x] 3.1 Webservice `PROC_GET_SALIDAS_FUN_DIA_INST` (código 1125864) creado con `crear_webservice_desde_procedure` y linkeado al formulario en la misma llamada.
- [x] 3.2 Verificado en `dependencias/dependencias.json` del formulario.

## 4. Compilación y verificación

- [x] 4.1 `compilar_y_previsualizar` ejecutado dos veces (la segunda tras corregir `TEXTO` del HTMLBOX, ver nota en 2.3) — `exitoso: true` ambas veces.
- [x] 4.2 Releído `form.json`/`form.html` en frío: HTMLBOX `CONTROL_FORM_11258217` presente con el HTML/CSS completo y label "Origen — Instalación", evento `SCRIPTS`/`FORM_SCRIPTS` presente y con `WebserviceJKMT.Ejecutar("PROC_GET_SALIDAS_FUN_DIA_INST", ...)`.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Creado `playwright/specs/salidas_funeraria_instalacion.spec.js` (3 tests: carga inicial del día actual, navegación con flechas, columna destino con nombre de instalación). Corrido con el toolchain de la instancia DESARROLLO real (`npm test -- specs/salidas_funeraria_instalacion.spec.js`) — 3/3 passed.

## 6. Verificación manual

- [x] 6.1 Confirmado explícitamente por el desarrollador: reloj en vivo, resaltado de la fila "próxima a salir" y refresco automático cada 1 minuto funcionan igual que en `abm/salidasFuneraria`.
