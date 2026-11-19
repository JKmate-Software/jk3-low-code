# Tasks

El script está en `db-scripts/imputyfacturacion/pendientes/` y se aplica en DESARROLLO con confirmación del
programador (`jkmate-apply`). No hay cambios de estructura de formulario: no corresponde `compilar_y_previsualizar`.

## 1. Respaldo

- [x] 1.1 Extraer el fuente actual de `PRV_INS_DET_NC_DESC_PRORR` en DESARROLLO (`RDB$PROCEDURE_SOURCE` y parámetros por `firebird-desarrollo`, o `extract_ddl` de `jk3-DESARROLLO`) a `db-scripts/imputyfacturacion/rollback/<AAAAMMDD>-PRV_INS_DET_NC_DESC_PRORR-rollback.sql` como `CREATE OR ALTER` con `SET TERM`, y completar esa ruta en el encabezado del script de `pendientes/`. Verificar que el cuerpo coincide con `aplicados/20261112-14-PRV_INS_DET_NC_DESC_PRORR.sql` (sin la excepción).

## 2. Reparto por acumulado

- [x] 2.1 Aplicar `pendientes/prorrateo-acumulado-PRV_INS_DET_NC_DESC_PRORR.sql` (misma firma, sin `RETURNS`). Verificar que `RDB$PROCEDURES.RDB$VALID_BLR = 1` para `PRV_INS_DET_NC_DESC_PRORR` y `PROC_PROCESAR_PAGOS_YF_GENNC`, y que el fuente contiene `ACUM_IDEAL` y `IMPORTE_LINEA > 0`.
- [x] 2.2 Probar el escenario "Último concepto chico con redondeos hacia arriba" del spec con una factura de origen de conceptos 33, 33, 33 y 1 (si no hay una en DESARROLLO, armarla con un script de `datos-prueba/`) y descuento 0,17. Verificar en `DET_COMPROBANTES` de la NC: líneas 0,06 / 0,05 / 0,06, sin línea para el concepto de 1, ninguna con `TOTAL < 0` y suma 0,17. Registrar comprobantes usados en este archivo.
  - Verificado en DESARROLLO (2026-11-13) llamando al SP directo dentro de un `EXECUTE BLOCK` que termina con una excepción con el resultado, así todo se deshace (no hace falta script de `datos-prueba/`; se confirmó que no quedó nada en `DET_COMPROBANTES` ni en `DET_COMPROBANTES_ALICUOTAS`). Factura de origen simulada: talonario 1073742649, `R-0039-00000100` (CTA 33, CUCIES 33, MANT 33, MANTPF 1, en ese `ORDEN`). NC simulada: `R-0039-00000200`. `COD_CAT_IVA` 5. Resultado: CTA 0,06 (IVA 0,01) / CUCIES 0,05 (IVA 0,01) / MANT 0,06 (IVA 0,01), sin línea MANTPF, 0 negativas, suma 0,17. La versión anterior daba 0,06 / 0,06 / 0,06 / -0,01.
- [x] 2.3 Probar el escenario "Reparto sin cambios cuando no hay redondeos acumulados" con una factura de dos conceptos (como F-0001-90001577 en tepic-test o la equivalente en DESARROLLO) y verificar que el reparto y el IVA por línea son iguales a los de la versión anterior (p. ej. 10,00 + 23,33 para descuento 33,33).
  - Mismo método (2026-11-13, rollback). Importes de F-0001-90001577 (5.640 + 13.160) con descuento 33,33: 10,00 (IVA 0,91) + 23,33 (IVA 2,12). Importes de F-0001-90003103 (14.725 + 16.340) con descuento 125,27: 59,38 (IVA 5,40) + 65,89 (IVA 5,99). Los importes por línea son los de la versión anterior (tasks del change 6768 y spec). Como el IVA lo sigue calculando `PROC_INSERT_DETALLE_COMPROBANTE`, que no cambió, el IVA por línea también es el mismo. Artículos de DESARROLLO (CTA, MANT): los de tepic no existen en esta base.
- [x] 2.4 Verificar que un error dentro del SP se propaga al llamador: con una factura sin conceptos `TOTAL > 0` y perfil sin `COD_ARTICULO_NOTA_CREDITO`, la imputación falla con `EX_NC_DESC_SIN_CONCEPTOS` y no queda NC a medio grabar (o, si no hay datos para reproducirlo, dejar constancia de que la rama no cambió respecto de la versión anterior).
  - Verificado en DESARROLLO (2026-11-13): llamando al SP con una factura de origen sin líneas `TOTAL > 0` y `P_COD_ARTICULO_DEFECTO` NULL, `EX_NC_DESC_SIN_CONCEPTOS` sube al bloque llamador y no queda nada insertado. Esa rama del SP no cambió respecto de la versión anterior. En `PROC_PROCESAR_PAGOS_YF_GENNC` (sin cambios) la atrapa `WHEN EXCEPTION EX_NC_DESC_SIN_CONCEPTOS`, que devuelve `ERROR` y sale. La imputación completa no se reprodujo: en DESARROLLO no hay datos del circuito.

## 3. Testing automatizado (Playwright)

- [x] 3.1 `imputyfacturacion` ya está en `playwright/formularios.json`: el smoke genérico lo cubre y no hay spec nuevo. Correr `npm test -- -g "imputyfacturacion"` y verificar que pasa (es solo smoke: no valida el reparto, que cubren 2.2-2.3).
  - 2026-11-13, `--project=DESARROLLO`: 1 passed (`1111111704-imputyfacturacion abre y sus controles responden`), 0 fallas.

## Workflow follow-up

- Archivar con `jkmate-archive` y subir el script aplicado al repositorio central de migraciones, con prioridad: tepic-prod ya tiene la versión con el error (Plenitud también, si se le aplicó el change 6768).
- Fuera de este change: el contrato de `PROC_INSERT_DETALLE_COMPROBANTE` y la revisión de NC ya emitidas.
