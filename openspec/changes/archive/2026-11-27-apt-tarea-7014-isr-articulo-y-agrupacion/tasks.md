# Tasks

Todo se aplica en **tepic-prod** con `firebird-clientes` (`base: "tepic-prod"`).

- **Script:** se aplica con el ok explícito del desarrollador sobre el script mostrado, una sentencia
  por `execute-query`, con `change: "apt-tarea-7014-isr-articulo-y-agrupacion"`. Entra en la excepción
  de la memoria `trabajo-en-tepic-prod`.
- **Corridas del SP completo:** las corre el desarrollador en IBExpert o SQLHammer. El agente no las
  lanza por MCP, porque el SP recorre el reporte completo.

## 1. Respaldo

- [x] 1.1 Generar `db-scripts/PROC_CONSULTA_ISR_TEPIC/rollback/apt-tarea-7014-isr-articulo-y-agrupacion-01-sp-rollback.sql`
  a partir de `aplicados/20261127-apt-tarea-7008-isr-fecha-baja-por-contrato-01-sp.sql`: el `CREATE OR
  ALTER` completo, con `SET TERM` y un encabezado de respaldo. Verificación:
  - el largo del cuerpo es igual a `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` en tepic-prod (28.974 el
    2026-11-27);
  - la fuente contiene `cambio q` y no contiene `cambio r`.
  Si algo difiere, parar y avisar: el pendiente parte de esa versión.

## 2. SP

- [x] 2.1 Aplicar `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-7014-isr-articulo-y-agrupacion-01-sp.sql`
  (1 sentencia, cambio r). Verificación en `RDB$PROCEDURES` / `RDB$PROCEDURE_PARAMETERS`:
  `RDB$VALID_BLR` = 1, la fuente contiene `cambio r`, y `TIPO_CONTRATO` y `CATEGORIA` son
  `VARCHAR(1000)`.
- [x] 2.2 Probar por MCP la lógica del cambio r sin correr el SP: las dos consultas de `LIST` del
  script, con el `COD_TALONARIO` / `NRO_COMPROBANTE` de tres contratos:
  - uno con un solo artículo `SERV-0007` -> 'SERV-0007' / 'SERVICIOS FUNERARIOS';
  - uno con varios artículos -> todos los artículos ordenados y sus agrupaciones sin repetir;
  - uno sin detalle -> las dos en `NULL`.
  Verificación: los resultados quedan anotados en esta task.
  Resultado (tepic-prod, 2026-11-27):
  - 138726 (10406 / C-0001-00138726, solo `SERV-0007`): 'SERV-0007' / 'SERVICIOS FUNERARIOS'.
  - 142309 (10269 / F-0001-00001451, 2 artículos): 'ATAU-4400, SERV-0018' / 'FERETROS, SERVICIOS
    FUNERARIOS'.
  - 114116 (sin comprobante): `NULL` / `NULL`.
  En 2021-2025 no apareció ningún contrato con más de un artículo distinto: los primeros son de 2026.

## 3. Validación

- [x] 3.1 El desarrollador corre `SELECT COUNT(*), SUM(SALDO_TOTAL), SUM(IMPORTECANCELACIONSINIVA),
  SUM(IMPORTECANCELACIONIVA), COUNT(TIPO_CONTRATO), COUNT(CATEGORIA) FROM
  PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')`. Verificación:
  - 21.367 filas, saldo 147.982.798,96 y cancelación 97.745.860,65 / 6.201.420,02 (los mismos que en
    la task 4.1 de `apt-tarea-7008-isr-fecha-baja-por-contrato`);
  - `COUNT(TIPO_CONTRATO)` y `COUNT(CATEGORIA)` cerca del total (solo faltan los contratos sin detalle);
  - el tiempo de la corrida no crece de forma notable respecto de la anterior.
  Resultado (desarrollador, 2026-11-27): 21.367 filas, saldo 147.982.798,961301, cancelación
  97.745.860,6543 / 6.201.420,0157, `COUNT(TIPO_CONTRATO)` = `COUNT(CATEGORIA)` = 21.367 (todas
  informadas). Tiempo de la corrida: igual que la anterior.
- [x] 3.2 El desarrollador cruza el resultado con `TMP_ISR_INTELSIS` (por contrato y artículo) en los
  contratos migrados con un solo artículo. Verificación: `TIPO_CONTRATO` y `CATEGORIA` iguales, salvo
  ATAU-5000 (Intelisis: ATAU-4820, misma agrupación 'URNAS'). Si `TMP_ISR_INTELSIS` ya no existe, se
  compara una muestra de 10 contratos contra el Excel de Intelisis.
  Resultado (agente por MCP, a pedido del desarrollador, 2026-11-27): sin correr el SP, con su misma
  lógica (artículos de `DET_COMPROBANTES` y agrupación por subgrupo), cruzando cada fila de
  `TMP_ISR_INTELSIS` (`MIG_ID` = `COD_PROPUESTA`, más el artículo) con los contratos JK 2021-2025 de un
  solo artículo. De 21.382 filas, cada una encuentra un solo contrato: 20.565 son iguales en artículo
  y agrupación, y 817 son ATAU-5000 frente a ATAU-4820 con la misma agrupación. No hay diferencias de
  categoría ni filas sin contrato. En 2021-2025 todos los contratos del cruce tienen un solo artículo.

## 4. Documentación

- [x] 4.1 Registrar en `docs/explorations/isr-intelsis-v2-diferencias-por-caso-contabilidad.md` el
  cambio de `TIPO_CONTRATO` / `CATEGORIA` (artículo y agrupación, concatenados si el comprobante tiene
  varios). Verificación: el documento lo menciona.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): no aplica, porque el change no toca ningún formulario de
  `JK3-ADA/Forms/` ni de `playwright/formularios.json`. La verificación son las consultas de los
  grupos 2 y 3.
- [x] 5.2 Verificación manual: el desarrollador abre el panel 913 "ISR" con fecha hasta 31/12/2025 y
  corte 31/12/2024, y exporta a Excel. Verificación, que confirma el desarrollador con captura o
  descripción: `TIPO_CONTRATO` muestra los artículos y `CATEGORIA` las agrupaciones, completos (sin
  recorte a 50 caracteres), en pantalla y en el Excel.
  Resultado: el desarrollador confirmó con una captura que "salen bien" (2026-11-27). Se ven artículos
  (`SERV-0007`, `ATAU-5000`, `LOCAL-0084`...) y agrupaciones ('SERVICIOS FUNERARIOS', 'URNAS', 'CRIPTAS
  DE 4 GAVETAS...'). Al 31/12/2025 ningún valor pasa de 50 caracteres (todo contrato tiene un solo
  artículo, ver 3.2): el recorte a 50 solo se podría ver en contratos de 2026 con varios artículos.

## Workflow follow-up

- Archivar con `jkmate-archive`.
- Subir `PROC_CONSULTA_ISR_TEPIC` al repositorio de migraciones cuando termine la excepción de
  tepic-prod (≈ 2026-12-01).
