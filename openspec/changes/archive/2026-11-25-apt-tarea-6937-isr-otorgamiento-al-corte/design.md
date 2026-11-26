# Design

## Context

Ver proposal.md, "Why". Hoy `PROC_CONSULTA_ISR_TEPIC` toma `ESTATUS_OTORGAMIENTO` en el cursor
principal: es la descripción de `ESTADOS_OTORGAMIENTOS` según `CONTRATOS.COD_ESTADO_OTORGAMIENTO`,
el estado de hoy.

- El SP ya calcula `FECHA_DE_OTORGAMIENTO`: devengado de Intelisis
  (`MIG_VICSFCONTROLDEVENGADOS`) o, si no hay, el primer servicio. También `ESTATUS_OTORGAMIENTO2`
  (Otorgado si hay fecha). Ninguna de las dos se usa para esta corrección.
- La versión vigente en tepic-prod es la del cambio n:
  `aplicados/20261123-02-proc-consulta-isr-tepic-contado-1.sql`. El largo del cuerpo (26.059) es
  igual al `RDB$PROCEDURE_SOURCE` del 2026-11-24.

## Goals / Non-Goals

**Goals:**
- Informar el estatus de otorgamiento a la fecha de corte, con la regla simulada en el análisis
  (291 → 44 diferencias).

**Non-Goals:**
- Locales parcialmente otorgados (caso 6) y otorgados sin servicio (caso 7): quedan pendientes.
- Cambiar `ESTATUS_OTORGAMIENTO2`, `FECHA_DE_OTORGAMIENTO`, `ESTATUS` u otra columna.
- Reconstruir el estatus histórico de un local (si al corte era parcial y hoy es total). No hay
  historia de `COD_ESTADO_OTORGAMIENTO`, así que se usa el estatus actual.

## Decisions

1. **Bloque nuevo después del cálculo de `ESTATUS_OTORGAMIENTO2` (cambio o), con dos variables
   (`BAJA_CONTRATO` y `PRIMER_SERVICIO`).** Toca lo mínimo y deja igual el cursor y las demás
   columnas.

2. **Fecha de baja desde `CONTRATOS.FECHA_BAJA`, con un `SELECT` por la PK.**
   - No se usa la variable `FECHA_BAJA`: en ventas migradas se pisa con la fecha de cancelación de
     `MIG_VENTA` (`SELECT FIRST 1 ... INTO`, que no toca la variable si no hay fila).
   - La simulación se hizo con `CONTRATOS.FECHA_BAJA`. Con esa fecha, los contratos cancelados en
     enero de 2026 (situación C) quedan fuera de la regla 1.

3. **Primer servicio con `MIN(SERVICIO_SEPELIO.FECHA)`**, la misma unión que ya usa el SP para
   `FECHA_DE_OTORGAMIENTO`.
   - Alternativa descartada: usar `FECHA_DE_OTORGAMIENTO`. Mezcla el devengado de Intelisis, y no
     se simuló con ese dato.
   - Alternativa descartada: "sin servicio hasta el corte = No Otorgado". Rompe 83 contratos
     otorgados sin servicio que coinciden con el Excel.

4. **Orden de las reglas: cancelado primero.** Un cancelado hasta el corte es "Otorgado" aunque su
   primer servicio sea posterior. Así coincide con el Excel en los 4.575 cancelados.

5. **Normalizar la descripción** con `TRIM(REPLACE(REPLACE(x, ASCII_CHAR(13), ''), ASCII_CHAR(10), ''))`
   antes de aplicar las reglas.

## Risks / Trade-offs

- **[Riesgo] 14 renglones que hoy coinciden con el Excel pasan a diferir.** El Excel los da como
  otorgados por servicios del 06/01 al 20/01/2026.
  → Mitigación: es coherente con la opción B. Se informa en el documento por caso. Si Contabilidad
  cambia de criterio y toma los movimientos de enero, la regla 2 tendría que usar otra fecha.
- **[Riesgo] Dos consultas más por contrato.** Las dos son por índice: la PK de `CONTRATOS` y el
  contrato en `SERVICIOS_SEPELIOS_CONTRATOS`, que el SP ya consulta.
  → Mitigación: se mide la duración antes y después, en la misma corrida de validación (task 3.1).
- **[Riesgo] Las tablas de validación se borran con `99-tmp-drop.sql` (≈ 2026-11-28).**
  → Mitigación: aplicar y validar antes; está en el Impact del proposal.

## Migration Plan

1. Respaldo de la versión vigente en `rollback/` (task 1.1).
2. Aplicar en tepic-prod con ok (task 2.1).
3. Validar con la recarga de `TMP_ISR_V2_JK` (tasks 3.x).
4. Si algo falla: aplicar el rollback (`CREATE OR ALTER` de la versión del cambio n).
5. Al terminar la excepción de tepic-prod (≈ 2026-12-01), subirlo al repositorio de migraciones
   junto con los cambios m y n.
