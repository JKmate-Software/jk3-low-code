# Tasks

Todo se aplica en **tepic-prod** con `firebird-clientes` (`base: "tepic-prod"`).

- **Script:** se aplica con el ok explícito del desarrollador sobre el script mostrado, una sentencia
  por `execute-query`, con `change: "apt-tarea-7016-isr-contratos-cedidos"`. Entra en la excepción
  de la memoria `trabajo-en-tepic-prod`.
- **Corridas del SP completo:** las corre el desarrollador en IBExpert o SQLHammer. El agente no las
  lanza por MCP, porque un `WHERE` sobre el SP no acota su cursor y recorre el reporte completo.

## 1. Respaldo y línea base

- [ ] 1.1 Generar `db-scripts/PROC_CONSULTA_ISR_TEPIC/rollback/apt-tarea-7016-isr-contratos-cedidos-01-sp-rollback.sql`
  a partir de `aplicados/20261127-apt-tarea-7014-isr-articulo-y-agrupacion-01-sp.sql`: el `CREATE
  OR ALTER` completo, con `SET TERM` y un encabezado de respaldo. Verificación:
  - el largo del cuerpo es igual a `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` en tepic-prod (30.454 el
    2026-11-27);
  - la fuente contiene `cambio r` (tarea 7014) y no contiene `cambio s`.
- [ ] 1.2 El desarrollador corre la línea base antes de aplicar, con las dos fechas y anotando el
  tiempo de cada corrida:
  ```sql
  SELECT ESTATUS_OTORGAMIENTO, COUNT(*), COUNT(CESION), SUM(SALDO_TOTAL),
         SUM(IMPORTECANCELACIONSINIVA), SUM(IMPORTECANCELACIONIVA)
  FROM PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')
  GROUP BY ESTATUS_OTORGAMIENTO
  ```
  y la misma consulta con `('2026-11-30', '2025-12-31')`. Verificación: los resultados y los tiempos
  quedan anotados en esta task. Para 2025 se esperan 21.367 filas.

## 2. SP

- [ ] 2.1 Aplicar `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-7016-isr-contratos-cedidos-01-sp.sql`
  (1 sentencia, cambio s). Verificación en `RDB$PROCEDURES`: `RDB$VALID_BLR` = 1, la fuente contiene
  `cambio s` y su largo es igual al cuerpo del archivo.

## 3. Validación

- [ ] 3.1 El desarrollador corre de nuevo las dos consultas de la task 1.2. Verificación:
  - con `('2025-12-31', '2024-12-31')`: resultado idéntico a la línea base, fila por fila del `GROUP
    BY`;
  - con `('2026-11-30', '2025-12-31')`: mismo total de filas y mismas sumas de importes. Las
    diferencias de `ESTATUS_OTORGAMIENTO` y de `COUNT(CESION)` solo pueden venir de contratos cedidos
    en JakeMate;
  - el tiempo de la corrida no aumenta en forma notable respecto de la línea base.
- [ ] 3.2 El desarrollador corre:
  ```sql
  SELECT COD_CONTRATO, CONTRATO, CESION, ESTATUS_PRODUCTOS_CESION, ESTATUS_OTORGAMIENTO,
         FECHA_DE_OTORGAMIENTO
  FROM PROC_CONSULTA_ISR_TEPIC('2026-11-30', '2025-12-31')
  WHERE COD_CONTRATO IN (SELECT H.COD_CONTRATO FROM HIST_CONTRATOS_CLIENTES H
                         JOIN MOTIVOS_CAMBIOS_TITULARES M ON M.COD_MOTIVO_CAMBIO_TITULAR = H.COD_MOTIVO_CAMBIO_TITULAR
                         WHERE M.ES_TRANFERENCIA_CONTRATO = 1)
  ```
  Verificación, sobre las filas que devuelve (solo los cedidos que entran al reporte):
  - todas con `CESION` no nula y `ESTATUS_OTORGAMIENTO` = `Otorgado`;
  - `ESTATUS_PRODUCTOS_CESION` = estatus + ` dd/mm/aaaa` cuando hay `FECHA_DE_OTORGAMIENTO`, y solo
    el estatus cuando no la hay;
  - la cantidad de filas queda anotada en esta task.
  Si ningún testigo del spec (7499, 15624, 20604, 39664, 44614, 116537) entra al reporte, se elige
  uno de los devueltos y se coteja su `CESION` contra `CONTRATOS_CLIENTES` / `HIST_CONTRATOS_CLIENTES`.

## 4. Documentación

- [ ] 4.1 Registrar en `docs/explorations/isr-intelsis-v2-diferencias-por-caso-contabilidad.md` el
  caso nuevo, "cesiones de JakeMate", con el criterio y la cantidad de contratos de la task 3.2.
  Verificación: el documento lista el caso.

## 5. Testing

- [ ] 5.1 Testing automatizado (Playwright): no aplica, porque el change no toca ningún formulario de
  `JK3-ADA/Forms/` ni de `playwright/formularios.json`. La verificación son las consultas del grupo 3.
- [ ] 5.2 Verificación manual: el desarrollador abre el panel 913 "ISR" con fecha hasta 30/11/2026 y
  corte 31/12/2025 y busca un contrato de la task 3.2. Verificación, que confirma el desarrollador con
  captura o descripción: muestra el nuevo titular en `CESION`, el estatus con fecha en
  `ESTATUS_PRODUCTOS_CESION` y "Otorgado".

## Workflow follow-up

- Archivar con `jkmate-archive`.
- Subir `PROC_CONSULTA_ISR_TEPIC` al repositorio de migraciones cuando termine la excepción de
  tepic-prod (≈ 2026-12-01).
