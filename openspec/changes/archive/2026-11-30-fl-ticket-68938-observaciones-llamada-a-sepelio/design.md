# Design

## Context

Motivación en proposal.md (Why). Hay que tener en cuenta lo siguiente:

- `PROC_LLAMADA_A_SERVICIO_SEP` es compartido: lo invoca el webservice `Insertar_Llamada_a_Ser_Sep`
  desde `abm/llamada_cob_paq`, `abm/consulta_llamadas_cc` y `abm/llamada_art`.
- `CALL_CENTER_LLAMADAS.OBERSVACIONES` (así escrito) y `SERVICIO_SEPELIO.OBSERVACIONES` son los dos
  `BLOB SUB_TYPE 1`, así que la copia no trunca.
- Muchas llamadas guardan la observación como cadena vacía (`''`), no como NULL.
- Hay dos versiones del SP. La de PLENITUD_TEST es la vigente y correcta, según confirmó el
  desarrollador. La del change `dm-ticket-73413` (migración central #9, todavía pendiente en esta base)
  es anterior y le faltan cambios posteriores.

## Goals / Non-Goals

**Goals:**
- Cambio mínimo y localizado sobre la versión vigente del SP, marcado con `-- 68938`.

**Non-Goals:**
- Reconciliar el SP con la lógica de `SOLEDOBAJA` de 73413. Es otro change, de su autor.
- Mostrar las observaciones en algún formulario nuevo: se usan el campo y los mensajes que ya existen
  en el servicio.

## Decisions

1. **Base del `CREATE OR ALTER`: el SP vivo en PLENITUD_TEST.** Se comparó con
   `db-scripts/consulta_llamadas_cc/aplicados/20261112-07-proc-llamada-a-servicio-sep.sql`. Ese script
   perdería la pesificación de artículos, los mensajes `ALTSERVSEP`, `COD_CLIENTE_FALLECIDO`, la baja con
   `MOTISALCA`, el recálculo de cuota, `DESCUENTO` y `COD_CONTRATO` en entidades, y el parámetro 23 de
   `PROC_INGRESO_ARTS_SERVICIO_SEP`. Alternativa descartada: partir de 73413, porque sería un retroceso.
2. **Una bandera `HAY_OBS_LLAMADA` calculada una vez**
   (`CHAR_LENGTH(TRIM(COALESCE(obs, ''))) > 0`), usada en los dos puntos. Así se evita copiar `''` al
   servicio y generar mensajes vacíos. Alternativa descartada: copiar siempre, que pisaría NULL con `''`
   y llenaría de mensajes vacíos.
3. **La copia va en un `UPDATE` propio, inmediatamente después del `UPDATE SERVICIO_SEPELIO` que ya
   existe** después de `PROC_CONFIRM_SERVICIO_SEPELIO`, dentro de `IF (:HAY_OBS_LLAMADA = 1)`. Así no se
   toca la sentencia existente y el cambio queda aislado. `PROC_GRABAR_ORDEN_SERVICIO` y
   `PROC_CONFIRM_SERVICIO_SEPELIO` no escriben `OBSERVACIONES` del servicio (verificado), así que nada
   posterior la pisa dentro de la conversión.
4. **El mensaje se genera con `PROC_AGREGAR_MENSAJE`, inmediatamente después del de
   `ALTA DE LA SOLICITUD WEB`**, con fuente `SERVICIO_SEPELIO`, usuario `COD_USUARIO` de la llamada y
   categoría `COD_CAT_MSG_ALTA_SERV_SEP` (macro `ALTSERVSEP`, "ALTA SERVICIO SEPELIO", que el SP ya lee).
   Corrección tras la prueba con la llamada 1700: con categoría NULL (como el mensaje de alta) el mensaje se
   guardaba pero `PROC_GET_MSJ_SERV_SEP` lo filtra por su `INNER JOIN CAT_MENSAJE`. Se descartó pasar ese SP
   a `LEFT JOIN`, porque haría visibles de golpe ~1.537 mensajes viejos sin categoría. Si la macro no está
   configurada, el mensaje queda sin categoría (no se ve), sin error. El mensaje de alta no se toca y el texto `'OBSERVACIONES DE LA LLAMADA: ' || obs`. El prefijo
   permite distinguirlo en el historial de mensajes del servicio. Alternativa descartada: insertar en
   `MENSAJES_CLIENTES` como los mensajes `ALTSERVSEP`, que dependen de un titular de contrato y de una
   macro: no aplicaría a todas las llamadas.
5. **Sin `WHEN ... DO`** (convenciones Firebird): si `PROC_AGREGAR_MENSAJE` falla, la excepción se
   propaga y Firebird deshace la conversión entera, como pasa hoy con el mensaje de alta.
6. **Encabezado de comentario** `Nombre / Descripción / Última modificación` agregado al cuerpo del SP,
   que no lo tenía.

## Risks / Trade-offs

- [La migración central #9 se aplica después en esta base] -> Pisaría este cambio y lo que ya vive en
  la base. Mitigación: aviso en proposal.md (Impact) y en la tarea #7025; coordinar con el autor de 73413
  antes de aplicarla.
- [El SP vivo cambia entre la propuesta y la aplicación] -> El script se generó a partir del SP del
  2026-11-30. Mitigación: la task de rollback vuelve a extraer el DDL y lo compara contra la base del
  script antes de aplicar.
- [Un formulario del servicio sobreescribe `SERVICIO_SEPELIO.OBSERVACIONES` al guardar] -> Fuera del
  alcance de la conversión; el mensaje del servicio queda como respaldo del texto original.

## Migration Plan

1. Extraer el rollback (DDL vigente) y confirmar que coincide con la base del script.
2. Aplicar `pendientes/proc-llamada-a-servicio-sep-observaciones.sql` en DESARROLLO (PLENITUD_TEST)
   con `jkmate-apply`, con confirmación explícita.
3. Rollback: correr `rollback/proc-llamada-a-servicio-sep-observaciones-rollback.sql`. No hay cambios de
   esquema ni de datos que revertir; los servicios ya convertidos conservan lo copiado.
