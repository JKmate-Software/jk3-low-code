# Tasks

El script está en `db-scripts/imputyfacturacion/pendientes/` y se aplica en DESARROLLO con confirmación del
programador (`jkmate-apply`). No hay cambios de estructura de formulario: no corresponde `compilar_y_previsualizar`.

## 1. Respaldo

- [ ] 1.1 Extraer el fuente actual de `PRV_INS_DET_NC_DESC_PRORR` en DESARROLLO (`RDB$PROCEDURE_SOURCE` y parámetros por `firebird-desarrollo`, o `extract_ddl` de `jk3-DESARROLLO`) a `db-scripts/imputyfacturacion/rollback/<AAAAMMDD>-PRV_INS_DET_NC_DESC_PRORR-rollback.sql` como `CREATE OR ALTER` con `SET TERM`, y completar esa ruta en el encabezado del script de `pendientes/`. Verificar que el cuerpo coincide con `aplicados/20261112-14-PRV_INS_DET_NC_DESC_PRORR.sql` (sin la excepción).

## 2. Reparto por acumulado

- [ ] 2.1 Aplicar `pendientes/prorrateo-acumulado-PRV_INS_DET_NC_DESC_PRORR.sql` (misma firma, sin `RETURNS`). Verificar que `RDB$PROCEDURES.RDB$VALID_BLR = 1` para `PRV_INS_DET_NC_DESC_PRORR` y `PROC_PROCESAR_PAGOS_YF_GENNC`, y que el fuente contiene `ACUM_IDEAL` y `IMPORTE_LINEA > 0`.
- [ ] 2.2 Probar el escenario "Último concepto chico con redondeos hacia arriba" del spec con una factura de origen de conceptos 33, 33, 33 y 1 (si no hay una en DESARROLLO, armarla con un script de `datos-prueba/`) y descuento 0,17. Verificar en `DET_COMPROBANTES` de la NC: líneas 0,06 / 0,05 / 0,06, sin línea para el concepto de 1, ninguna con `TOTAL < 0` y suma 0,17. Registrar comprobantes usados en este archivo.
- [ ] 2.3 Probar el escenario "Reparto sin cambios cuando no hay redondeos acumulados" con una factura de dos conceptos (como F-0001-90001577 en tepic-test o la equivalente en DESARROLLO) y verificar que el reparto y el IVA por línea son iguales a los de la versión anterior (p. ej. 10,00 + 23,33 para descuento 33,33).
- [ ] 2.4 Verificar que un error dentro del SP se propaga al llamador: con una factura sin conceptos `TOTAL > 0` y perfil sin `COD_ARTICULO_NOTA_CREDITO`, la imputación falla con `EX_NC_DESC_SIN_CONCEPTOS` y no queda NC a medio grabar (o, si no hay datos para reproducirlo, dejar constancia de que la rama no cambió respecto de la versión anterior).

## 3. Testing automatizado (Playwright)

- [ ] 3.1 `imputyfacturacion` ya está en `playwright/formularios.json`: el smoke genérico lo cubre y no hay spec nuevo. Correr `npm test -- -g "imputyfacturacion"` y verificar que pasa (es solo smoke: no valida el reparto, que cubren 2.2-2.3).

## Workflow follow-up

- Archivar con `jkmate-archive` y subir el script aplicado al repositorio central de migraciones, con prioridad: tepic-prod ya tiene la versión con el error (Plenitud también, si se le aplicó el change 6768).
- Fuera de este change: el contrato de `PROC_INSERT_DETALLE_COMPROBANTE` y la revisión de NC ya emitidas.
