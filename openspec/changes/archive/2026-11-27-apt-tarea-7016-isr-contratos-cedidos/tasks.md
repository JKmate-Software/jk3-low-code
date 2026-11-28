# Tasks

Todo se aplica en **tepic-prod** con `firebird-clientes` (`base: "tepic-prod"`).

- **Script:** se aplica con el ok explícito del desarrollador sobre el script mostrado, una sentencia
  por `execute-query`, con `change: "apt-tarea-7016-isr-contratos-cedidos"`. Entra en la excepción
  de la memoria `trabajo-en-tepic-prod`.
- **Corridas del SP completo:** las corre el desarrollador en IBExpert o SQLHammer. El agente no las
  lanza por MCP, porque un `WHERE` sobre el SP no acota su cursor y recorre el reporte completo.

## 1. Respaldo y línea base

- [x] 1.1 Generar `db-scripts/PROC_CONSULTA_ISR_TEPIC/rollback/apt-tarea-7016-isr-contratos-cedidos-01-sp-rollback.sql`
  a partir de `aplicados/20261127-apt-tarea-7014-isr-articulo-y-agrupacion-01-sp.sql`: el `CREATE
  OR ALTER` completo, con `SET TERM` y un encabezado de respaldo. Verificación:
  - el largo del cuerpo es igual a `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` en tepic-prod (30.454 el
    2026-11-27);
  - la fuente contiene `cambio r` (tarea 7014) y no contiene `cambio s`.
  Resultado (2026-11-27): 30.454 en tepic-prod y en el archivo, con `cambio r` y sin `cambio s`.
- [x] 1.2 El desarrollador corre la línea base antes de aplicar, con las dos fechas y anotando el
  tiempo de cada corrida:
  ```sql
  SELECT ESTATUS_OTORGAMIENTO, COUNT(*), COUNT(CESION), SUM(SALDO_TOTAL),
         SUM(IMPORTECANCELACIONSINIVA), SUM(IMPORTECANCELACIONIVA)
  FROM PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')
  GROUP BY ESTATUS_OTORGAMIENTO
  ```
  y la misma consulta con `('2026-11-30', '2025-12-31')`. Verificación: los resultados y los tiempos
  quedan anotados en esta task. Para 2025 se esperan 21.367 filas.
  Resultado `('2025-12-31', '2024-12-31')` (2026-11-27, 42 s):

  | ESTATUS_OTORGAMIENTO | Filas | `COUNT(CESION)` | `SALDO_TOTAL` | Canc. sin IVA | Canc. IVA |
  |---|---|---|---|---|---|
  | No Otorgado | 15.550 | 0 | 147.016.243,96 | 0 | 0 |
  | Otorgado | 5.706 | 0 | 865.160,38 | 97.745.860,65 | 6.201.420,02 |
  | Parcialmente Otorgado | 111 | 0 | 101.394,62 | 0 | 0 |

  21.367 filas; saldo 147.982.798,96. `CESION` vacía en todas las filas: la lectura de Intelisis
  (`MIG_CONTRATO.IDCONTRATOCD`) no completa ningún contrato del reporte (el Excel tiene 86 filas con
  cesión). Fuera del alcance de este change.

  Resultado `('2026-11-30', '2025-12-31')` (2026-11-27, 45 s):

  | ESTATUS_OTORGAMIENTO | Filas | `COUNT(CESION)` | `SALDO_TOTAL` | Canc. sin IVA | Canc. IVA |
  |---|---|---|---|---|---|
  | No Otorgado | 16.848 | 0 | 206.369.534,78 | 0 | 0 |
  | Otorgado | 6.728 | 0 | 28.893.117,52 | 106.602.058,92 | 6.779.203,12 |
  | Parcialmente Otorgado | 188 | 0 | 1.316.622,71 | 0 | 0 |

  23.764 filas; saldo 236.579.275,01.

## 2. SP

