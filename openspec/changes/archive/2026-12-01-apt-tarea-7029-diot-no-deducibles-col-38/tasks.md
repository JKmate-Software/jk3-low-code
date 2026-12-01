# Tasks

Todo el change se aplica en **tepic-prod** (design.md, Context y D5). Cada script de `pendientes/` lo
aplica el agente por `firebird-clientes` (base `tepic-prod`), con el ok puntual del desarrollador. Después
pasa a `aplicados/` con "Base: tepic-prod | Modo: firebird-clientes". Nada se aplica en DESARROLLO. Orden
fijo: primero el borrador y después `PROC_EXPORTAR_DIOT`, que lee su salida nueva. El script 03 (sección
4) corrige al 02 tras la prueba de la contadora del 2026-12-01: los No Deducibles van a la 37.

## 1. Respaldo y línea de base

- [x] 1.1 Verificar los SPs en tepic-prod con `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` y el encabezado "Ultima
      modificacion":
      - `PROC_EXPORTAR_DIOT_BORRADOR`: 19662 caracteres, "2026-11-18 - apt-diot-borrador-tipo-iva-omitidos".
      - `PROC_EXPORTAR_DIOT`: 7255 caracteres, "2026-11-18 - apt-diot-construccion-neto-columna-12".

      Si alguno cambió, regenerar su script desde la versión vigente antes de seguir. Guardar el DDL vigente
      de cada uno, armado desde `RDB$PROCEDURE_SOURCE` y `RDB$PROCEDURE_PARAMETERS` por `firebird-clientes`,
      en:
      - `db-scripts/exportar_diot/rollback/tepic-prod-01-proc_exportar_diot_borrador_iva_no_computable-rollback.sql`
      - `db-scripts/exportar_diot/rollback/tepic-prod-02-proc_exportar_diot_iva_no_computable_col38-rollback.sql`
- [x] 1.2 Línea de base, antes de aplicar:
      - Guardar en el scratchpad la salida de `PROC_EXPORTAR_DIOT(10, 2026, 1)` y de
        `PROC_EXPORTAR_DIOT(10, 2026, 0.5)`, con todas las columnas numéricas por RFC.
      - Guardar el IVA por proveedor de los renglones del borrador de octubre de tipos 10731/10939/10940,
        separado en identificado y no identificado. Usar `JOIN` a `COMPROBANTES_PROVEEDORES` y
        `TIPOS_COMPROBANTES`, sin `EXISTS` ni `IN (subconsulta)`, porque son lentos en tepic-prod.

## 2. Aplicación

- [x] 2.1 Aplicar `db-scripts/exportar_diot/pendientes/01-proc_exportar_diot_borrador_iva_no_computable.sql`.
      Verificar en `RDB$PROCEDURE_PARAMETERS` 2 entradas y 40 salidas: las 39 anteriores sin cambios, más
      `IVA_NO_COMPUTABLE` `SMALLINT` (spec: "Firma del borrador", en las dos specs).
- [x] 2.2 Aplicar `db-scripts/exportar_diot/pendientes/02-proc_exportar_diot_iva_no_computable_col38.sql`.
      Verificar 3 entradas y 54 salidas con nombres, orden y tipos sin cambios, y `P_COL_38` en
      `NUMERIC(18,2)` (spec: "Firma sin cambios").

## 3. Verificación con octubre de 2026

Nota: la sección 3 verificó la versión intermedia (script 02), que mandaba todo el IVA no computable a la
38. La versión final (script 03) se verifica en la sección 4. Entre la línea de base y la verificación hubo
una edición de datos en tepic-prod ajena al change (alícuota 102 en renglones exentos de Factura Compras y
Comprobación): pasó a la columna 51 lo que estaba en la 50 en BEBR840406AW8, CUGG960901BL7, NWM9709244W4
y TSO991022PB6. Las sumas por columna de los 201 proveedores no afectados no cambiaron.

- [x] 3.1 Borrador `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)`. Specs: "Marca de IVA no computable en el
      borrador" y "Rótulo de IVA no acreditable en el borrador".
      - Renglones de 10731/10940: `IVA_NO_COMPUTABLE` = 1. Los que tienen IVA salen con `TIPO_IVA` =
        'IVA NO ACREDITABLE'. Los de tasa 0% siguen con 'IVA TASA 0%'.
      - Renglones de 10941: `IVA_NO_COMPUTABLE` = 1 y `ES_CONSTRUCCION_DIOT` = 1.
      - Renglones de 10432 y de comisiones: `IVA_NO_COMPUTABLE` = 0, con `TIPO_IVA` sin cambios.
      - `IMPORTE_BASE` e `IMPORTE_IVA` iguales a la línea de base.
