## 1. Base de datos (DESARROLLO)

- [ ] 1.1 Antes de aplicar, confirmar con `SELECT COUNT(*) FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'PROC_LIST_COMPROBANTES_ASIG_JK3'` (por `firebird-desarrollo`) que el SP sigue sin existir en DESARROLLO. Si ya existe, frenar y sumar una task de rollback con su DDL actual en `db-scripts/listado_comprobantes_asignados/rollback/proc_list_comprobantes_asig_jk3-rollback.sql`.
- [ ] 1.2 Crear el SP con `db-scripts/listado_comprobantes_asignados/pendientes/proc_list_comprobantes_asig_jk3.sql`, con la confirmación de `jkmate-apply`. Verificar que `RDB$PROCEDURES` lo lista con `RDB$VALID_BLR = 1`, que tiene 13 parámetros de entrada y 21 de salida, y que `RDB$PROCEDURE_SOURCE` contiene 5 veces `(:P_NRO_COMPROBANTE IS NULL OR` y ninguna `AND :P_NRO_COMPROBANTE IS NULL OR`.
- [ ] 1.3 Probar el SP con un `SELECT` de solo lectura en DESARROLLO: `SELECT ESTADO, COUNT(*), MIN(FECHA), MAX(FECHA) FROM PROC_LIST_COMPROBANTES_ASIG_JK3(NULL,NULL,NULL,NULL,NULL,NULL,'2026-10-01','2026-10-31',NULL,1,NULL,NULL,NULL) GROUP BY ESTADO`. Verificar que corre sin error. Si hay datos en `HIST_ASIG_COMP_NO_EMITIDOS`, verificar además, con un `SELECT` directo sobre la tabla, que el conteo coincide con las asignaciones de octubre.

## 2. Formulario

- [ ] 2.1 Linkear el webservice `PROC_LIST_COMPROBANTES_ASIG_JK3` al formulario `100841184` con `linkear_webservice_formulario`, mostrando antes la tabla y pidiendo ok. Verificar con `listar_webservices_del_formulario` que aparece.
- [ ] 2.2 Llamar a `compilar_y_previsualizar(100841184)`, esperar `exitoso: true` y releer en frío `dependencias/dependencias.json` (que liste `PROC_LIST_COMPROBANTES_ASIG_JK3`) y `form.json`/`form.html` (`btnExportar`, `fecha_desde` y `fecha_hasta` presentes, sin cambios de controles).

## 3. Verificación de comportamiento

- [ ] 3.1 Revalidar la corrección con datos reales sin aplicar DDL en Tepic: en tepic-local o tepic-test, por `firebird-clientes`, ejecutar como bloque `EXECUTE BLOCK` de solo lectura (o comparar contra un `SELECT` directo equivalente) el `WHERE` corregido del bloque Asignados para octubre 2026. Verificar que todas las filas tienen `FECHA_ASIGNACION` en octubre y que el total coincide con las 136 asignaciones de octubre vistas en tepic-prod (o con el conteo directo de esa base). Si el filtro de la herramienta rechaza el bloque, dejarlo como verificación manual del desarrollador.
- [ ] 3.2 Comparar la firma del SP en DESARROLLO contra tepic-prod (nombres, orden y tipos de `RDB$PROCEDURE_PARAMETERS`) y verificar que es idéntica (requirement "La firma del listado no cambia").

## 4. Testing automatizado (Playwright)

- [ ] 4.1 El formulario `listado_comprobantes_asignados` (100841184) ya está en `playwright/formularios.json` sin exclusión: lo cubre el smoke genérico, no hay spec que escribir. Correr `npm test -- -g "listado_comprobantes_asignados"` y verificar que pasa. Es solo smoke: confirma que el formulario abre y que los controles responden, no el filtro.

## 5. Verificación manual

- [ ] 5.1 En DESARROLLO (si hay datos de asignaciones) o, tras la migración, en tepic-test: elegir `RADIO_ASIGNADOS`, período 01/10/2026 a 31/10/2026 y un talonario, y presionar `btnExportar`. Verificar que el Excel `Asignacion de comprobantes.xlsx` trae solo asignaciones de octubre de ese talonario. El desarrollador lo confirma con una captura o describiendo lo que vio.
- [ ] 5.2 Antes de subir la migración (`jkmate-archive`), verificar que en tepic-prod `PROC_LIST_COMPROBANTES_ASIG_JK3` sigue teniendo 10431 caracteres y HASH `160621872482879520`. Si cambió, revisar la diferencia antes de pisarla.
