# Tasks

Script único: `db-scripts/exportar_diot/otras-bases/tepic-prod-tmp-corregir-tasa0-proveedor.sql`.
Base destino: **tepic-prod, a mano por el desarrollador** (design.md D7). Nada de este change se aplica
en DESARROLLO ni pasa por `pendientes/` → `aplicados/`. Los pasos que contienen `UPDATE`/`DELETE`
como texto (paso 2) no pasan el filtro de `firebird-clientes`: se corren en IBExpert/isql.

## 1. Validación previa (proveedor 10258)

- [x] 1.1 Correr el paso 1a del script en tepic-prod para el 10258 desde el 2026-10-01 y verificar que
      coincide con el conteo del 2026-11-16 (185 renglones en 92 comprobantes; 10 artículos 'Exento' +
      CAFE-1030 'No gravado'; importe 38185; ningún renglón `EXCLUIDO`). Si difiere, revisarlo antes de
      seguir.
- [x] 1.2 Correr el paso 1b y confirmar con el desarrollador/contadora que los 11 artículos son tasa 0%
      (no exentos reales). Hoy solo afecta a CAFE-0898 del proveedor 10642 (3 renglones del 2026-09-26,
      fuera del rango).

## 2. Respaldo (rollback) del proveedor 10258

- [x] 2.1 Inmediatamente antes de la corrección, correr el paso 2 en tepic-prod y guardar la columna
      `SQL_TXT`, en orden, en `db-scripts/exportar_diot/rollback/tepic-prod-tmp-tasa0-prov-10258-rollback.sql`,
      con encabezado (change, proveedor, fecha, base) y `COMMIT;` al final. Verificar que trae 1
      `DELETE` de alícuotas, 185 `UPDATE` de renglones, 92 de cabeceras y 11 de artículos, y ningún
      `DELETE` de `PROVEEDORES_TIPOS_ALICUOTAS` (el 10258 ya tiene el tipo 55).

## 3. Corrección del proveedor 10258

- [x] 3.1 Crear el SP en tepic-prod (paso 3 del script) y verificar que existe con
      `SELECT 1 FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'TMP_CORREGIR_TASA0_PROVEEDOR'`.
- [x] 3.2 Ejecutar el paso 4 para el 10258 desde el 2026-10-01 y verificar la salida: `RESULTADO` 1,
      `ARTICULOS` 11, `RENGLONES` 185, `COMPROBANTES` 92, `IMPORTE` 38185, `RENGLONES_EXCLUIDOS` 0 y
      `PROVEEDOR_ASOCIADO` 0.
- [x] 3.3 Correr el paso 5 antes del `COMMIT` y verificar: 5a = 185 filas; 5b sin filas; 5c, los 11
      artículos en 'Gravado' con una sola fila (55/102/102/1); 5d, el 10258 sin cambios (tipo 1
      `LIQUIDA` 1, tipo 55 `LIQUIDA` 0). Si todo cierra, `COMMIT`; si no, `ROLLBACK` y revisar.
- [x] 3.4 Reejecutar el paso 4 (después del `COMMIT`) y verificar que devuelve `RENGLONES` 0 y
      `ARTICULOS` 0 (idempotencia).
- [x] 3.5 Generar el borrador DIOT de octubre de 2026 en tepic-prod (`PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)`)
      y verificar que los renglones del 10258 de esos artículos traen `IMPORTE_TASA_0` > 0. En
      `PROC_EXPORTAR_DIOT(10, 2026, <factor>)`, el 10258 debe tener esos importes en la columna 51 y
      no en la 50.
- [x] 3.6 Corrida complementaria del 10258 desde el 2026-09-30 (design.md D9): las 11 facturas del
      2026-09-30 (17 renglones, 3838.50) se pagaron el 2026-10-05 y caen en la DIOT de octubre. Repetir
      2.1 con fecha `2026-09-30` y guardar el rollback en
      `db-scripts/exportar_diot/rollback/tepic-prod-tmp-tasa0-prov-10258-20260930-rollback.sql`.
      Después correr `TMP_CORREGIR_TASA0_PROVEEDOR(10258, '2026-09-30')` y verificar: `RENGLONES` 17,
      `COMPROBANTES` 11, `IMPORTE` 3838.5, `ARTICULOS` 0, `RENGLONES_EXCLUIDOS` 0. Antes del `COMMIT`,
      5a = 202 y 5b sin filas. Con esto 3.4 queda cubierta. En `PROC_EXPORTAR_DIOT(10, 2026, <factor>)`,
      el 10258 debe tener la columna 50 en 0 y la 51 en 12810.

