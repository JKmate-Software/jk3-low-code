## 1. Respaldo previo (antes de cualquier cambio de BD)

- [ ] 1.1 Extraer con `extract_ddl` (jk3-DESARROLLO) el DDL vigente de `PROC_SET_MENSAJE_RECLAMO_MOVIL`, envolverlo en `SET TERM` y guardarlo en `db-scripts/crm_agenda/rollback/01-proc-set-mensaje-reclamo-movil-sin-observacion-rollback.sql`. Verificar que el archivo contenga la firma completa (18 parámetros de entrada, 5 de salida) y el `INSERT INTO MENSAJES_CLIENTES` con `:IN_MENSAJE`.
- [ ] 1.2 Extraer igual el DDL vigente de `MM_PROC_SET_PROSPECCION_MOVILB2` a `db-scripts/crm_agenda/rollback/02-mm-proc-set-prospeccion-movilb2-defaults-config-rollback.sql`. Verificar que el encabezado diga "Ultima modificacion: 2026-11-25 DMEDINA - change dm-prospecto-alta-unica-movilb2" (si no, la base cambió desde la propuesta: revisar el script 02 antes de aplicar).

## 2. Base de datos (DESARROLLO, con confirmación en jkmate-apply)

- [ ] 2.1 Aplicar `db-scripts/crm_agenda/pendientes/01-proc-set-mensaje-reclamo-movil-sin-observacion.sql`. Verificar con `SELECT * FROM PROC_SET_MENSAJE_RECLAMO_MOVIL(NULL, NULL, ...)` (todos los parámetros NULL: sale antes de escribir) que devuelva `RESULTADO` = -1 y el `MENSAJE_ERROR` del spec, y que `GEN_ID(GEN_MENSAJES_CLIENTES, 0)` no haya avanzado.
- [ ] 2.2 Aplicar `db-scripts/crm_agenda/pendientes/02-mm-proc-set-prospeccion-movilb2-defaults-config.sql`. Verificar que `RDB$PROCEDURE_SOURCE` contenga `CRM_COMERC` e `IS DISTINCT FROM 1`, y que la firma siga con 36 parámetros de entrada.
- [ ] 2.3 Aplicar `db-scripts/crm_agenda/pendientes/03-configuracion-general-crm-comerc.sql`. Verificar con `SELECT * FROM CONFIGURACION_GENERAL WHERE MACRO = 'CRM_COMERC'` que haya exactamente una fila, con `VALOR_ENTERO` NULL.

## 3. Formulario abm/frame_editar_prospecto_crm (111741600)

- [ ] 3.1 Confirmar que el formulario esté tomado en DESARROLLO (carpeta `JK3-ADA/Forms/111741600-frame_editar_prospecto_crm/`); si no, pedirle al desarrollador que lo tome en el IDE (sin formulario tomado la escritura no llega a la BD).
- [ ] 3.2 En `eventos/111741600-FORM_SCRIPTS.js`, `FRAME_PROSPECTO_GuardarCliente`: comentar las tres líneas de `existePrecompilador("PRJ_PY_JDPAZ")` (comercializadora 2001454, categoría 16, resultado 5) con un comentario de fecha y change (`// 2026-11-26 change dm-ticket-75480-crm-sin-observacion-en-mensajes: valores por defecto desde CONFIGURACION_GENERAL`), sin tocar las de `PRJ_ROVIEDO`. Escribir el archivo completo y releerlo en frío contra el original: solo cambian esas líneas y las de 3.3.
- [ ] 3.3 En la misma función, cambiar `moment().format("YYYY-MM-DD hh:mm:ss")` (`fecha_hora`) y `moment(fecha_hora_agenda).format("YYYY-MM-DD hh:mm:ss")` (`fecha_hora_agenda1`) a `HH`. Verificar con grep que no quede `hh:mm:ss` en `FRAME_PROSPECTO_GuardarCliente`.
- [ ] 3.4 `compilar_y_previsualizar` del formulario 111741600, esperar `exitoso: true` y releer en frío `eventos/111741600-FORM_SCRIPTS.js` para confirmar que los cambios quedaron en la BD.

## 4. Verificación funcional (DESARROLLO)

- [ ] 4.1 Desde el frame, guardar una gestión con acción, resultado y observación "Prueba 75480". Verificar con `SELECT` que la fila nueva de `MENSAJES_CLIENTES` tenga `MENSAJE` = "<categoría> - <resultado>", que `PROSPECTACION_MOVIL.MENSAJE` = "Prueba 75480", y que existan su `RECLAMOS` y su `DET_RECLAMOS_CLIENTES`.
- [ ] 4.2 Con el bloque de evento oculto (solo datos del prospecto) y `CRM_CAT`/`CRM_ASIP` de DESARROLLO (1073741872 y 1): verificar que la prospección quede con esos valores y `COD_COMERCIALIZADORA` NULL, y `SALIDA` = 0.
- [ ] 4.3 Validación de categoría o resultado faltantes: DESARROLLO tiene `CRM_CAT` y `CRM_ASIP`, así que no se reproduce sin tocar la configuración (y no se modifica fuera de `db-scripts/`). Verificar releyendo `RDB$PROCEDURE_SOURCE` de `MM_PROC_SET_PROSPECCION_MOVILB2` que los dos `EXIT` de validación estén antes del primer `INSERT`/`UPDATE` y que los mensajes coincidan con el spec. Si el desarrollador quiere probarlo en ejecución, lo hace él en una base sin esas macros.
- [ ] 4.4 Guardar una gestión a la tarde (o con fecha de agenda después de las 13:00) y verificar que `PROSPECTACION_MOVIL.FECHA_HORA` y `FECHA_HORA_AGENDA` tengan la hora de 24 horas.

## 5. Testing automatizado (Playwright)

- [ ] 5.1 `abm/frame_editar_prospecto_crm` ya está en `playwright/formularios.json`: correr el smoke genérico con `npm test -- -g "frame_editar_prospecto_crm"` (toolchain externo, ver `playwright/README.md`) y verificar que pase. No hace falta spec puntual.

## 6. Verificación manual

- [ ] 6.1 En la pantalla de mensajes del cliente usada por Jardín de la Paz, confirmar con el desarrollador (captura o descripción) que una gestión nueva del CRM aparece como "categoría - resultado" y sin la observación.

## 7. Pase a Jardín de la Paz (lo hace el desarrollador, fuera de db-scripts/)

- [ ] 7.1 Antes de actualizar el formulario en la base del cliente, cargar en `CONFIGURACION_GENERAL` las macros `CRM_CAT` = 16, `CRM_ASIP` = 5 y `CRM_COMERC` = 2001454 (en `jardines-paraguay-test` no existe ninguna `CRM_*`). Confirmación del desarrollador de que quedaron cargadas.