- [x] 2.1 Aplicar `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-7016-isr-contratos-cedidos-01-sp.sql`
  (1 sentencia, cambio s). Verificación en `RDB$PROCEDURES`: `RDB$VALID_BLR` = 1, la fuente contiene
  `cambio s` y su largo es igual al cuerpo del archivo.
  Resultado (2026-11-27): aplicado en tepic-prod con el ok del desarrollador. `RDB$VALID_BLR` = 1,
  contiene `cambio s` y el largo de la fuente (33.728) es igual al cuerpo del archivo.
  - Script: `aplicados/20261127-apt-tarea-7016-isr-contratos-cedidos-01-sp.sql`.
  - Respaldo: `rollback/20261127-apt-tarea-7016-isr-contratos-cedidos-01-sp-rollback.sql`.

## 3. Validación

- [x] 3.1 El desarrollador corre de nuevo las dos consultas de la task 1.2. Verificación:
  - con `('2025-12-31', '2024-12-31')`: resultado idéntico a la línea base, fila por fila del `GROUP
    BY`;
  - con `('2026-11-30', '2025-12-31')`: mismo total de filas y mismas sumas de importes. Las
    diferencias de `ESTATUS_OTORGAMIENTO` y de `COUNT(CESION)` solo pueden venir de contratos cedidos
    en JakeMate;
  - el tiempo de la corrida no aumenta en forma notable respecto de la línea base.
  Resultado (2026-11-27, corridas del desarrollador después de aplicar):
  - 2025: idéntico a la línea base en los 3 grupos (21.367 filas, `COUNT(CESION)` = 0).
  - 2026: 23.764 filas; `SUM(SALDO_TOTAL)` sin agrupar = 236.579.275,006502, igual a la línea base;
    cancelación 106.602.058,92 / 6.779.203,12 sin cambios. Por grupo: No Otorgado 16.838, Otorgado
    6.746 (20 con `CESION`), Parcialmente Otorgado 180: 10 contratos pasan de "No Otorgado" y 8 de
    "Parcialmente Otorgado" a "Otorgado"; los otros 2 cedidos ya eran "Otorgado".
  - Tiempo: 45 s, igual que la línea base.
- [x] 3.2 El desarrollador corre:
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
  Resultado (2026-11-27, corrida del desarrollador): 20 filas, todas con `CESION` no nula y
  `ESTATUS_OTORGAMIENTO` = `Otorgado`. Con fecha de otorgamiento, el estatus + la fecha (ej. 118512
  "Parcialmente Otorgado 24/07/2022", 119405 "Otorgado 25/04/2022"); sin fecha, solo el estatus (ej.
  115367 "No Otorgado"). Testigo 116537 (trámite 474, sin `Inserción` en `ORDEN` 1): `CESION` =
  ORNELAS CEJA CARLOS ALBERTO, el titular actual en `ORDEN` 1, igual a lo probado en la exploración.

## 4. Documentación

- [x] 4.1 Registrar en `docs/explorations/isr-intelsis-v2-diferencias-por-caso-contabilidad.md` el
  caso nuevo, "cesiones de JakeMate", con el criterio y la cantidad de contratos de la task 3.2.
  Verificación: el documento lista el caso.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): no aplica, porque el change no toca ningún formulario de
  `JK3-ADA/Forms/` ni de `playwright/formularios.json`. La verificación son las consultas del grupo 3.
- [x] 5.2 Verificación manual: el desarrollador abre el panel 913 "ISR" con fecha hasta 30/11/2026 y
  corte 31/12/2025 y busca un contrato de la task 3.2. Verificación, que confirma el desarrollador con
  captura o descripción: muestra el nuevo titular en `CESION`, el estatus con fecha en
  `ESTATUS_PRODUCTOS_CESION` y "Otorgado".
  Resultado (2026-11-27): el desarrollador confirmó que en el panel los datos salen bien.

## Workflow follow-up

- Archivar con `jkmate-archive`.
- Subir `PROC_CONSULTA_ISR_TEPIC` al repositorio de migraciones cuando termine la excepción de
  tepic-prod (≈ 2026-12-01).
