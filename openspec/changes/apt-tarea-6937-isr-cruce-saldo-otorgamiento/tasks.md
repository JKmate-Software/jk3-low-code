# Tasks

Todo se hace en **tepic-prod** (`firebird-clientes`, `base: "tepic-prod"`) y solo se escribe en
`TMP_ISR_V2_EXCEL` y `TMP_ISR_V2_JK`.

- **Sentencias cortas:** las aplica el agente con ok del desarrollador sobre el grupo mostrado. Una
  sentencia por `execute-query`, con `change: "apt-tarea-6937-isr-cruce-saldo-otorgamiento"`, y
  parando en el primer error.
- **Cargas masivas y el `MERGE` desde el SP:** las corre el desarrollador en IBExpert, con el script
  que deja el agente.
- **Consultas por MCP:** solo sobre las `TMP_ISR_V2_*` (memoria `consultas-pesadas-firebird`).
- **Scripts:** en `workspace/ISR/carga-v2/` (design, decisión 7).

## 1. Excel: quitar la copia de CEN6267 y cargar las 6 columnas

- [x] 1.1 Escribir `workspace/ISR/carga-v2/06-excel-ajuste-filas.sql` con tres sentencias:
  - `DELETE FROM TMP_ISR_V2_EXCEL WHERE NRO_FILA = 14926`;
  - `UPDATE ... SET EXCLUIR = 0, MOTIVO_EXCLUIR = NULL` para las filas 13233, 13353, 16224 y 18260;
  - un `SELECT` de control.

  Aplicarlo con ok (lo aplica el agente). Verificación: el control da 21.367 filas, todas con
  `EXCLUIR` = 0.
- [x] 1.2 Escribir `workspace/ISR/carga-v2/07-excel-columnas.sql`. Lleva `ALTER TABLE TMP_ISR_V2_EXCEL
  ADD` de `SALDO_TOTAL`, `DEV_SIN_IVA`, `DEV_IVA`, `CANC_SIN_IVA` y `CANC_IVA` (`DOUBLE PRECISION`) y
  `ESTATUS_OTORGAMIENTO` (`VARCHAR(50)`). Aplicarlo con ok (lo aplica el agente). Verificación:
  `RDB$RELATION_FIELDS` muestra las 6 columnas.
- [x] 1.3 Generar `workspace/ISR/carga-v2/08-excel-carga-columnas.sql`. El generador es un script
  Python en el scratchpad que lee el Excel con `openpyxl` en solo lectura: columnas 20, 23 y 36 a 39
  de la hoja `BD COBROS actual`, filas desde la 6. El Excel ya no tiene la copia de CEN6267: la fila
  14926 o posterior del Excel corresponde a `NRO_FILA` + 1.
  - Un `UPDATE ... WHERE NRO_FILA = n AND UPPER(TRIM(FACTURA_CFDI)) = '<folio>'` por fila, en lotes
    con `COMMIT`.
  - Celda vacía = `NULL`. Números sin notación científica.
  - Al pie, un `SELECT` de control con el conteo y la suma de cada columna.
  - En el encabezado, las sumas esperadas calculadas en Python.

  Verificación: las sumas esperadas del encabezado dan saldo 147.583.361,91, devolución
  809.066,89 / 35.521,14 y cancelación 98.148.073,70 / 6.223.530,11.
- [x] 1.4 El desarrollador corre `08-excel-carga-columnas.sql` en IBExpert (conexión UTF8).
  Verificación: el control del pie coincide con las sumas esperadas del encabezado (diferencia menor
  a 0,01), y `N_ESTATUS` da 21.367 (todas las filas actualizadas, con el folio validado).

## 2. JK: recargar desde el SP actual

- [x] 2.1 Escribir `workspace/ISR/carga-v2/09-jk-recarga-sp.sql` con:
  - `ALTER TABLE TMP_ISR_V2_JK ADD` de las mismas 6 columnas más `ESTATUS_OTORGAMIENTO2` y `ESTADO`;
  - un `MERGE` desde `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` por `COD_CONTRATO`: si la
    fila existe, actualiza las 8 columnas y `CFDI_SP_NUEVO`; si no existe, inserta la fila completa
    con `ARTICULO` = `TIPO_CONTRATO`;
  - un `SELECT` de control al pie: filas, sumas de importes y folios nulos o repetidos.

  Verificación: el script existe y su `MERGE` respeta las columnas de `01-tablas.sql`, `04` y `05`.
