## 1. Base de datos (DESARROLLO)

- [x] 1.1 Antes de aplicar, confirmar con `SELECT COUNT(*) FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'PROC_LIST_COMPROBANTES_ASIG_JK3'` (por `firebird-desarrollo`) que el SP sigue sin existir en DESARROLLO. Si ya existe, frenar y sumar una task de rollback con su DDL actual en `db-scripts/listado_comprobantes_asignados/rollback/proc_list_comprobantes_asig_jk3-rollback.sql`.
- [x] 1.2 Crear el SP con `db-scripts/listado_comprobantes_asignados/pendientes/proc_list_comprobantes_asig_jk3.sql`, con la confirmación de `jkmate-apply`. Verificar que `RDB$PROCEDURES` lo lista con `RDB$VALID_BLR = 1`, que tiene 13 parámetros de entrada y 21 de salida, y que `RDB$PROCEDURE_SOURCE` contiene 5 veces `(:P_NRO_COMPROBANTE IS NULL OR` y ninguna `AND :P_NRO_COMPROBANTE IS NULL OR`.
- [x] 1.3 Probar el SP con un `SELECT` de solo lectura en DESARROLLO: `SELECT ESTADO, COUNT(*), MIN(FECHA), MAX(FECHA) FROM PROC_LIST_COMPROBANTES_ASIG_JK3(NULL,NULL,NULL,NULL,NULL,NULL,'2026-10-01','2026-10-31',NULL,1,NULL,NULL,NULL) GROUP BY ESTADO`. Verificar que corre sin error. Si hay datos en `HIST_ASIG_COMP_NO_EMITIDOS`, verificar además, con un `SELECT` directo sobre la tabla, que el conteo coincide con las asignaciones de octubre.

## 2. Formulario

- [x] 2.1 Linkear el webservice `PROC_LIST_COMPROBANTES_ASIG_JK3` al formulario `100841184` con `linkear_webservice_formulario`, mostrando antes la tabla y pidiendo ok. Verificar con `listar_webservices_del_formulario` que aparece.
- [x] 2.2 Llamar a `compilar_y_previsualizar(100841184)`, esperar `exitoso: true` y releer en frío `dependencias/dependencias.json` (que liste `PROC_LIST_COMPROBANTES_ASIG_JK3`) y `form.json`/`form.html` (`btnExportar`, `fecha_desde` y `fecha_hasta` presentes, sin cambios de controles).

## 3. Verificación de comportamiento

- [x] 3.1 Revalidar la corrección con datos reales sin aplicar DDL en Tepic: en tepic-local o tepic-test, por `firebird-clientes`, ejecutar como bloque `EXECUTE BLOCK` de solo lectura (o comparar contra un `SELECT` directo equivalente) el `WHERE` corregido del bloque Asignados para octubre 2026. Verificar que todas las filas tienen `FECHA_ASIGNACION` en octubre y que el total coincide con las 136 asignaciones de octubre vistas en tepic-prod (o con el conteo directo de esa base). Si el filtro de la herramienta rechaza el bloque, dejarlo como verificación manual del desarrollador.
- [x] 3.2 Comparar la firma del SP en DESARROLLO contra tepic-prod (nombres, orden y tipos de `RDB$PROCEDURE_PARAMETERS`) y verificar que es idéntica (requirement "La firma del listado no cambia").

## 4. Testing automatizado (Playwright)

- [x] 4.1 El formulario `listado_comprobantes_asignados` (100841184) ya está en `playwright/formularios.json` sin exclusión: lo cubre el smoke genérico, no hay spec que escribir. Correr `npm test -- -g "listado_comprobantes_asignados"` y verificar que pasa. Es solo smoke: confirma que el formulario abre y que los controles responden, no el filtro.

## 5. Verificación manual