## 4. Otros proveedores y cierre

- [x] 4.1 Por cada proveedor adicional que indique el desarrollador, repetir 1.1, 1.2, 2.1 (rollback
      `tepic-prod-tmp-tasa0-prov-<cod>-rollback.sql`), 3.2 y 3.3 con su código y fecha desde. Verificar
      con la salida del SP y el paso 5 de cada uno.
- [x] 4.2 Decisión del desarrollador (2026-11-16): `TMP_CORREGIR_TASA0_PROVEEDOR` y `TMP_CORREGIR_IVA_LOTE_ART`
      quedan en tepic-prod mientras se corrigen los datos que se vayan encontrando, posiblemente hasta fin de
      2026 (design.md D11). Su borrado (paso 6 de cada script) queda fuera de este change.

## 5. `TIPO_IVA` de control en el borrador DIOT (design.md D8)

- [x] 5.1 Aplicar en DESARROLLO `db-scripts/exportar_diot/aplicados/20261116-proc_exportar_diot_borrador_tipo_iva.sql`
      (`CREATE OR ALTER PROCEDURE PROC_EXPORTAR_DIOT_BORRADOR`, misma firma). Respaldo:
      `rollback/20261116-proc_exportar_diot_borrador_tipo_iva-rollback.sql`.
- [x] 5.2 (2026-11-16: en octubre de 2026 de DESARROLLO hay 107 renglones 'EXENTO' y los que tienen IVA
      no cambian. DESARROLLO no tiene renglones con la alícuota 102, así que la rama 'IVA TASA 0%' se
      verifica en 5.3. `PROC_EXPORTAR_DIOT(10, 2026, 1)` corre sin errores.) Verificar en DESARROLLO que `PROC_EXPORTAR_DIOT_BORRADOR` compila y devuelve filas para un
      período con datos. Los renglones sin IVA con alícuota 102 deben salir con `TIPO_IVA` = 'IVA TASA 0%',
      los que tienen `EXENTO` > 0 con 'EXENTO', y los que tienen IVA, sin cambios. `PROC_EXPORTAR_DIOT`
      debe dar el mismo resultado que antes, porque no lee `TIPO_IVA` en los renglones sin IVA.
- [x] 5.3 Llevar el SP a tepic-prod (migración al archivar o a mano por el desarrollador) y verificar con
      `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)` que los renglones del 10258 sin IVA salen todos con
      'IVA TASA 0%'.

## 6. Variante por lote de artículos (design.md D10)

Script: `db-scripts/exportar_diot/otras-bases/tepic-prod-tmp-corregir-iva-lote-art.sql`, en tepic-prod y a
mano. Por cada lote se edita la CTE `P` de los pasos 1, 2 y 5 (lote, fecha desde, tipo).

- [x] 6.1 Crear `TMP_CORREGIR_IVA_LOTE_ART` en tepic-prod (paso 3) y verificar que existe en `RDB$PROCEDURES`.
- [x] 6.2 Por cada lote que indique el desarrollador: cargarlo en `TABLA_TEMPORAL_FILTRO_ART` y correr el
      paso 1a (sin artículos con `CONDICION_IMPUESTO_VENTA` NULL). Después correr el paso 2 y guardar el
      rollback en `rollback/tepic-prod-tmp-iva-lote-<lote>-rollback.sql`. Ejecutar el paso 4 y verificar
      que `RENGLONES`, `RENGLONES_EXCLUIDOS` y `RENGLONES_CON_IVA` coinciden con el 1a, y que el paso 5 cierra
      (5b y 5d sin filas). Recién ahí hacer `COMMIT`. Reejecutar el paso 4: tiene que dar `RENGLONES` 0.

## Testing automatizado (Playwright)

No aplica: el change no toca ningún formulario. `exportar_diot` sigue cubierto por el smoke genérico
(`npm test -- -g "exportar_diot"`), sin cambios.

## Workflow follow-up

- Archivar con `jkmate-archive` cuando se terminen los proveedores y se borre el SP.