- [x] 3.2 `PROC_EXPORTAR_DIOT(10, 2026, 1)` y `(10, 2026, 0.5)` contra la línea de base de 1.2. Specs: "IVA
      no computable en la columna 38", "Total de octubre", "Base en la columna 12" y "Proveedor sin
      comprobantes no computables".
      - En cada proveedor con No Deducibles, `P_COL_38` sube en su IVA de 10731/10940 (identificado + no
        identificado). `IVA_ACREDITABLE_16` baja en el identificado y `P_COL_23` + `P_COL_36` bajan en el
        no identificado. Tolerancia: ±0.01 por redondeo.
      - En total, la 38 sube 576.18.
      - `VALOR_TOTAL_ACTOS_16` y las demás columnas no cambian en ningún proveedor.
- [x] 3.3 Construcción sin cambios: MLC890417H47 (10352) y SIO020814TB0 (10436) dan los mismos 12/16/22/23/36/38
      que en la línea de base, salvo el IVA No Deducible que tuvieran (spec: "Proveedor con facturas de
      construcción en octubre", "Proveedor solo con construcción").

## 4. Columna 37 para los No Deducibles

- [x] 4.1 Verificar que `PROC_EXPORTAR_DIOT` vigente en tepic-prod sea la versión del 02: 7353 caracteres
      y `HASH(RDB$PROCEDURE_SOURCE)` = 299169343859797604. Si cambió, regenerar el script 03 desde la versión
      vigente antes de seguir. Guardar el DDL vigente en
      `db-scripts/exportar_diot/rollback/tepic-prod-03-proc_exportar_diot_no_deducibles_col37-rollback.sql`
      (igual a `aplicados/20261130-02-proc_exportar_diot_iva_no_computable_col38.sql` desde `SET TERM`).
- [x] 4.2 Aplicar `db-scripts/exportar_diot/pendientes/03-proc_exportar_diot_no_deducibles_col37.sql`.
      Verificar 3 entradas y 54 salidas con nombres y orden sin cambios, `P_COL_37` y `P_COL_38` en
      `NUMERIC(18,2)` y las demás con el tipo de antes (spec: "Firma con la columna 37 decimal", "Tipo de
      la columna 38").
- [x] 4.3 `PROC_EXPORTAR_DIOT(10, 2026, 1)` y `(10, 2026, 0.5)` contra el resultado de 3.2. Specs: "IVA No
      Deducible en la columna 37", "Total de octubre", "Proveedor con facturas de construcción en octubre"
      y "Proveedor solo con construcción".
      - En los 9 proveedores con No Deducibles, lo que 3.2 dejó en `P_COL_38` pasa a `P_COL_37` y la 38
        queda en 0: CEX9809213U5 40.36, NWM9709244W4 79.74, TSO991022PB6 24.55, ICR9305317G4 31.72,
        CATB9102071BA 22.31, GSY930405FC2 67.27, FOOJ480301SG9 40.36, GAQV870528I6A 201.81 y
        CAPC920517FL6 68.06.
      - MLC890417H47 y SIO020814TB0 mantienen 248181.26 y 583.09 en la 38, con la 37 en 0.
      - Totales: 37 = 576.18 y 38 = 248764.35, con los dos factores.
      - Las demás columnas no cambian respecto de 3.2 en ningún proveedor.

## 5. Archivo generado

- [x] 5.1 Generar desde tepic con el exportador (`abm/exportador_excel`) la DIOT y el borrador de octubre de
      2026. Verificar:
      - La DIOT sale sin error, con 54 columnas, los importes de 4.3 en la columna 37 (con 2 decimales) y
        solo construcción en la 38.
      - El Excel del borrador trae la columna nueva `IVA_NO_COMPUTABLE` y el rótulo 'IVA NO ACREDITABLE'.

      Verificación manual: el desarrollador lo confirma con captura o con la descripción de lo visto.

## Testing automatizado (Playwright)

No aplica: el change no toca formularios. Los dos SPs se ejercitan por `firebird-clientes` en 3.x y el
exportador genérico en 5.1. Este último es manual porque el smoke de Playwright no corre contra tepic-prod.

## Workflow follow-up

- Mensaje al cliente en el ticket #73822: si regeneran la DIOT de meses anteriores, el IVA de los No
  Deducibles va a salir en la columna 37.
- Al terminar los cambios DIOT, subir los SPs al repositorio de migraciones (excepción DIOT). DESARROLLO
  lo cubre `apt-limpieza-fin-excepcion-tepic-prod`.