- [x] 2.2 El desarrollador corre `09-jk-recarga-sp.sql` en IBExpert. Verificación del control del pie:
  - 21.367 filas, `CFDI_SP_NUEVO` sin nulos ni repetidos;
  - cada suma igual a la columna "SP actual" de la tabla del proposal (diferencia menor a 0,01).

  Si una suma no coincide, se explica antes de seguir (design, riesgo de la línea de base).

## 3. Emparejamiento

- [x] 3.1 Emparejar por MCP: `TMP_ISR_V2_EXCEL.FACTURA_CFDI` = `TMP_ISR_V2_JK.CFDI_SP_NUEVO`.
  Verificación:
  - 21.367 pares, sin filas sueltas de ningún lado;
  - en todos los pares coinciden `MOVID` y artículo (ATAU-5000 de JK = ATAU-4820 del Excel).

  Si falla, parar y listar las filas sin par.

## 4. Comparación por columna

- [x] 4.1 Para las 5 columnas de importe, contar por MCP los pares que coinciden y los que difieren:
  - con tolerancia 1;
  - con tolerancia 0,01;
  - la suma de las diferencias.

  Verificación: una tabla por columna con los tres valores y la consulta usada. La suma de las
  diferencias es igual a la diferencia de totales de la tabla del proposal.
- [x] 4.2 Para el otorgamiento, armar por MCP la matriz Excel × JK de valores normalizados (design,
  decisión 5), con `ESTATUS_OTORGAMIENTO` y con `ESTATUS_OTORGAMIENTO2`, cortada por `ESTADO` de JK.
  Verificación: la matriz suma 21.367 en las dos lecturas y está la consulta usada.

## 5. Diagnóstico

- [x] 5.1 Clasificar las diferencias de importe en grupos y dar para cada uno: cantidad, importe,
  2 o 3 contratos de ejemplo y causa (SP, dato de JK o Excel).
  - Contrastar primero con las diferencias aceptadas de la corrida 15 (situación C, pares PVA, filas
    de $1; ver `docs/explorations/isr-intelsis-cruce-importes-diferencias.md`) y con `ISR_AJUSTES`.
  - Empezar por la devolución sin IVA (+37.902,29).

  Verificación: los grupos suman el total de diferencias de cada columna de la 4.1.
- [x] 5.2 Clasificar las diferencias de otorgamiento en grupos, con ejemplos. Separar el grupo
  "SP no aplica el criterio cancelado = Otorgado" (contratos con `ESTADO` cancelado) de los demás.
  Verificación: los grupos suman las celdas fuera de la diagonal de la matriz de la 4.2.

## 6. Documentación

- [x] 6.1 Escribir `docs/explorations/isr-intelsis-v2-saldo-devol-canc-otorgamiento.md` con:
  - la conciliación de totales: contadora → sin fila 14926 → JK, con la diferencia explicada por
    grupo;
  - los resultados de la 4.1 y la 4.2, con sus consultas;
  - los grupos de la 5.1 y la 5.2;
  - qué se informa a Contabilidad o a Intelisis y qué va a un change aparte del SP.

  Verificación: el documento tiene esas secciones, y cada número sale de una consulta de las tasks
  4 o 5.

## 7. Testing

- [x] 7.1 Testing automatizado (Playwright): no aplica. El change no toca ningún formulario de
  `JK3-ADA/Forms/` ni de `playwright/formularios.json`. La verificación son los controles y las
  consultas de los grupos 1 a 5. Verificación: `git status` no muestra cambios fuera de:
  - `openspec/changes/apt-tarea-6937-isr-cruce-saldo-otorgamiento/`;
  - `workspace/ISR/carga-v2/`;
  - `docs/explorations/`.

## Workflow follow-up

- Si el diagnóstico pide corregir `PROC_CONSULTA_ISR_TEPIC` (por ejemplo, el criterio cancelado =
  Otorgado), proponer un change aparte sobre `proc_consulta_isr_tepic/consulta-isr`.
- Borrar `TMP_ISR_V2_EXCEL` y `TMP_ISR_V2_JK` en la limpieza de diciembre (`99-tmp-drop.sql`).
- Archivar con `jkmate-archive`.
