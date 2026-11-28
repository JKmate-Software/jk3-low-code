# Tasks

Todo se aplica en **tepic-prod** con `firebird-clientes` (`base: "tepic-prod"`).

- **Script:** se aplica con el ok explícito del desarrollador sobre el script mostrado, una sentencia
  por `execute-query`, con `change: "apt-tarea-7014-isr-articulo-y-agrupacion"`. Entra en la excepción
  de la memoria `trabajo-en-tepic-prod`.
- **Corridas del SP completo:** las corre el desarrollador en IBExpert o SQLHammer. El agente no las
  lanza por MCP, porque el SP recorre el reporte completo.

## 1. Respaldo

- [ ] 1.1 Generar `db-scripts/PROC_CONSULTA_ISR_TEPIC/rollback/apt-tarea-7014-isr-articulo-y-agrupacion-01-sp-rollback.sql`
  a partir de `aplicados/20261127-apt-tarea-7008-isr-fecha-baja-por-contrato-01-sp.sql`: el `CREATE OR
  ALTER` completo, con `SET TERM` y un encabezado de respaldo. Verificación:
  - el largo del cuerpo es igual a `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` en tepic-prod (28.974 el
    2026-11-27);
  - la fuente contiene `cambio q` y no contiene `cambio r`.
  Si algo difiere, parar y avisar: el pendiente parte de esa versión.

## 2. SP

- [ ] 2.1 Aplicar `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-7014-isr-articulo-y-agrupacion-01-sp.sql`
  (1 sentencia, cambio r). Verificación en `RDB$PROCEDURES` / `RDB$PROCEDURE_PARAMETERS`:
  `RDB$VALID_BLR` = 1, la fuente contiene `cambio r`, y `TIPO_CONTRATO` y `CATEGORIA` son
  `VARCHAR(1000)`.
- [ ] 2.2 Probar por MCP la lógica del cambio r sin correr el SP: las dos consultas de `LIST` del
  script, con el `COD_TALONARIO` / `NRO_COMPROBANTE` de tres contratos:
  - uno con un solo artículo `SERV-0007` -> 'SERV-0007' / 'SERVICIOS FUNERARIOS';
  - uno con varios artículos -> todos los artículos ordenados y sus agrupaciones sin repetir;
  - uno sin detalle -> las dos en `NULL`.
  Verificación: los resultados quedan anotados en esta task.

## 3. Validación

- [ ] 3.1 El desarrollador corre `SELECT COUNT(*), SUM(SALDO_TOTAL), SUM(IMPORTECANCELACIONSINIVA),
  SUM(IMPORTECANCELACIONIVA), COUNT(TIPO_CONTRATO), COUNT(CATEGORIA) FROM
  PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')`. Verificación:
  - 21.367 filas, saldo 147.982.798,96 y cancelación 97.745.860,65 / 6.201.420,02 (los mismos que en
    la task 4.1 de `apt-tarea-7008-isr-fecha-baja-por-contrato`);
  - `COUNT(TIPO_CONTRATO)` y `COUNT(CATEGORIA)` cerca del total (solo faltan los contratos sin detalle);
  - el tiempo de la corrida no crece de forma notable respecto de la anterior.
- [ ] 3.2 El desarrollador cruza el resultado con `TMP_ISR_INTELSIS` (por contrato y artículo) en los
  contratos migrados con un solo artículo. Verificación: `TIPO_CONTRATO` y `CATEGORIA` iguales, salvo
  ATAU-5000 (Intelisis: ATAU-4820, misma agrupación 'URNAS'). Si `TMP_ISR_INTELSIS` ya no existe, se
  compara una muestra de 10 contratos contra el Excel de Intelisis.

## 4. Documentación

- [ ] 4.1 Registrar en `docs/explorations/isr-intelsis-v2-diferencias-por-caso-contabilidad.md` el
  cambio de `TIPO_CONTRATO` / `CATEGORIA` (artículo y agrupación, concatenados si el comprobante tiene
  varios). Verificación: el documento lo menciona.

## 5. Testing

- [ ] 5.1 Testing automatizado (Playwright): no aplica, porque el change no toca ningún formulario de
  `JK3-ADA/Forms/` ni de `playwright/formularios.json`. La verificación son las consultas de los
  grupos 2 y 3.
- [ ] 5.2 Verificación manual: el desarrollador abre el panel 913 "ISR" con fecha hasta 31/12/2025 y
  corte 31/12/2024, y exporta a Excel. Verificación, que confirma el desarrollador con captura o
  descripción: `TIPO_CONTRATO` muestra los artículos y `CATEGORIA` las agrupaciones, completos (sin
  recorte a 50 caracteres), en pantalla y en el Excel.

## Workflow follow-up

- Archivar con `jkmate-archive`.
- Subir `PROC_CONSULTA_ISR_TEPIC` al repositorio de migraciones cuando termine la excepción de
  tepic-prod (≈ 2026-12-01).
