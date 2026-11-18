# Tasks

Base destino de todo el change: **tepic-prod** (design.md D1). Los scripts de `pendientes/` los aplica el
agente por `firebird-clientes` (base `tepic-prod`), con el ok puntual del desarrollador para cada grupo, y
pasan a `aplicados/` con "Base: tepic-prod | Modo: firebird-clientes". El script de `otras-bases/` lo corre
el desarrollador a mano en IBExpert/isql. Nada se aplica en DESARROLLO.

## 1. Tipo de comprobante y artículos

- [x] 1.1 Confirmar en `RDB$RELATION_FIELDS` que `TIPOS_COMPROBANTES.ES_CONSTRUCCION_DIOT` existe en tepic-prod
      (si no, parar: llega por el change `apt-tipos-comprobantes-es-construccion-diot`, no por este).
      Aplicar `db-scripts/exportar_diot/pendientes/01-tipo_comprobante_construccion.sql` y anotar el
      `COD_TIPO_COMPROBANTE` devuelto (`CREADO` = 1). Verificar con un `SELECT` que el tipo 'FCON' tiene
      `COD_ASIENTO_ASOCIADO` 88, `IVA_NO_COMPUTABLE` 1, `ES_CONSTRUCCION_DIOT` 1, `TIPO_COMPROBANTE` 'Factura'
      y `PASAJE_CONTABLE` 1,
      y que tiene 18 usuarios autorizados, 1 módulo, 1 talonario y 1 tipo asociado (los mismos de 10700).
      Reejecutarlo tiene que devolver el mismo código con `CREADO` = 0.
- [x] 1.2 Relevar de nuevo en tepic-prod `CONDICION_IMPUESTO_VENTA` y `ARTICULOS_TIPOS_ALICUOTAS` de
      CPRO-0001 a CPRO-0012, y confirmar que coinciden con
      `rollback/tepic-prod-02-articulos_cpro_alicuotas-rollback.sql` (si no, actualizar el rollback antes de
      seguir). Aplicar `pendientes/02-articulos_cpro_alicuotas.sql` y verificar: los 12 en 'Gravado', 11 con
      una única fila (1, 77, 77, 1) y CPRO-0003 con (55, 102, 102, 1).
- [x] 1.3 Pedirle al desarrollador que confirme en la carga de facturas de proveedores (Delphi o web) que
      el tipo "Factura Construccion" aparece para un usuario autorizado de "Factura Gastos". Verificación
      manual: confirmación del desarrollador, con captura si es posible.

## 2. Borrador y DIOT

- [x] 2.1 Verificar que `PROC_EXPORTAR_DIOT_BORRADOR` y `PROC_EXPORTAR_DIOT` de tepic-prod siguen con 18713 y
      6270 caracteres (`CHAR_LENGTH(RDB$PROCEDURE_SOURCE)`) y con los encabezados que citan sus rollbacks
      (`rollback/tepic-prod-03-...` y `rollback/tepic-prod-04-...`). Si cambiaron, regenerar los scripts
      03/04 y sus rollbacks desde la versión vigente antes de seguir.
- [x] 2.2 Aplicar `pendientes/03-proc_exportar_diot_borrador_no_computable.sql` y verificar en
      `RDB$PROCEDURE_PARAMETERS` 2 entradas y 39 salidas, con `ES_CONSTRUCCION_DIOT SMALLINT` última.
      `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)` tiene que devolver la misma cantidad de filas que antes, todas
      con `ES_CONSTRUCCION_DIOT` = 0 (todavía no hay comprobantes del tipo nuevo).
- [x] 2.3 Aplicar `pendientes/04-proc_exportar_diot_no_computable.sql` y verificar que `P_COL_38` es
      `NUMERIC(18,2)` y que las otras 53 salidas y las 3 entradas no cambiaron. `PROC_EXPORTAR_DIOT(10, 2026, 1)`
      tiene que dar los mismos renglones e importes que antes de aplicar (comparar total de las columnas 12,
      22, 23, 36, 50, 51 y 52), con `P_COL_16` y `P_COL_38` en 0 (spec: "Proveedor sin comprobantes marcados").

## 3. Traslado de IVA (change aparte)

- [x] 3.1 Confirmar con el desarrollador que el change `apt-tarea-6831-traslado-iva-no-computable` está
      aplicado en tepic-prod (los tres SP de traslado con la exclusión de `IVA_NO_COMPUTABLE`) antes de la
      corrección del grupo 4. Si decide no esperar, dejar registrado acá que nadie genera traslados de
      octubre mientras tanto (design.md, Risks).

