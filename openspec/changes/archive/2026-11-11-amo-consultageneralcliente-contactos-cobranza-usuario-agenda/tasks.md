## 1. Preparación

- [x] 1.1 El desarrollador toma (checkout) el formulario `1002011519-consultageneralcliente` y el reporte `contactosCobranza` (1117492) desde el IDE; el agente no los toma por él (`tomar_formulario_inspeccion` es modo solo lectura y rechaza escrituras). Verificar con `query_database` que `PROCESOS_SISTEMAS.COD_DESARROLLADOR` (1002011519) y `REPORTES_WEB.COD_DESARROLLADOR` (1117492) quedaron con el desarrollador, y que `JK3-ADA/Forms/1002011519-consultageneralcliente/` aparece montado con su `AGENTS.md` (leerlo antes de seguir).
- [x] 1.2 Respaldar el reporte: `obtener_json_reporte` (1117492) y guardar el JSON tal cual en `db-scripts/consultageneralcliente/rollback/contactosCobranza-reporte-rollback.json` (D6). Verificar que el archivo tiene el datasource `PROC_GET_MENSAJESCLIE_X_CLIE` y `Text10` con `{PROC_GET_MENSAJESCLIE_X_CLIE.NOMBRE}`.
- [x] 1.3 Cargar el fixture `db-scripts/consultageneralcliente/datos-prueba/contactos-cobranza-categoria-0.sql` en DESARROLLO (fixture descartable, fuera de pendientes/aplicados; por `firebird-desarrollo` o a mano). Verificar con `SELECT * FROM PROC_GET_AGENDA_EVENTOS_X_CAT(0, <COD_USUARIO de prueba>, NULL)` que devuelve la agenda 1.

## 2. Reporte contactosCobranza

- [x] 2.1 Con `modificar_json_reporte` (1117492), partiendo del JSON de 1.2 (D4): agregar `ALIAS` y `CATEGORIA` (`System.String`) a las columnas del datasource `PROC_GET_MENSAJESCLIE_X_CLIE`; cambiar `Text10` a `{PROC_GET_MENSAJESCLIE_X_CLIE.ALIAS}`; agrandar `PageHeaderBand1` a alto 3.4 y agregar `Text13` (`0,2.6,19,0.6`, centrado) con `Cliente: {PROC_GET_MENSAJESCLIE_X_CLIE.NOMBRE}`. Verificar releyendo con `obtener_json_reporte` que los tres cambios están y que el resto del JSON no cambió.
- [x] 2.2 Revisar el reporte con `capturar_vista_previa_reporte` (o imprimir desde el botón Imprimir `CONTROL_FORM_111746742` para un cliente con mensajes de cobranza): la columna Usuario muestra el `ALIAS` de cada gestión, la columna Categoría sale con el nombre de la categoría y el encabezado muestra el nombre del cliente.

## 3. Eventos de la pestaña Contactos de cobranza

- [x] 3.1 Reescribir completo `CATEGORIA_CC_ONSELECTITEM` (control 111746734, `onSelectItem`; editar el `.js` existente en `eventos/` o `crear_evento_control` con el código entero) según D1: `JKSelectInstances["AGENDA_CC"].clean()` siempre; condición `value !== null && value !== undefined && value !== ""` en lugar de `if(value)`; mantener la carga de `COD_CAT_MENSAJE`, `COD_USUARIO_ING` y `COD_GESTOR` en `JKSelectInstances["AGENDA_CC"].filtros`. Registrar con un `console.log` temporal qué `typeof value` llega con la categoría 0, anotarlo en un comentario y quitar el log. Releer el archivo en frío contra el original.
- [x] 3.2 Reescribir completo `BTN_GUARDAR_CC_CLICK` (control 111746738, `click`) según D2 y D3: variables `let` para `HASTA_CC` y `HORA_CC`; `FECHA_HASTA` solo si `HASTA_CC` tiene valor (si no, `undefined`), con la hora si hay; `FECHA_HORA_AGENDA` = fecha `HASTA_CC` (u hoy) + `HORA_CC` si hay hora; `BSAlert(error)` en los dos callbacks de error; el resto de los parámetros y la recarga de `GRILLA_CC` sin cambios. Registrar el formato real que devuelve `$("#HORA_CC").val()`. Releer el archivo en frío contra el original (todos los parámetros de `PROC_GRABAR_MENSAJE_EVENTO` siguen presentes).
- [x] 3.3 `compilar_y_previsualizar` del formulario, esperar `exitoso: true` y verificar en frío en `form.html` (buscar `CATEGORIA_CC_ONSELECTITEM` y `BTN_GUARDAR_CC_CLICK`) que el código compilado es el nuevo.

