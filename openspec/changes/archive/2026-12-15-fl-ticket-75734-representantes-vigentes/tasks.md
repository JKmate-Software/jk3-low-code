# Tasks

## 1. Base de datos: PROC_GET_VENDEDORES_FUN

- [x] 1.1 Extraer el DDL actual de `PROC_GET_VENDEDORES_FUN` (`extract_ddl` de `jk3-PLENITEST`, envuelto en `SET TERM`, con `OBSERVACIONES BLOB SUB_TYPE 0 SEGMENT SIZE 80` según `RDB$PROCEDURE_PARAMETERS`) a `db-scripts/llamada_dat_per/rollback/proc-get-vendedores-fun-vigentes-rollback.sql`. Verificar: el archivo existe y su `WHERE` es solo `V.ES_VENDEDOR_FUNERARIA = 1`.
- [x] 1.2 Modificar `PROC_GET_VENDEDORES_FUN` con `db-scripts/llamada_dat_per/pendientes/proc-get-vendedores-fun-vigentes.sql` (se aplica en DESARROLLO desde `jkmate-apply`, con la confirmación del programador). Verificar con `describe-procedure`: el cuerpo tiene `AND (V.FECHA_BAJA_ACTIVIDAD IS NULL OR V.FECHA_BAJA_ACTIVIDAD >= CURRENT_DATE)` y siguen las mismas 24 columnas de salida, con los mismos tipos.
- [x] 1.3 Verificar el filtro con datos: aplicar el caso A de `db-scripts/llamada_dat_per/datos-prueba/vendedor-fun-baja.sql` (10945 con baja ayer) y comprobar que `SELECT COD_VENDEDOR FROM PROC_GET_VENDEDORES_FUN` devuelve solo 6574. Aplicar el caso B (baja en 30 días) y comprobar que devuelve 6574 y 10945. Dejar 10945 en el caso A para el grupo 2.

## 2. Verificación en pantalla (Nuevo PreServicio, `abm/llamada_dat_per`)

- [x] 2.1 Verificación manual (la corre el desarrollador en el entorno web de PLENITEST, con 10945 dado de baja ayer): en Nuevo PreServicio > Datos Iniciales, al desplegar o buscar en Representante (`ddlVendedor`) no aparece FRANCO LEHMANN (10945) y sí aparece VENDEDOR (6574). Confirmar con captura o con una descripción de lo que se vio. Hecho 2026-12-14, a pedido del desarrollador, con un spec temporal de Playwright en PLENITEST: el combo lista solo `ddlVendedor_ITEMID_6574` (VENDEDOR) y la preselección del alta queda en 6574 (captura `test-results/_tmp_7241/alta-combo.png`).
- [x] 2.2 Verificación manual: abrir en edición un PreServicio grabado con `COD_VENDEDOR` 10945 (tiene 13 llamadas en `CALL_CENTER_LLAMADAS`). `ddlVendedor` muestra FRANCO LEHMANN, que se carga con `selectItem` desde `Get_Call_Llamadas`. Anotar si la preselección de `FORM_ONLOAD` lo pisa con 6574, que con el caso A es el único vigente (riesgo 2 de design.md). Confirmar con captura o con una descripción. Hecho 2026-12-14 con Playwright: el PreServicio 1701 muestra `ddlVendedor` = 10945 FRANCO LEHMANN; la preselección de `FORM_ONLOAD` no lo pisó (captura `test-results/_tmp_7241/edicion-1701.png`).
- [x] 2.3 Verificación manual, de un solo paso por la falta de evidencia en el código: abrir un prospecto con vendedor 10945 en `abm/prospectos` y anotar si el combo VENDEDOR (`CONTROL_FORM_100382884`) muestra el valor grabado. Si queda vacío, avisar al desarrollador antes de seguir: no se corrige en este change. **No verificable** (decisión del desarrollador, 2026-12-14): en DESARROLLO no hay ningún registro de `PROSPECTOS` con `COD_VENDEDOR` 10945 y no se crean datos de negocio para probarlo. Sigue abierto el riesgo de `abm/prospectos` de design.md: un prospecto con un vendedor dado de baja podría mostrar el combo vacío si el formulario carga el valor desde el dataset.
- [x] 2.4 Correr la limpieza de `datos-prueba/vendedor-fun-baja.sql` (10945 vuelve a `FECHA_BAJA_ACTIVIDAD` NULL) y verificarla con un `SELECT` sobre `VENDEDOR`. Hecho 2026-12-14: 10945 quedó con `FECHA_BAJA_ACTIVIDAD` NULL.

## 3. Testing automatizado (Playwright)

- [x] 3.1 `llamada_dat_per` ya está en `playwright/formularios.json`: el smoke genérico lo cubre, no hay spec nuevo que escribir. Correr `npm test -- -g "llamada_dat_per"` desde la carpeta real del repo y verificar que pasa. Hecho 2026-12-14: el smoke genérico pasa. Los 6 tests de `playwright/specs/llamada_dat_per.spec.js` (labels RTN y Domicilio Retiro) fallan antes de abrir el formulario con `TypeError: loadConfig is not a function`, porque el spec importa un helper que ya no existe en `helpers/login.js`. La falla es previa y ajena a este change.

## Workflow follow-up

- Antes de cerrar con el cliente, confirmar con un representante dado de baja en la base de Tepic que se lo dio de baja con `FECHA_BAJA_ACTIVIDAD`. Si la baja se marcó solo con el estado (`COD_ESTADO = 2`), el criterio de este change no lo oculta: se resuelve en un change aparte (riesgo 1 de design.md).
- El aviso al cliente va en el mensaje de cierre del ticket 75734 (`jkmate-archive`), no en mensajes intermedios.
- Archivar con `jkmate-archive`: aplica el script en `aplicados/` y sube la migración del SP a ClienteFlutterMigraciones.