## 4. Corrección de datos (a mano, `otras-bases/tepic-prod-tmp-corregir-iva-construccion.sql`)

- [x] 4.1 Crear `TMP_CORREGIR_IVA_CONSTRUCCION` en tepic-prod (paso 3 del script) y verificar que existe en
      `RDB$PROCEDURES`.
- [x] 4.2 Prueba inicial: correr el paso 0a (los 6 comprobantes 20839, 20842, 21005, 21006, 21447 y 21741 en
      tipo 10700, no anulados, del 10352) y el 0b, y verificar que afectó 6 filas antes del `COMMIT`.
- [x] 4.3 Correr el paso 1 con fecha 2026-10-01: tienen que salir 6 renglones de CPRO-0004 con alícuotas
      '1:77' y total 1799314.04. Después correr el paso 2 y guardar la salida en
      `db-scripts/exportar_diot/rollback/tepic-prod-tmp-iva-construccion-<AAAAMMDD>-rollback.sql`
      (6 `DELETE`, 6 `UPDATE` de renglones y 6 de cabeceras, con encabezado y `COMMIT;`).
      **2026-11-18:** el desarrollador corrió los pasos sin guardar la salida del paso 2 (decisión suya, al
      ver que el resultado era correcto). La corrida de los 6 comprobantes no tiene respaldo en `rollback/`.
- [x] 4.4 Ejecutar el paso 4 y verificar `RESULTADO` 1, `RENGLONES` 6, `COMPROBANTES` 6, `IMPORTE_IVA`
      248181.26 y `RENGLONES_EXCLUIDOS` 0. Correr el paso 5: 5a con 6 filas (2488, 2491, 2493 y 2495 con
      NETO 203315.24 / IVA 32530.44; 2489 y 2492 con 368935.91 / 59029.75; cuentas de traslado nulas), 5b sin
      filas y 5c sin renglones a corregir. Recién ahí `COMMIT`.
- [x] 4.5 Reejecutar el paso 4 después del `COMMIT` y verificar `RENGLONES` 0 (idempotencia). Verificar que
      el asiento de los 6 no cambió (`ASIENTOS_MODULOS` / `DET_ASIENTOS_MODULOS` iguales a antes del paso 4).
      **2026-11-18:** el desarrollador confirmó que la corrida salió bien. El agente verificó el estado final
      de los 6 comprobantes (cabecera, detalle y alícuota 77). La idempotencia y el asiento no se compararon
      contra el estado anterior.

## 5. Verificación en la DIOT de octubre de 2026

- [x] 5.1 `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)`: los renglones de los 6 comprobantes tienen
      `ES_CONSTRUCCION_DIOT` = 1 e importes según 4.4, y sus filas de alícuota quedan con
      `COD_CUENTA_TRASLADO_IVA_1` completo (spec: "Cuentas de traslado también en comprobantes no computables").
- [x] 5.2 `PROC_EXPORTAR_DIOT(10, 2026, <factor>)` con dos factores distintos: el 10352 tiene `P_COL_16` =
      1551132 y `P_COL_38` = 248181.26 en ambos. Su `P_COL_50` baja en 1799314 respecto de la corrida de 2.3,
      y 12/22/23/36 no incluyen esos importes. Los demás proveedores dan igual que en 2.3.
- [x] 5.3 Generar la DIOT de octubre desde el exportador genérico `abm/exportador_excel` (webservice
      `PROC_EXPORTAR_DIOT`) en tepic-prod y verificar que el
      archivo sale sin error y que la columna 38 del 10352 trae 248181.26 (riesgo ALTO por el cambio de tipo
      de `P_COL_38`). Verificación manual: confirmación del desarrollador con captura o descripción del
      renglón.

## Testing automatizado (Playwright)

No hay cambios estructurales de formulario ni formulario propio de la DIOT (se exporta con el genérico
`abm/exportador_excel`), así que no hay smoke que correr ni specs nuevos. La verificación funcional es la de
los grupos 2, 4 y 5.

## Workflow follow-up

- Los comprobantes que se identifiquen después: el desarrollador les cambia el tipo y vuelve a correr los
  pasos 2, 4 y 5 del script (cada corrida con su rollback fechado).
- El desarrollador borra `TMP_CORREGIR_IVA_CONSTRUCCION` (paso 6) dentro de dos semanas (~2026-12-01).
- Archivar con `jkmate-archive`. La subida de los SP de DIOT al repositorio de migraciones la hace el
  desarrollador al terminar la excepción DIOT.
