# Design

## Context

El guardado de `modalDet` (`CONTROL_FORM_10038712_CLICK`) arma los parámetros a mano y llama a
`Actualizar_Art_Ser_Sep` (código 1003873), cuyo SSQL es
`select * from PROC_SET_ART_SERV_SEP(@COD_SERVICIO_SEPELIO, ..., @HORA_SOLICITUD_PARQUE)` con 9
parámetros registrados. `PROC_SET_ART_SERV_SEP` es un SP legado: parámetros sin prefijo `P_`, devuelve
solo `RESULTADO = ROW_COUNT` y no tiene encabezado. La columna `SERVICIO_SEPELIO_ARTICULOS.ES_MEJORA`
ya existe y la leen `Get_Articulo_Sepelio_Det` (carga de la modal) e `Insertar_Art_Ind` (alta).

Con `PRJ_ECUADOR` el evento usa `Actualizar_Art_Ser_SepW` -> `PROC_SET_ART_SERV_SEP_WEB`, que no
existe en PLENITEST (ver proposal.md, fuera de alcance).

## Goals / Non-Goals

**Goals:**
- Persistir `ES_MEJORA` desde la modal sin cambiar el comportamiento de ninguna otra llamada al SP.

**Non-Goals:**
- Llevar `PROC_SET_ART_SERV_SEP` al contrato `RESULTADO`/`MENSAJE_ERROR` o renombrar sus parámetros.
- Corregir que el evento envíe `COD_PROVEEDOR` a un webservice que no lo tiene registrado (existente,
  no afecta este cambio).

## Decisions

**D1. Parámetro opcional al final con `= NULL` y `COALESCE` en el `UPDATE`.**
`ES_MEJORA SMALLINT = NULL` va último en la firma y el `UPDATE` hace
`S.ES_MEJORA = COALESCE(:ES_MEJORA, S.ES_MEJORA)`. Firebird 3 permite omitir parámetros finales con
default, así que cualquier llamada con la firma de 9 parámetros sigue compilando y no pisa el valor.
Alternativa descartada: parámetro obligatorio, que rompe llamadas que no conocemos
(`JKMT_DONDE_SE_USA` no detectó ni el uso de este formulario, así que no es confiable para descartar
otros).

**D2. Respetar la firma legada.** Se mantiene `RESULTADO = ROW_COUNT` y los nombres de parámetros sin
`P_` (el webservice los mapea por nombre). Solo se agrega el encabezado de comentario
(Nombre/Descripción/Última modificación). Migrar al contrato cambiaría la salida que lee el JS y está
fuera del objetivo.

**D3. Webservice: `modificar_webservice` + `agregar_parametro_webservice`.** Se agrega `@ES_MEJORA`
al final del SSQL y el parámetro `ES_MEJORA` de tipo `Smallint`. No se regenera con
`crear_webservice_desde_procedure` porque el webservice ya existe y es compartido.

**D4. JS: `ES_MEJORA` siempre explícito (1/0).** `$("#chkMej").is(":checked") ? 1 : 0`. Se manda
siempre, también cuando está desmarcado, para que desmarcar se guarde (con `undefined` el `COALESCE`
conservaría el 1). En el mismo evento, el callback de error pasa de `alert(error)` a `BSAlert`
(convención JK3; la modal sigue abierta porque solo se cierra en el callback de éxito).

## Risks / Trade-offs

- [Otro consumidor de `PROC_SET_ART_SERV_SEP` fuera de JK3 que dependa de la cantidad exacta de
  parámetros] -> el default mantiene la compatibilidad posicional; el rollback restaura la versión
  anterior.
- [Script en un orden que deje el webservice pidiendo `@ES_MEJORA` antes de que el SP lo acepte] ->
  primero se aplica el SP y recién después se modifica el webservice.
- [La variante `PRJ_ECUADOR` sigue sin guardar `ES_MEJORA`] -> queda documentado como fuera de alcance
  en la tarea #7163.

## Migration Plan

1. Respaldo del SP actual en `db-scripts/funeraria_art/rollback/`.
2. Aplicar `pendientes/proc-set-art-serv-sep-es-mejora.sql` en DESARROLLO (flujo de `jkmate-apply`).
3. Webservice y evento JS; compilar.
4. Rollback: aplicar el respaldo del SP y quitar `@ES_MEJORA` del SSQL y su parámetro.
