# Tasks

Todo se aplica en **tepic-prod** con `firebird-clientes` (`base: "tepic-prod"`), bajo la excepción
de la memoria `trabajo-en-tepic-prod`.

- **Script:** necesita el ok del desarrollador. Se manda una sola sentencia por `execute-query`,
  con `change: "apt-tarea-6951-isr-sin-contado-2026"`.
- **Corridas del SP completo:** las corre el desarrollador en IBExpert o SQLHammer. El agente no
  las lanza por MCP.

## 1. Respaldo

- [x] 1.1 Generar
  `db-scripts/PROC_CONSULTA_ISR_TEPIC/rollback/20261125-apt-tarea-6951-isr-sin-contado-2026-rollback.sql`
  a partir de `aplicados/20261125-apt-tarea-6937-isr-otorgamiento-al-corte.sql`: el
  `CREATE OR ALTER` completo, con `SET TERM` y un encabezado de respaldo. Verificación:
  - el largo del cuerpo es igual a `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` en tepic-prod (27.222 el
    2026-11-25);
  - la fuente contiene `cambio o` y no contiene `cambio p`.

## 2. SP

- [x] 2.1 Aplicar `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-6951-isr-sin-contado-2026.sql`
  (1 sentencia, cambio p). Verificación en `RDB$PROCEDURES`: `RDB$VALID_BLR` = 1 y la fuente
  contiene `cambio p`.

## 3. Validación

- [x] 3.1 El desarrollador corre `PROC_CONSULTA_ISR_TEPIC('2026-01-31', '2025-12-31')`.
  Verificación:
  - 21.601 filas, contra 21.621 del Excel;
  - ninguno de los 20 `COD_CONTRATO` de `workspace/isr/ISR Enero 2026.xlsx` aparece (142314 …
    144982);
  - ninguna fila con `FECHA >= 01/01/2026` y `PLAZO` = '0'.
  Resultado (2026-11-25): 21.601 filas. La primera corrida dio 21.598: 3 contratos migrados (114561,
  117095, 133725) tenían `COD_ESTADO_CONTRATO` NULL por `CARGAR_INHUMACION_DE_EXTIN_WEB` (falta la macro
  `ESTCONPARU`); el desarrollador les restauró el estado desde un backup. Corrección en un change aparte.
- [x] 3.2 El desarrollador corre `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')`.
  Verificación: 21.367 filas, con las sumas de importes iguales al control del cambio o (saldo
  147.982.798,96; cancelación 97.745.860,65 / 6.201.420,02).
  Resultado (2026-11-25): 21.367 filas; saldo 147.982.798,96; cancelación 97.745.860,65 / 6.201.420,02.

## 4. Documentación

- [x] 4.1 Registrar el caso en la tarea 6951 y en
  `docs/explorations/isr-intelsis-v2-diferencias-por-caso-contabilidad.md`: ventas de contado de
  2026, 20 contratos en enero, con la causa y la corrección. Verificación: el documento lista el
  caso con los 20 contratos.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): no aplica, porque el change no toca ningún formulario
  de `JK3-ADA/Forms/`. La verificación son las corridas del grupo 3.
- [x] 5.2 Verificación manual: el desarrollador abre el panel 913 "ISR" con fecha hasta 31/01/2026
  y corte 31/12/2025. Verificación: el panel carga y no muestra el contrato 142314.

## Workflow follow-up

- Archivar `apt-proc-consulta-isr-tepic` (dueño de la capability) antes que este change.
- Subir `PROC_CONSULTA_ISR_TEPIC` al repositorio de migraciones cuando termine la excepción de
  tepic-prod (≈ 2026-12-01).
