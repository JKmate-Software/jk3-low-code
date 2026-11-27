# Tasks

Todo se aplica en **tepic-prod** con `firebird-clientes` (`base: "tepic-prod"`).

- **Scripts:** cada uno se aplica con el ok explícito del desarrollador sobre el script mostrado, una
  sentencia por `execute-query`, con `change: "apt-tarea-7008-isr-fecha-baja-por-contrato"`.
  - El SP (01) entra en la excepción de la memoria `trabajo-en-tepic-prod`.
  - El `MERGE` de `CONTRATOS` (02) es un cambio de datos **fuera** de esa excepción.
- **Corridas del SP completo:** las corre el desarrollador en IBExpert o SQLHammer. El agente no las
  lanza por MCP.

## 1. Respaldo y línea base

- [x] 1.1 Generar `db-scripts/PROC_CONSULTA_ISR_TEPIC/rollback/apt-tarea-7008-isr-fecha-baja-por-contrato-01-sp-rollback.sql`
  a partir de `aplicados/20261125-apt-tarea-6951-isr-sin-contado-2026.sql`: el `CREATE OR ALTER`
  completo, con `SET TERM` y un encabezado de respaldo. Verificación:
  - el largo del cuerpo es igual a `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` en tepic-prod (27.299 el
    2026-11-27);
  - la fuente contiene `cambio p` y no contiene `cambio q`.
  Resultado (2026-11-27): 27.299 en tepic-prod y en el archivo, con `cambio p` y sin `cambio q`.
- [x] 1.2 Generar `db-scripts/PROC_CONSULTA_ISR_TEPIC/rollback/apt-tarea-7008-isr-fecha-baja-por-contrato-02-contratos-fecha-baja-rollback.sql`.
  Origen: un `SELECT COD_CONTRATO, COD_MOTIVO_BAJA FROM CONTRATOS` de los cancelados con
  `FECHA_BAJA < '01/01/1901'` en tepic-prod. El archivo lleva:
  - un encabezado de respaldo con la fecha de lectura;
  - la lista de `COD_CONTRATO`;
  - el inverso: `UPDATE CONTRATOS SET FECHA_BAJA = '01/01/1900', COD_MOTIVO_BAJA = NULL WHERE
    COD_CONTRATO IN (...)`, partido en bloques de 200 ids como máximo.

  Verificación: 457 contratos leídos, todos con `COD_MOTIVO_BAJA` nulo. Si algo difiere, parar y
  avisar.
  Resultado (2026-11-27): 457 contratos distintos, los 457 con motivo nulo; 3 sentencias de `UPDATE`.
- [x] 1.3 El desarrollador corre la línea base del ISR antes de aplicar nada:
  ```sql
  SELECT ESTADO, COUNT(*), COUNT(FECHA_BAJA), COUNT(FECHACANCELACION),
         SUM(SALDO_TOTAL), SUM(IMPORTECANCELACIONSINIVA), SUM(IMPORTECANCELACIONIVA)
  FROM PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')
  GROUP BY ESTADO
  ```
  Verificación: el resultado queda anotado en esta task. Se espera un total de 21.367 filas.
  Nota (2026-11-27): el desarrollador dio el ok para aplicar antes de correr la línea base. La
  validación del grupo 4 compara contra los controles conocidos: 21.367 filas, saldo 147.982.798,96 y
  cancelación 97.745.860,65 / 6.201.420,02 (task 3.2 de `apt-tarea-6951-isr-sin-contado-2026`).

## 2. SP

- [x] 2.1 Aplicar `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-7008-isr-fecha-baja-por-contrato-01-sp.sql`
  (1 sentencia, cambio q). Verificación en `RDB$PROCEDURES`: `RDB$VALID_BLR` = 1 y la fuente
  contiene `cambio q`.
  Resultado (2026-11-27): aplicado en tepic-prod con el ok del desarrollador. `RDB$VALID_BLR` = 1,
  contiene `cambio q` y el largo de la fuente (28.974) es igual al cuerpo del archivo.
  - Script: `aplicados/20261127-apt-tarea-7008-isr-fecha-baja-por-contrato-01-sp.sql`.
  - Respaldo: `rollback/20261127-apt-tarea-7008-isr-fecha-baja-por-contrato-01-sp-rollback.sql`.