- [x] 3.4 Ampliar en el webservice `PROC_GRABAR_MENSAJE_EVENTO` (111121092) los parámetros `FECHA_EVENTO` (11112347) y `FECHA_HASTA` (11112350) de VarChar 8 a VarChar 18 con `modificar_parametro_webservice` (D7; para revertir, volver a 8). Verificar con `consultar_parametros_webservice` que quedaron en 18 y que el resto de los 24 parámetros no cambió.
- [x] 3.5 Con `modificar_control` sobre `AGENDA_CC` (111746733), pasar `CAMPO_DESC_DATASET` de `DESCRIPCION` a `NOMBRE` (D8), enviando también `DATASET`, `CAMPO_CLAVE_DATASET` y `CAMPO_FILTRO` con sus valores actuales. `compilar_y_previsualizar` y verificar en frío en `form.json` las 4 propiedades del control y, en el navegador, que la opción de la categoría 0 muestra "CENTRAL DE SERVICIOS".
- [x] 3.6 En `CATEGORIA_CC_ONSELECTITEM`, dejar de cargar `COD_GESTOR` en `JKSelectInstances["AGENDA_CC"].filtros` (D9; la línea vieja queda comentada). Reescribir el evento completo, releerlo en frío, `compilar_y_previsualizar` y verificar en la base la versión nueva. Verificar en el navegador, con un cliente de DESARROLLO que tenga gestor, que `AGENDA_CC` lista agendas.
  - 2026-11-11: guardado como versión 2 del evento (859 bytes, compilado OK). En DESARROLLO ningún cliente tiene gestor: se simuló cargando "SINDY MAYELA PATRON VALADEZ" en `DatosCliente_Gestor` en el cliente 28785. Los filtros quedaron `{COD_CAT_MENSAJE: 0, COD_USUARIO_ING}`, sin 500 ni errores de JS. La lista con agendas reales se verifica en Tepic (6.1).

## 4. Verificación funcional en DESARROLLO

- [x] 4.1 En el formulario, con un cliente de prueba (p. ej. 28785), pestaña Contactos de cobranza: elegir la categoría 0 y verificar que `AGENDA_CC` lista "CENTRAL DE SERVICIOS"; elegir la agenda, cambiar la categoría y verificar que `AGENDA_CC` queda vacía.
- [x] 4.2 Guardar un seguimiento con categoría 0, agenda 1, `HASTA_CC` y `HORA_CC` cargados. Verificar con `query_database` que el último `MENSAJES_CLIENTES` del cliente tiene `COD_EVENTO` no nulo, que ese `EVENTOS` tiene `COD_AGENDA = 1` y `COD_CLIENTE` del cliente, y que `EVENTOS.FECHA_HASTA` y `MENSAJES_CLIENTES.FECHA_HORA_AGENDA` tienen la fecha y hora elegidas.
- [x] 4.3 Guardar un seguimiento sin `HASTA_CC` (con y sin `HORA_CC`) y sin agenda: se graba sin error, `COD_EVENTO` nulo, y en la pestaña Network la llamada a `PROC_GRABAR_MENSAJE_EVENTO` no lleva `"Invalid date"`.
- [x] 4.4 Imprimir desde Contactos de cobranza para ese cliente y verificar que los seguimientos de 4.2/4.3 aparecen con el `ALIAS` del usuario logueado y el encabezado con el nombre del cliente.
- [x] 4.5 Revertir el fixture con el inverso de su encabezado y verificar que `CAT_MENSAJE` 0 vuelve a `GESTION_COBRANZA = 0` y `CAT_MENSAJE_AGENDA_EVENTOS` no tiene la fila `(0, 1)`.

