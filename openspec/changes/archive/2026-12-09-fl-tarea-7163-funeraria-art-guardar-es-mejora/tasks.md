# Tasks

## 1. Base de datos

- [x] 1.1 Extraer con `extract_ddl` (`jk3-PLENITEST`) el DDL vigente de `PROC_SET_ART_SERV_SEP` a `db-scripts/funeraria_art/rollback/proc-set-art-serv-sep-es-mejora-rollback.sql` (con encabezado de rollback) y verificar que coincide con la firma de 9 parámetros sin `ES_MEJORA`.
- [x] 1.2 Aplicar `db-scripts/funeraria_art/pendientes/proc-set-art-serv-sep-es-mejora.sql` en DESARROLLO (flujo de confirmación de `jkmate-apply`) y verificar con `extract_ddl` que el procedure tiene `ES_MEJORA SMALLINT = NULL` y el `COALESCE` en el `UPDATE`.

## 2. Webservice

- [x] 2.1 Con `modificar_webservice` sobre `Actualizar_Art_Ser_Sep` (1003873), agregar `@ES_MEJORA` como último argumento del SSQL; verificar con `consultar_webservice_por_nombre`.
- [x] 2.2 Con `agregar_parametro_webservice`, registrar `ES_MEJORA` (`Smallint`) en `Actualizar_Art_Ser_Sep`; verificar con `consultar_parametros_webservice` que quedan 10 parámetros.

## 3. Formulario `abm/funeraria_art`

- [x] 3.1 Editar el evento existente `JK3-ADA/Forms/100384964-funeraria_art/eventos/100384964-10038712-CONTROL_FORM_10038712_CLICK.js`: agregar `para.ES_MEJORA = $("#chkMej").is(":checked") ? 1 : 0` en la rama que no es `PRJ_ECUADOR` (solo `Actualizar_Art_Ser_Sep` tiene el parámetro) y reemplazar `alert(error)` por `BSAlert` con el detalle del error. Escribir el código completo y releerlo en frío contra el original (no debe faltar nada).
- [x] 3.2 `compilar_y_previsualizar(100384964)` con `exitoso: true`; releer en frío `form.json`/`form.html` y confirmar que `chkMej` (10038662) sigue en `modalDet` y que el evento compilado incluye `ES_MEJORA`.

## 4. Verificación funcional

- [x] 4.1 En DESARROLLO, con un artículo de un servicio de sepelio con `ES_MEJORA` = 0: abrir el detalle, marcar `chkMej`, guardar, reabrir y comprobar que aparece marcado; confirmar con `SELECT ES_MEJORA FROM SERVICIO_SEPELIO_ARTICULOS` (`firebird-desarrollo`) que quedó en 1. Repetir desmarcando y comprobar que queda en 0.
- [x] 4.2 En el mismo guardado, cambiar también cantidad o descuento y comprobar que se graban como antes.
- [x] 4.3 Comprobar la compatibilidad del SP sin escribir datos: con `firebird-desarrollo`, `SELECT` sobre `RDB$PROCEDURE_PARAMETERS` de `PROC_SET_ART_SERV_SEP` y verificar que `ES_MEJORA` es el último parámetro de entrada y tiene `RDB$DEFAULT_SOURCE` (`= NULL`), así que las llamadas con 9 parámetros siguen siendo válidas.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Correr `npm test -- -g "funeraria_art"` en `playwright/` (ritual genérico + `specs/funeraria_art.spec.js`, ya declarados en `playwright/formularios.json`) y verificar que pasa. No hace falta un spec nuevo: el guardado de `modalDet` muta datos y es un smoke; lo funcional queda en el grupo 4.

## 6. Testing con Claude in Chrome

- [x] 6.1 Ejercitar el flujo 4.1 en el entorno web de PLENITEST (abrir detalle, marcar/desmarcar "Es mejora", guardar, reabrir), revisar que no haya errores de consola y dejar captura del detalle reabierto. Hecho con un script Playwright descartable (no versionado) en lugar de Claude in Chrome: servicio 190696, orden 5822816 (SALA01); el POST lleva `ES_MEJORA=1` y luego `ES_MEJORA=0`, al reabrir `chkMej` refleja cada valor, cantidad 1 -> 2 -> 1 se grabó, sin errores de consola ni 5xx; el artículo quedó con sus valores originales. Nota: con la sesión sembrada por `guardarSesion` el `onLoad` dejó `#lblCodSerSep` vacío y el script lo cargó a mano.

## Workflow follow-up

- Fuera de alcance, para evaluar aparte: la variante `PRJ_ECUADOR` (`Actualizar_Art_Ser_SepW` -> `PROC_SET_ART_SERV_SEP_WEB`) tampoco envía `ES_MEJORA`.
- Al archivar: enviar `100384964 abm/funeraria_art` a la central (`jkmate-form-checkout`) y subir la migración del SP.
