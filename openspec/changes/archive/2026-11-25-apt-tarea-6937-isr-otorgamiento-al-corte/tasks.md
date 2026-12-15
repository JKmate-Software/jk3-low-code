# Tasks

Todo se aplica en **tepic-prod** con `firebird-clientes` (`base: "tepic-prod"`), bajo la excepción
de la memoria `trabajo-en-tepic-prod`.

- **Scripts:** ok del desarrollador sobre el grupo mostrado. Una sentencia por `execute-query`, con
  `change: "apt-tarea-6937-isr-otorgamiento-al-corte"`, parando en el primer error.
- **Corridas del SP completo y el `MERGE`:** las corre el desarrollador en IBExpert.
- **Consultas por MCP:** solo sobre las `TMP_ISR_V2_*`.

Todo esto tiene que hacerse **antes** del `99-tmp-drop.sql`.

## 1. Respaldo

- [x] 1.1 Generar `db-scripts/PROC_CONSULTA_ISR_TEPIC/rollback/apt-tarea-6937-isr-otorgamiento-al-corte-rollback.sql`
  desde `aplicados/20261123-02-proc-consulta-isr-tepic-contado-1.sql`: el `CREATE OR ALTER` completo
  con `SET TERM` y un encabezado de respaldo.
  Verificación: el largo del cuerpo es igual a `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` en tepic-prod
  (26.059), y la fuente no contiene `cambio o`.

## 2. SP

- [x] 2.1 Aplicar `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-6937-isr-otorgamiento-al-corte.sql`
  (1 sentencia, cambio o). Verificación en `RDB$PROCEDURES`: `RDB$VALID_BLR` = 1 y la fuente
  contiene `cambio o`.

## 3. Validación

- [x] 3.1 El desarrollador corre en IBExpert `workspace/ISR/carga-v2/10-jk-otorgamiento-al-corte.sql`,
  que deja el agente. Es un `MERGE` desde el SP que guarda `ESTATUS_OTORGAMIENTO` en una columna
  nueva, `ESTATUS_OTORG_CORTE`, de `TMP_ISR_V2_JK`, con un control al pie (filas, sumas de importes
  y duración). Verificación:
  - 21.367 filas;
  - sumas de importes iguales al control del `09` (saldo 147.982.798,96; cancelación 97.745.860,65
    / 6.201.420,02);
  - duración anotada.
  Resultado (2026-11-25): 21.367 filas, sumas iguales al `09` y 0 filas con importe distinto;
  duración del `MERGE` ≈ 1 minuto (estimada por el desarrollador, sin medición exacta ni la del `09`
  para comparar).
- [x] 3.2 Comparar por MCP `ESTATUS_OTORG_CORTE` contra el Excel. Verificación:
  - **44 diferencias**: 9 de la situación C, 17 con servicio en enero de 2026, 10 del caso 6 y 8 del
    caso 7;
  - ningún valor con CR/LF;
  - los renglones que cambian respecto de `ESTATUS_OTORGAMIENTO` son solo los esperados.

## 4. Documentación

- [x] 4.1 Actualizar `docs/explorations/isr-intelsis-v2-saldo-devol-canc-otorgamiento.md` (sección
  4) y `docs/explorations/isr-intelsis-v2-diferencias-por-caso-contabilidad.md` (casos 3, 4 y 5)
  con el resultado de la 3.2. Sumar los 14 renglones de enero de 2026 que pasan a diferir.
  Verificación: los dos documentos muestran 44 diferencias y la lista de los 17 de enero.

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): no aplica. El change no toca ningún formulario de
  `JK3-ADA/Forms/` ni de `playwright/formularios.json`. La verificación son las consultas del
  grupo 3.
- [x] 5.2 Verificación manual: el desarrollador abre el panel 913 "ISR" con fecha hasta 31/12/2025 y
  corte 31/12/2024. Verificación, que confirma el desarrollador con captura o descripción:
  - el panel carga;
  - CEN5711 sale "No Otorgado";
  - MA10269 sale "Otorgado".

## Workflow follow-up

- Archivar `apt-proc-consulta-isr-tepic` (dueño de la capability) antes que este change.
- Subir `PROC_CONSULTA_ISR_TEPIC` al repositorio de migraciones al terminar la excepción de
  tepic-prod (≈ 2026-12-01).
- `apt-tarea-6937-isr-cruce-saldo-otorgamiento` queda abierto por si Contabilidad cambia el criterio
  de los importes.
