# Tasks

## 1. Respaldo y verificación de la base del script

- [x] 1.1 Extraer el DDL vigente de `PROC_LLAMADA_A_SERVICIO_SEP` con `extract_ddl` (`jk3-PLENITEST`) y guardarlo envuelto en `SET TERM` en `db-scripts/llamada_cob_paq/rollback/proc-llamada-a-servicio-sep-observaciones-rollback.sql`. Para verificar: `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` sigue en 31596 y no contiene `SOLEDOBAJA`, así que el SP no cambió desde que se generó el script. Si cambió, parar y regenerar el script sobre la versión nueva.

## 2. Procedure

- [x] 2.1 Aplicar `db-scripts/llamada_cob_paq/pendientes/proc-llamada-a-servicio-sep-observaciones.sql` (`CREATE OR ALTER` de `PROC_LLAMADA_A_SERVICIO_SEP`, misma firma, cambios marcados `-- 68938`) con el flujo de `jkmate-apply`, que pide confirmación explícita. Para verificar: `RDB$PROCEDURE_SOURCE` contiene `HAY_OBS_LLAMADA` y `OBSERVACIONES DE LA LLAMADA`, y `RDB$PROCEDURE_PARAMETERS` sigue con 9 entradas y 5 salidas.
- [x] 2.2 Revisar en frío el script aplicado contra el rollback (diff): las únicas diferencias son el encabezado de comentario y los bloques `-- 68938`, sin código perdido de la versión vigente (pesificación, `ALTSERVSEP`, `COD_CLIENTE_FALLECIDO`, `MOTISALCA`, recálculo de cuota, `COD_CONTRATO` en entidades).

- [x] 2.3 Aplicar `db-scripts/llamada_cob_paq/pendientes/proc-llamada-a-servicio-sep-observaciones-categoria.sql` (respaldo `rollback/proc-llamada-a-servicio-sep-observaciones-categoria-rollback.sql`): el mensaje de observaciones pasa a usar `COD_CAT_MSG_ALTA_SERV_SEP` (macro `ALTSERVSEP`) en lugar de NULL. Para verificar: `RDB$PROCEDURE_SOURCE` contiene `:COD_CAT_MSG_ALTA_SERV_SEP,` dentro del bloque `-- 68938` del mensaje, y la firma sigue en 9/5.

## 3. Verificación funcional

- [x] 3.1 (Ejecutado por el desarrollador: llamada 1700 -> servicio 011022 / COD 60655, OBSERVACIONES copiadas y mensaje 860364 en MENSAJES_SERVICIO_SEPELIO.) Testing con Claude in Chrome sobre telemedicina.jakemate.net:15200 (PLENITEST): registrar una nueva llamada en `abm/llamada_dat_per` con Observaciones "Prueba 68938 obs" y convertirla en servicio desde `abm/llamada_cob_paq`. Para verificar, por `SELECT`: el `SERVICIO_SEPELIO` creado tiene `OBSERVACIONES = 'Prueba 68938 obs'` y el servicio tiene, por `PROC_AGREGAR_MENSAJE`, el mensaje `OBSERVACIONES DE LA LLAMADA: Prueba 68938 obs` después del de `ALTA DE LA SOLICITUD WEB`.
- [ ] 3.2 Repetir 3.1 con una llamada sin observaciones. Para verificar: `SERVICIO_SEPELIO.OBSERVACIONES` queda NULL, solo se registra el mensaje de alta y la conversión devuelve `COD_ERROR` NULL.
- [ ] 3.3 Testing automatizado (Playwright): `npm test -- -g "llamada_cob_paq"` y `npm test -- -g "llamada_dat_per"`. El smoke genérico de `playwright/formularios.json` cubre ambos formularios, que no cambian estructuralmente, y no hace falta un spec nuevo. Para verificar: los dos pasan.
- [x] 3.4 (Confirmado por el desarrollador en pantalla: servicio 011023 / llamada 1701, mensaje 860367 con categoría ALTA SERVICIO SEPELIO.) Verificación manual: en la pantalla de consulta del servicio de sepelio creado en 3.1, el desarrollador confirma que se ven las observaciones y el mensaje (con captura o con la descripción de lo visto).

## Workflow follow-up

- Coordinar con el autor de `dm-ticket-73413-baja-solicitud-sin-integrantes` antes de aplicar la migración central #9 en esta base: redefine `PROC_LLAMADA_A_SERVICIO_SEP` sobre una versión anterior y pisaría este cambio.
- Archivar el change con `jkmate-archive` (sync de specs, migración a ClienteFlutterMigraciones y mensaje de cierre en el ticket #68938).