## 5. Categoría 2026 en Tepic (diagnóstico de solo lectura)

- [x] 5.1 Con `firebird-clientes` (`base` de tepic-test, solo `SELECT`): para `COD_CATEGORIA_MENSAJE = 2026`, revisar `CAT_MENSAJE.GESTION_COBRANZA`, sus filas en `CAT_MENSAJE_AGENDA_EVENTOS` (y si las agendas son públicas o del usuario), qué devuelve `PROC_GET_AGENDA_EVENTOS_X_CAT(2026, <COD_USUARIO>, <gestor>)` para los usuarios que grabaron sus 24 mensajes, y si esos mensajes son anteriores a la configuración de la agenda. Dejar el resultado en `docs/explorations/75235-contactos-cobranza-categoria-2026.md`: si la causa es la misma condición de 3.1 o falta de configuración, cerrar acá; si es otra, describirla para un change aparte (no se corrige en este).
  - 2026-11-11: sin causa propia de la categoría 2026; eran el webservice (D7) y el filtro COD_GESTOR (D9). Mensaje 7945 (categoría 2026) con evento 773. Detalle en docs/explorations/75235-contactos-cobranza-categoria-2026.md.

## 6. Verificación en tepic-test

- [x] 6.1 Antes de probar, confirmar con `firebird-clientes` la longitud de `FECHA_EVENTO`/`FECHA_HASTA` del webservice `PROC_GRABAR_MENSAJE_EVENTO` en tepic-test (`PARAMS_METODOS_WEBSERV`) y que el cambio de 3.4 llegó por el circuito habitual. Con el desarrollador, probar en tepic-test con el cliente LOYA GUZMAN FIDEL ALEJANDRO los criterios de 4.1, 4.2 y 4.4 con la categoría GESTION DE COBRANZA (0) y una de sus agendas reales; confirmar con un `SELECT` por `firebird-clientes` que el mensaje nuevo tiene `COD_EVENTO`. Requiere que el formulario y el reporte estén publicados en esa base por el circuito habitual.
  - 2026-11-11, JARDINESTEPICTEST: las 7 agendas de GESTION DE COBRANZA se listan por nombre, la agenda se limpia al cambiar de categoría, el mensaje 7944 se grabó con evento 772 (agenda 92) y FECHA_HASTA/FECHA_HORA_AGENDA 2026-11-11 07:42, y el reporte muestra el cliente y el usuario de cada gestión. Aparece el aviso de PROC_GET_CESIONES_X_CLIENTE: faltan en Tepic los SPs de otro change, sin relación con esta tarea.

## 7. Testing automatizado (Playwright)

- [x] 7.1 `1002011519-consultageneralcliente` ya está en `playwright/formularios.json`: correr el smoke genérico y el spec existente con `npm test -- -g "consultageneralcliente"` (toolchain según `playwright/README.md`, nunca `npm install` en `playwright/`) y verificar que siguen en verde. No se agrega spec nuevo: el flujo depende del fixture de la categoría 0 (que se revierte en 4.5) y de grabar datos reales, y la verificación funcional está en 4.x y 6.1.
  - Resultado 2026-11-04 (`--project=DESARROLLO`): 5 pasan (smoke y Ver Parcela). 4 fallan sin relación con este change: son los tests con datos de PLENITEST (clientes 6627231 y 4792238, que no existen en DESARROLLO) y no abre el buscador.

## 8. Verificación manual

- [x] 8.1 El desarrollador confirma, con captura del reporte impreso (4.4) y del selector de agenda con la categoría 0 (4.1), que se ve como se espera.
  - 2026-11-04: OCAMPOA mandó capturas del selector (categoría SISTEMA, agenda "CENTRAL DE SERVICIOS") y grabó "Prueba OCAMPOA con agenda": `MENSAJES_CLIENTES.COD_EVENTO = 213396`, `EVENTOS` con agenda 1 y cliente 28785. Reporte verificado con la captura de 4.4.
