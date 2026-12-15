# Tasks

## 1. Respaldo y línea base

- [x] 1.1 Extraer el DDL actual de `PROC_LIST_CONTROL_ASI_CONTABLE` en DESARROLLO con `extract_ddl`
  (`jk3-DESARROLLO`, type `procedure`) y guardarlo, con `SET TERM`, en
  `db-scripts/mayor_contabilidad/rollback/proc-list-control-asi-contable-nro-doc-soporte-rollback.sql`.
  Para verificar: el archivo declara 19 salidas y contiene `GROUP BY DA.COD_ASIENTO`.
- [x] 1.2 Registrar la línea base en DESARROLLO con `firebird-desarrollo`: para un ejercicio y rango
  con movimientos (fechas ≤ 2024-09-30), anotar `COUNT(*)`, `SUM(DEBE)` y `SUM(HABER)` agrupados por
  `COD_CUENTA` de `PROC_LIST_CONTROL_ASI_CONTABLE`, y lo mismo para `LIST_SALDO_CUENTAS_3RO_ACUM` con
  los mismos parámetros. Para verificar: los valores quedan anotados en el reporte de apply.

## 2. SP con NRO_DOCUMENTO_SOPORTE

- [x] 2.1 Aplicar
  `db-scripts/mayor_contabilidad/pendientes/proc-list-control-asi-contable-nro-doc-soporte.sql`
  (versión Plenitud + `NRO_DOCUMENTO_SOPORTE`) en DESARROLLO, con el flujo de scripts de
  `jkmate-apply`. Para verificar: `RDB$PROCEDURE_PARAMETERS` muestra 10 entradas y 26 salidas, con
  las 19 originales con el mismo nombre y tipo, y `NRO_DOCUMENTO_SOPORTE` `INTEGER` al final
  (spec: "Compatibilidad de la firma").
- [x] 2.2 Verificar "Asiento generado por un comprobante de proveedor": buscar en DESARROLLO un
  asiento con `ASIENTOS_MODULOS.COD_COMPROBANTE_PROVEEDOR` cuyo comprobante tenga
  `NRO_DOCUMENTO_SOPORTE` no nulo, ejecutar el SP en su rango y confirmar que todas sus filas traen
  ese valor. Repetirlo con `COD_PROVEEDOR` informado (escenario "Filtro por tercero"). Si no hay un
  caso así en DESARROLLO, consultar uno en `plenitud` (solo lectura) y dejar asentado que el valor
  solo se validó por estructura.
  > Apply 2026-11-03: DESARROLLO no tiene ningún `NRO_DOCUMENTO_SOPORTE` cargado. Validado por
  > estructura en `plenitud` (asiento 2758449, comprobante 96822: los 2 renglones dan 410). La rama
  > `CUIT_TERCERO` compila, pero no se pudo ejercitar con datos: `NRO_DOCUMENTO_CALC` está vacío.
- [x] 2.3 Verificar "Asiento de otro origen": un asiento de `MOVIMIENTOS_FONDOS` o uno manual trae
  `NRO_DOCUMENTO_SOPORTE` en `NULL`.
- [x] 2.4 Contrastar con la línea base de 1.2. Por `COD_CUENTA`, `SUM(DEBE)` y `SUM(HABER)` deben ser
  iguales a los de antes. `COUNT(*)` puede ser mayor (requisito "Una fila por renglón de asiento y
  centro de costo"). `CLIENTE_PROVEEDOR` y `NRO_COMPROBANTE` salen en `NULL` (escenario "Renglón sin
  tercero cargado"). Registrar las diferencias en el reporte de apply.
  > Apply 2026-11-03: `HABER` igual; `DEBE` +30.300 por el asiento 8036, que tiene 101 filas en
  > `MOVIMIENTOS_FONDOS` y un renglón sobreimputado en 300. Asientos con varias filas en
  > `ASIENTOS_MODULOS`/`MOVIMIENTOS_FONDOS` quedan fuera de alcance (decisión del desarrollador: el SP
  > asume relación 1 a 1, como en Plenitud). Filas: 2047 → 537186.
- [x] 2.5 Verificar que `LIST_SALDO_CUENTAS_3RO_ACUM` se ejecuta sin error con los parámetros de 1.2 y
  que sus totales coinciden con la línea base. Registrar que sus nombres de tercero salen vacíos en
  DESARROLLO por `DET_ASIENTOS.TERCERO`.

## 3. Integración con el formulario

- [x] 3.1 Verificar que el webservice `PROC_LIST_CONTROL_ASI_CONTABLE` (`SELECT *`) devuelve
  `NRO_DOCUMENTO_SOPORTE`, ejecutando su SQL (`consultar_webservice_por_nombre` de `jk3-DESARROLLO`
  para confirmarlo) con los parámetros de 1.2. No se tocan controles ni grillas de
  `mayor_contabilidad`, así que no aplica `compilar_y_previsualizar`.

## Testing automatizado (Playwright)

- `mayor_contabilidad` ya está en `playwright/formularios.json`: lo cubre el ritual smoke genérico,
  sin spec nuevo. Comando: `npm test -- -g "mayor_contabilidad"`. Confirma que el formulario sigue
  abriendo y consultando con el SP nuevo.

## Workflow follow-up

- Archivar con `jkmate-archive` cuando el script esté en `aplicados/`.
- Entrega a Plenitud: el script es un superconjunto de su versión actual (suma
  `NRO_DOCUMENTO_SOPORTE`). Se despliega fuera de `db-scripts/`.