- [x] 5.1 En DESARROLLO (si hay datos de asignaciones) o, tras la migración, en tepic-test: elegir `RADIO_ASIGNADOS`, período 01/10/2026 a 31/10/2026 y un talonario, y presionar `btnExportar`. Verificar que el Excel `Asignacion de comprobantes.xlsx` trae solo asignaciones de octubre de ese talonario. El desarrollador lo confirma con una captura o describiendo lo que vio. Confirmado por el desarrollador el 2026-12-03 en tepic-test: talonario "Recibo MT CAJA AP" (10631), Asignados, 01/10/2026 a 31/10/2026 -> una sola fila (constancia A-0000-00004962 del 19/10/2026, 50 folios).
- [x] 5.2 Antes de subir la migración (`jkmate-archive`), verificar que en tepic-prod `PROC_LIST_COMPROBANTES_ASIG_JK3` sigue teniendo 10431 caracteres y HASH `160621872482879520`. Si cambió, revisar la diferencia antes de pisarla. Verificado el 2026-12-03: tepic-prod sigue con 10431 caracteres y HASH 160621872482879520.

## 6. Robustez de btnExportar

- [x] 6.1 Retomar el formulario 100841184 con `jkmate-form-checkout`: `buscar_formulario_vcs` y, según el `ESTADO`, `solicitar_formulario_vcs` o `tomar_formulario_vcs`, cada uno con su ok. Verificar que `JK3-ADA/Forms/100841184-listado_comprobantes_asignados/` vuelve a estar montado y releer su `AGENTS.md`.
- [x] 6.2 Crear con `crear_control` el control "Pantalla de cargando" (`COD_TIPO_CONTROL` 38) con `ID` `spinner`, en la raíz del formulario. Antes, confirmar en `form.json` que no existe otro control con ID `spinner`.
- [x] 6.3 Reescribir completo `eventos/100841184-1701813-BTNEXPORTAR_CLICK.js`: validaciones (`Seleccione el tipo de listado`, `La fecha Desde/Hasta no es válida` con `moment(..., "DD/MM/YYYY", true)`, `La fecha Desde no puede ser posterior a la fecha Hasta`); `btnExportar` deshabilitado y `$("#spinner").show()` antes de llamar; `WebserviceJKMT.Ejecutar` sin el quinto parámetro; en los dos callbacks, `$("#spinner").hide()` y `btnExportar` habilitado; resultado vacío → `BSAlert("No hay datos para los filtros seleccionados")`; `RESULTADO == 1` → `generateAsExcel` con las filas sin `RESULTADO` ni `MENSAJE_ERROR`; error → `BSAlert(error)`. La construcción de `parametros` queda igual. Releer el archivo en frío y compararlo contra el original: los mismos parámetros y ninguna línea perdida.
- [x] 6.4 Llamar a `compilar_y_previsualizar(100841184)`, esperar `exitoso: true` y releer en frío `form.json` (control `spinner` tipo 38) y `form.html` (`id="spinner"` y `btnExportar` presentes).
- [x] 6.5 Correr `npm test -- -g "listado_comprobantes_asignados" --project=DESARROLLO` y verificar que pasa. Es solo smoke: confirma que el formulario abre, no el comportamiento del botón.
- [x] 6.6 Verificación manual en DESARROLLO, con confirmación del desarrollador (captura o descripción explícita): sin opción elegida → "Seleccione el tipo de listado"; fechas 31/10/2026 a 01/10/2026 → mensaje de fechas invertidas; 32/10/2026 escrito a mano → "La fecha Desde no es válida"; "Asignados" con un período sin datos → "No hay datos para los filtros seleccionados"; el spinner se ve durante la exportación y el botón vuelve a habilitarse. Después del pase, en tepic-test: "Utilizados en cobros" sin filtros muestra el spinner sin congelar la pantalla, y el Excel no trae `RESULTADO` ni `MENSAJE_ERROR`. Confirmado por el desarrollador el 2026-12-03 en tepic-test: casos 1 a 7 OK (validaciones, sin datos, spinner, Excel sin RESULTADO/MENSAJE_ERROR); "Utilizados en cobros" sin filtros trajo 43707 filas con el spinner visible.
- [x] 6.7 Volver a enviar el formulario 100841184 con `jkmate-form-checkout` (`enviar_formulario_vcs`, con ok) y verificar que la carpeta deja de estar en `JK3-ADA/Forms/`.