- [x] 2.2 Por MCP, ejecutar el SP acotado a la propuesta 98128 (`SELECT COD_CONTRATO, ESTADO,
  FECHA_BAJA, FECHACANCELACION FROM PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31') WHERE
  COD_PROPUESTA = 98128`). Si tarda más de unos minutos, cortarlo y pasárselo al desarrollador.
  Nota (2026-11-27): no se lanza por MCP, porque el `WHERE` no acota el cursor del SP y recorre el
  reporte completo. La corre el desarrollador.
  Verificación:
  - 119848 sale con 11/04/2022;
  - 119846 y 119847 salen con `FECHA_BAJA` y `FECHACANCELACION` nulas.
  Resultado (2026-11-27): el desarrollador confirmó que los datos salen bien.

## 3. Corrección de datos en `CONTRATOS`

- [x] 3.1 Aplicar `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-7008-isr-fecha-baja-por-contrato-02-contratos-fecha-baja.sql`
  (1 sentencia, `MERGE`). Verificación:
  - 457 filas afectadas;
  - ningún contrato cancelado queda con `FECHA_BAJA < '01/01/1901'`;
  - quedan 252 con 31/07/2016 y 205 con fecha entre 24/08/2016 y 24/11/2025;
  - los 457 quedan con `COD_MOTIVO_BAJA` = 4;
  - testigos: 119848 en 11/04/2022, 103699 en 29/03/2022 y 110470 en 10/10/2023;
  - los 2 vigentes (91575 y el otro) siguen en 1900-01-01.
  Resultado (2026-11-27): aplicado en tepic-prod con el ok del desarrollador. Sobre los 457 ids del
  respaldo:
  - 252 con 31/07/2016 y 205 con fecha entre 24/08/2016 y 24/11/2025, los 457 con motivo 4;
  - ninguno con la baja antes del alta, y 0 cancelados con 1900-01-01;
  - testigos OK: 119848 en 11/04/2022, 103699 en 29/03/2022 y 110470 en 10/10/2023;
  - siguen con 1900-01-01 solo los 2 vigentes (91575 sin cambios); 119846 y 119847 sin baja.
  - Script: `aplicados/20261127-apt-tarea-7008-isr-fecha-baja-por-contrato-02-contratos-fecha-baja.sql`.
  - Respaldo: `rollback/20261127-apt-tarea-7008-isr-fecha-baja-por-contrato-02-contratos-fecha-baja-rollback.sql`.

## 4. Validación del ISR

