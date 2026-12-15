## 1. Mensaje de validación del frame (ya hecho)

- [x] 1.1 En `JK3-ADA/Forms/111741600-frame_editar_prospecto_crm/eventos/111741600-FORM_SCRIPTS.js` (evento existente, edición directa del `.js`), dentro de `FRAME_PROSPECTO_ValidarCliente`, cambiar el `BSAlert` de la validación de `FRAME_PROSPECTO_dFechaAgenda` a "Debe indicar la fecha de agenda del evento"; `compilar_y_previsualizar("111741600")` con `exitoso: true`. Verificado el 2026-11-20: nueva versión `COD_PROCESO_SISTEMA_EVENTO` 172984 en `PROCESOS_SISTEMAS_EVENTOS` con el texto nuevo, y el mensaje del canal sin cambios.

## 2. SP `MM_PROC_SET_PROSPECCION_MOVILB2` en DESARROLLO

- [x] 2.1 Respaldo previo (objeto existente): confirmar que `db-scripts/crm_agenda/rollback/mm-proc-set-prospeccion-movilb2-update-coalesce-rollback.sql` sigue igual al SP vigente (re-extraer con `extract_ddl` de `jk3-DESARROLLO` y comparar; si difiere, regenerar el respaldo y rehacer el script de 2.2 sobre la versión nueva). Verificación: diff vacío salvo encabezado.
- [x] 2.2 Aplicar `db-scripts/crm_agenda/pendientes/mm-proc-set-prospeccion-movilb2-update-coalesce.sql` (CREATE OR ALTER, misma firma: rama "prospecto existente" con `UPDATE PROSPECTOS` parcial por `COALESCE`, sin `COD_VENDEDOR`, y `UPDATE DOMICILIOS` con `COALESCE`). `NOMBRE` compuesto con apellido materno. Verificación: `RDB$PROCEDURE_SOURCE` contiene `COALESCE(:NOMBRE_SOLO, P.NOMBRE_SOLO)` y `NULLIF(TRIM(COALESCE(:APELLIDO_MATERNO, P.APELLIDO_MATERNO))` y no contiene `COD_VENDEDOR = :COD_VENDEDOR`; `RDB$PROCEDURE_PARAMETERS` sigue con 36 de entrada y 3 de salida.

## 3. Prueba en DESARROLLO

- [x] 3.1 `abm/crm_agenda`: abrir un evento de un prospecto existente con dirección, teléfono y email cargados, y pulsar "GUARDAR CAMBIOS" (`CONTROL_FORM_112332205`). Verificación: guarda sin error y `SELECT NOMBRE, NOMBRE_SOLO, APELLIDO_SOLO, TELEFONO_MOVIL, EMAIL, COD_VENDEDOR FROM PROSPECTOS WHERE COD_PROSPECTO = <cod>` y `DOMICILIOS.DIRECCION` quedan iguales que antes (spec `crm_agenda/actualizacion-prospecto-al-guardar-evento`).
- [x] 3.2 `abm/frame_editar_prospecto_crm` (desde `crm_agenda`, `frameNuevo`): modificar nombre, teléfono celular, email y dirección de un prospecto existente y guardar con otro usuario/vendedor. Verificación: `PROSPECTOS` y `DOMICILIOS.DIRECCION` quedan con los valores nuevos y `COD_VENDEDOR` sin cambios.
- [x] 3.3 Frame: vaciar el apellido materno de un prospecto existente y guardar. Verificación: `PROSPECTOS.APELLIDO_MATERNO` = `''` y `PROSPECTOS.NOMBRE` = `<APELLIDO_SOLO>, <NOMBRE_SOLO>` (sin espacio sobrante). Luego cargarle un apellido materno y guardar: `NOMBRE` = `<APELLIDO_SOLO> <APELLIDO_MATERNO>, <NOMBRE_SOLO>`.
- [x] 3.4 Frame: alta de prospecto nuevo. Verificación: se crean `DOMICILIOS`, `PROSPECTOS` y `PROSPECTACION_MOVIL` como antes y la respuesta trae `SALIDA` = 0.
- [x] 3.5 Frame: dejar vacía la fecha de agenda (habilitada) con canal, tipo y resultado completos. Verificación: aparece "Debe indicar la fecha de agenda del evento" (spec `frame_editar_prospecto_crm/validacion-fecha-agenda`).

## 4. Pase a Jardines Paraguay (manual, desarrollador)

- [x] 4.1 Comparar `abm/crm_agenda` (112335117) de DESARROLLO contra `jardines-paraguay-test` (controles y eventos vigentes; al menos `CONTROL_FORM_112332205` difiere: DESARROLLO 2026-09-24) y dejar listada la diferencia a pasar. Verificación: lista de controles/eventos distintos anotada en el ticket o en este change.
  - Resultado (2026-11-24): 43 controles, eventos de formulario (1000, 1030) y 7 de 8 eventos de control idénticos. Única diferencia: `CONTROL_FORM_112332205` click (tipo 2), 4 líneas comentadas `//parametros.` → `// parametros.` (+4 caracteres, solo formato). **`crm_agenda` no requiere pase.**
- [x] 4.2 Respaldar el `MM_PROC_SET_PROSPECCION_MOVILB2` vigente en Jardines y aplicar allá el SP nuevo (migración del repositorio central al archivar, o a mano). Verificación: el SP de Jardines contiene `COALESCE(:NOMBRE_SOLO, P.NOMBRE_SOLO)`.
- [x] 4.3 Pasar a Jardines el frame `111741600` (títulos de `FRAME_PROSPECTO_txtApellidoMaterno`/`FRAME_PROSPECTO_txtDireccion` y `FORM_SCRIPTS` versión 172984) y `abm/crm_agenda` con el mecanismo habitual. Verificación: hash de `FORM_SCRIPTS` (sin CR) igual en ambas bases; en Jardines, el texto del script se ve con acentos correctos (hoy tiene `electrÃ³nico`).
- [x] 4.4 En Jardines, reproducir el caso del ticket (guardar cambios de un evento desde `crm_agenda`). Verificación: sin `validation error ... PROSPECTOS.NOMBRE`, datos del prospecto intactos.
  - 4.2, 4.3 y 4.4 hechas y confirmadas por el desarrollador el 2026-11-24 (pase manual). La copia local `jardines-paraguay-test` no refleja el pase (SP, `FORM_SCRIPTS` 3846 y títulos siguen con la versión anterior): el pase se hizo en otra base de Jardines.

## Testing automatizado (Playwright)

- `crm_agenda` y `frame_editar_prospecto_crm` ya están en `playwright/formularios.json`: los cubre el smoke genérico (abre y responde), no el circuito de guardado. Comandos: `npm test -- -g "crm_agenda"` y `npm test -- -g "frame_editar_prospecto_crm"`.

## Verificación manual

- Las pruebas 3.1 a 3.5 y 4.4 requieren datos reales y consultas a la BD (el smoke no guarda eventos); cada una se confirma con la consulta indicada o con captura del desarrollador.
