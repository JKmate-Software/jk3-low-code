# Tasks

Todo se aplica en **tepic-prod** con `firebird-clientes` (`base: "tepic-prod"`).

- **Scripts:** cada uno se aplica con el ok explícito del desarrollador sobre el script mostrado, una
  sentencia por `execute-query`, con `change: "apt-tarea-7008-isr-fecha-baja-por-contrato"`.
  - El SP (01) entra en la excepción de la memoria `trabajo-en-tepic-prod`.
  - El `MERGE` de `CONTRATOS` (02) es un cambio de datos **fuera** de esa excepción.
- **Corridas del SP completo:** las corre el desarrollador en IBExpert o SQLHammer. El agente no las
  lanza por MCP.

## 1. Respaldo y línea base

- [ ] 1.1 Generar `db-scripts/PROC_CONSULTA_ISR_TEPIC/rollback/apt-tarea-7008-isr-fecha-baja-por-contrato-01-sp-rollback.sql`
  a partir de `aplicados/20261125-apt-tarea-6951-isr-sin-contado-2026.sql`: el `CREATE OR ALTER`
  completo, con `SET TERM` y un encabezado de respaldo. Verificación:
  - el largo del cuerpo es igual a `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` en tepic-prod (27.299 el
    2026-11-27);
  - la fuente contiene `cambio p` y no contiene `cambio q`.
- [ ] 1.2 Generar `db-scripts/PROC_CONSULTA_ISR_TEPIC/rollback/apt-tarea-7008-isr-fecha-baja-por-contrato-02-contratos-fecha-baja-rollback.sql`.
  Origen: un `SELECT COD_CONTRATO, COD_MOTIVO_BAJA FROM CONTRATOS` de los cancelados con
  `FECHA_BAJA < '01/01/1901'` en tepic-prod. El archivo lleva:
  - un encabezado de respaldo con la fecha de lectura;
  - la lista de `COD_CONTRATO`;
  - el inverso: `UPDATE CONTRATOS SET FECHA_BAJA = '01/01/1900', COD_MOTIVO_BAJA = NULL WHERE
    COD_CONTRATO IN (...)`, partido en bloques de 200 ids como máximo.

  Verificación: 457 contratos leídos, todos con `COD_MOTIVO_BAJA` nulo. Si algo difiere, parar y
  avisar.
- [ ] 1.3 El desarrollador corre la línea base del ISR antes de aplicar nada:
  ```sql
  SELECT ESTADO, COUNT(*), COUNT(FECHA_BAJA), COUNT(FECHACANCELACION),
         SUM(SALDO_TOTAL), SUM(IMPORTECANCELACIONSINIVA), SUM(IMPORTECANCELACIONIVA)
  FROM PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')
  GROUP BY ESTADO
  ```
  Verificación: el resultado queda anotado en esta task. Se espera un total de 21.367 filas.

## 2. SP

- [ ] 2.1 Aplicar `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-7008-isr-fecha-baja-por-contrato-01-sp.sql`
  (1 sentencia, cambio q). Verificación en `RDB$PROCEDURES`: `RDB$VALID_BLR` = 1 y la fuente
  contiene `cambio q`.
- [ ] 2.2 Por MCP, ejecutar el SP acotado a la propuesta 98128 (`SELECT COD_CONTRATO, ESTADO,
  FECHA_BAJA, FECHACANCELACION FROM PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31') WHERE
  COD_PROPUESTA = 98128`). Si tarda más de unos minutos, cortarlo y pasárselo al desarrollador.
  Verificación:
  - 119848 sale con 11/04/2022;
  - 119846 y 119847 salen con `FECHA_BAJA` y `FECHACANCELACION` nulas.

## 3. Corrección de datos en `CONTRATOS`

- [ ] 3.1 Aplicar `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-7008-isr-fecha-baja-por-contrato-02-contratos-fecha-baja.sql`
  (1 sentencia, `MERGE`). Verificación:
  - 457 filas afectadas;
  - ningún contrato cancelado queda con `FECHA_BAJA < '01/01/1901'`;
  - quedan 252 con 31/07/2016 y 205 con fecha entre 24/08/2016 y 24/11/2025;
  - los 457 quedan con `COD_MOTIVO_BAJA` = 4;
  - testigos: 119848 en 11/04/2022, 103699 en 29/03/2022 y 110470 en 10/10/2023;
  - los 2 vigentes (91575 y el otro) siguen en 1900-01-01.

## 4. Validación del ISR

- [ ] 4.1 El desarrollador corre de nuevo la consulta de la task 1.3. Verificación contra la línea
  base:
  - mismo total de filas (21.367) y mismas sumas de `SALDO_TOTAL` e `IMPORTECANCELACION*`;
  - en `ESTADO` = 'VIGENTE', `COUNT(FECHA_BAJA)` baja a 3 o menos: solo 91575, 107103 y 133820, si
    entran al reporte;
  - en `ESTADO` = 'CANCELADO', `COUNT(FECHA_BAJA)` no baja.
- [ ] 4.2 Comparar el estatus de otorgamiento contra `TMP_ISR_V2_JK.ESTATUS_OTORG_CORTE`, si la tabla
  todavía existe (se borra con `99-tmp-drop.sql`, ≈ 2026-11-28). Si ya no existe, el desarrollador
  compara `ESTATUS_OTORGAMIENTO` por `GROUP BY` contra la línea base. Verificación: ningún contrato
  cambia de estatus de otorgamiento con `FECHA_HASTA` 31/12/2025.

## 5. Documentación

- [ ] 5.1 Actualizar `docs/explorations/7008-isr-baja-por-propuesta.md` con el resultado de los
  grupos 2 a 4: filas afectadas, conteos antes y después, y testigos. Verificación: el documento
  tiene una sección "Resultado" con esos números.
- [ ] 5.2 Registrar en `docs/explorations/isr-intelsis-v2-diferencias-por-caso-contabilidad.md` el
  caso nuevo, "fecha de baja por propuesta", con la causa, la corrección y las 3 inconsistencias para
  IT (91575, 107103, 133820). Verificación: el documento lista el caso.

## 6. Testing

- [ ] 6.1 Testing automatizado (Playwright): no aplica, porque el change no toca ningún formulario de
  `JK3-ADA/Forms/` ni de `playwright/formularios.json`. La verificación son las consultas de los
  grupos 2 a 4.
- [ ] 6.2 Verificación manual: el desarrollador abre el panel 913 "ISR" con fecha hasta 31/12/2025 y
  corte 31/12/2024 y busca la propuesta 98128. Verificación, que confirma el desarrollador con
  captura o descripción: 119846 y 119847 sin fecha de baja, y 119848 con 11/04/2022.

## Workflow follow-up

- Consultar con IT de TEPIC los 3 contratos vigentes que tienen una cancelación CONCLUIDA en
  Intelisis (91575, 107103, 133820), y los 2 vigentes con `FECHA_BAJA` 1900-01-01.
- Archivar con `jkmate-archive`.
- Subir `PROC_CONSULTA_ISR_TEPIC` al repositorio de migraciones cuando termine la excepción de
  tepic-prod (≈ 2026-12-01). El `MERGE` de `CONTRATOS` es de datos y no se sube.