- [x] 4.1 El desarrollador corre de nuevo la consulta de la task 1.3. Verificación contra la línea
  base:
  - mismo total de filas (21.367) y mismas sumas de `SALDO_TOTAL` e `IMPORTECANCELACION*`;
  - en `ESTADO` = 'VIGENTE', `COUNT(FECHA_BAJA)` baja a 3 o menos: solo 91575, 107103 y 133820, si
    entran al reporte;
  - en `ESTADO` = 'CANCELADO', `COUNT(FECHA_BAJA)` no baja.
  Resultado (2026-11-27, corrida del desarrollador después de aplicar):

  | ESTADO | Filas | Con `FECHA_BAJA` | Con `FECHACANCELACION` | `SALDO_TOTAL` | Canc. sin IVA | Canc. IVA |
  |---|---|---|---|---|---|---|
  | ACTIVO | 5 | 0 | 0 | 2.661,51 | 0 | 0 |
  | CANCELADO | 5.220 | 5.219 | 5.219 | 26.953.300,08 | 97.745.860,65 | 6.201.420,02 |
  | CONCLUIDO | 82 | 0 | 0 | 0,26 | 0 | 0 |
  | OTORGADO | 100 | 0 | 0 | 230.299,49 | 0 | 0 |
  | PARCIALMENTE OTORGADO | 4 | 0 | 0 | 0,00 | 0 | 0 |
  | VIGENTE | 15.956 | 0 | 0 | 120.796.537,63 | 0 | 0 |

  - 21.367 filas en total;
  - saldo 147.982.798,96 y cancelación 97.745.860,65 / 6.201.420,02, iguales al control de la 6951;
  - ningún contrato no cancelado sale con fecha de baja. Los 3 de IT no tienen fecha de baja en el
    reporte, así que no entran en él.
  Sin línea base previa no se puede comparar el `COUNT(FECHA_BAJA)` de CANCELADO. Hay 1 cancelado
  sin fecha de baja: por la regla, no tiene cancelación de su artículo en Intelisis y su `FECHA_BAJA`
  en `CONTRATOS` es nula. No se identificó cuál es.
- [x] 4.2 Comparar el estatus de otorgamiento contra `TMP_ISR_V2_JK.ESTATUS_OTORG_CORTE`, si la tabla
  todavía existe (se borra con `99-tmp-drop.sql`, ≈ 2026-11-28). Si ya no existe, el desarrollador
  compara `ESTATUS_OTORGAMIENTO` por `GROUP BY` contra la línea base. Verificación: ningún contrato
  cambia de estatus de otorgamiento con `FECHA_HASTA` 31/12/2025.
  Resultado (2026-11-27): el desarrollador cruzó el ISR contra `TMP_ISR_V2_JK` por `COD_CONTRATO`
  filtrando `ESTATUS_OTORG_CORTE IS DISTINCT FROM ESTATUS_OTORGAMIENTO`: 0 filas.

## 5. Documentación

- [x] 5.1 Actualizar `docs/explorations/7008-isr-baja-por-propuesta.md` con el resultado de los
  grupos 2 a 4: filas afectadas, conteos antes y después, y testigos. Verificación: el documento
  tiene una sección "Resultado" con esos números.
- [x] 5.2 Registrar en `docs/explorations/isr-intelsis-v2-diferencias-por-caso-contabilidad.md` el
  caso nuevo, "fecha de baja por propuesta", con la causa, la corrección y las 3 inconsistencias para
  IT (91575, 107103, 133820). Verificación: el documento lista el caso.
  Resultado (2026-11-27): "Caso 9 — Fecha de baja copiada a todos los productos de la propuesta —
  CORREGIDO", con la causa, la corrección, los datos y los 3 contratos para IT.

## 6. Testing

- [x] 6.1 Testing automatizado (Playwright): no aplica, porque el change no toca ningún formulario de
  `JK3-ADA/Forms/` ni de `playwright/formularios.json`. La verificación son las consultas de los
  grupos 2 a 4.
- [x] 6.2 Verificación manual: el desarrollador abre el panel 913 "ISR" con fecha hasta 31/12/2025 y
  corte 31/12/2024 y busca la propuesta 98128. Verificación, que confirma el desarrollador con
  captura o descripción: 119846 y 119847 sin fecha de baja, y 119848 con 11/04/2022.
  Resultado (2026-11-27): el desarrollador confirmó que los datos salen bien.

## Workflow follow-up

- Consultar con IT de TEPIC los 3 contratos vigentes que tienen una cancelación CONCLUIDA en
  Intelisis (91575, 107103, 133820), y los 2 vigentes con `FECHA_BAJA` 1900-01-01.
- Archivar con `jkmate-archive`.
- Subir `PROC_CONSULTA_ISR_TEPIC` al repositorio de migraciones cuando termine la excepción de
  tepic-prod (≈ 2026-12-01). El `MERGE` de `CONTRATOS` es de datos y no se sube.
