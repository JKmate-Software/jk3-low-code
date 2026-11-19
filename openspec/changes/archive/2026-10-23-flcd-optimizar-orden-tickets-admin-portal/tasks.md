## 1. Resguardo previo (obligatorio por ser un `CREATE OR ALTER` sobre un procedure existente)

- [x] 1.1 Extraer el DDL actual de `PROC_GET_TICKETS_ADMIN_PORTAL` (post-fix de índice, el que está
      hoy en producción/desarrollo) a
      `db-scripts/misTicketsInterno/rollback/optimizar-orden-tickets-admin-portal-rollback.sql`.

## 2. Script de BD

- [x] 2.1 Escribir el `CREATE OR ALTER PROCEDURE PROC_GET_TICKETS_ADMIN_PORTAL` reestructurado en
      `db-scripts/misTicketsInterno/pendientes/optimizar-orden-tickets-admin-portal.sql`, según
      design.md - Decisions: 2 bloques `IF/ELSE` por `COALESCE(:P_ORDEN_POR_AGENDA, 0)`, con
      `ORDER BY` literal (no `CASE`) en el bloque por fecha, separando las ramas `DESC`/`ASC` según
      `COALESCE(:P_ORDEN_DESC, 1)`. Mismo `SELECT` list, mismos `JOIN`s y mismo `PLAN JOIN` que el
      procedure actual en ambos bloques (sin tocar el `PLAN` del `NOT EXISTS`, ya optimizado).
- [x] 2.2 Encabezado del script con el motivo (ver proposal.md - Why) y una nota marcando que los 2
      bloques del `SELECT` deben mantenerse sincronizados ante cambios futuros (design.md - Risks).

## 3. Validación de performance

- [x] 3.1 Aplicado en DESARROLLO (agente, `firebird-desarrollo`, confirmación explícita del
      programador, 2026-10-23). Medido con `analyze-query-performance` (3 corridas, `P_CANTIDAD=10000`,
      filtros NULL) para el caso por fecha desc: 4091ms / 2985ms / 2883ms → promedio **3.320ms**, vs
      baseline de ~3.590ms documentado en proposal.md - Why. Mejora de ~7%, dentro del rango de
      variación entre corridas (2.883–4.091ms) — no es una mejora atribuible de forma confiable al
      cambio.
- [x] 3.2 Medido el caso por agenda (`P_ORDEN_POR_AGENDA=1`): 4287ms / 3494ms / 4264ms → promedio
      **4.015ms**. No hay baseline previo de este caso puntual (el baseline de proposal.md es con
      `P_ORDEN_POR_AGENDA=0`); queda como dato de referencia, no como comparación válida.
- [x] 3.3 **No hay mejora medible en el caso por fecha.** La prueba aislada en design.md (fuera del
      procedure, sin forzar `PLAN JOIN`, dejando elegir el optimizador libremente) había dado ~2.370ms,
      pero dentro del procedure —con el mismo `PLAN JOIN` explícito que ya traía el SP— la ganancia es
      marginal (~7%, ruido) con `analyze-query-performance`. La hipótesis de que el `ORDER BY` con
      `CASE` era el costo dominante no se confirmó del todo en esa medición; lo más probable es que el
      `PLAN JOIN` forzado limite al optimizador de una forma que la prueba aislada no replicaba del
      todo. **Decisión del desarrollador (2026-10-23): mantener el cambio.** Confirmado desde su
      cliente SQL: Execute 2s 157ms + Fetch 2s 94ms (~4,25s) contra el ~5,39s de antes de este change
      (Execute 2s 719ms + Fetch 2s 672ms) — mejora real de ~21%, mayor a la que había mostrado
      `analyze-query-performance` por su variación entre corridas. No se revierte.

## 4. Verificación funcional

- [x] 4.1 Verificación manual confirmada por el desarrollador (2026-10-23): la grilla de
      `170421179-misTicketsInterno` devuelve los mismos tickets y el mismo orden visible para los 4
      criterios (fecha asc/desc, agenda asc/desc) que antes del change — mismo contrato, solo cambia el
      tiempo de respuesta.

## 5. Testing automatizado (Playwright)

- [x] 5.1 `170421179-misTicketsInterno` ya está en `playwright/formularios.json`: el ritual smoke
      genérico (`playwright/specs/_smoke.spec.js`) lo cubre (abre el formulario, controles responden).
      No se escribe spec propio — este change no toca controles ni eventos, solo el procedure.
      Bloqueado para el agente en este entorno (toolchain de Playwright no instalado, sin
      `node_modules` en `playwright/`); el desarrollador lo corrió desde su propio toolchain
      (`npm test -- -g "misTicketsInterno"`) y confirmó el resultado OK (2026-10-23).
