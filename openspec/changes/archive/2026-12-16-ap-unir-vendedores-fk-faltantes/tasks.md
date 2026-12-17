# Tasks

Scripts en `db-scripts/unir_vendedores_repetidos/`. `jkmate-apply` pide la confirmación del grupo antes de ejecutarlos.

## 1. Igualar DESARROLLO con Tepic

- [x] 1.1 Comparar de nuevo `UNIR_VENDEDORES` de tepic-prod y de DESARROLLO (`RDB$PROCEDURE_SOURCE`, normalizando
  espacios finales y saltos de línea). Verificar que el de Tepic coincide con el cuerpo de
  `pendientes/02-unir_vendedores-version-tepic.sql` y el de DESARROLLO con el de
  `rollback/02-unir_vendedores-version-tepic-rollback.sql`. Si alguno cambió, actualizar los scripts antes de seguir.
- [x] 1.2 Confirmar el respaldo `rollback/02-unir_vendedores-version-tepic-rollback.sql` (estado previo de DESARROLLO,
  ya extraído). Verificar que existe y que su cuerpo es el de 1.1.
- [x] 1.3 Tablas `OCR_VENDEDORES`, `HIST_UNION_VEND` y `HIST_TEMP_VENDEDOR`: `pendientes/01-tablas-vendedores.sql`.
  Verificar en `RDB$RELATION_FIELDS` y `RDB$RELATION_CONSTRAINTS` que las columnas, `PK_OCR_VENDEDORES` y
  `OCR_VENDEDORES_X_VENDEDORES` coinciden con Tepic, salvo los 3 porcentajes sin NOT NULL (`design.md`).
- [x] 1.4 `UNIR_VENDEDORES` igual al de Tepic: `pendientes/02-unir_vendedores-version-tepic.sql`. Verificar que el
  fuente de DESARROLLO es igual al de tepic-prod.

## 2. Corrección

- [x] 2.1 Confirmar el respaldo `rollback/03-unir_vendedores-call-center-rollback.sql` (versión de Tepic). Verificar que
  su cuerpo es igual al del script 02.
- [x] 2.2 Reasignación de `CALL_CENTER_LLAMADAS_ARTICULOS`: `pendientes/03-unir_vendedores-call-center.sql`. Verificar
  que la única diferencia con tepic-prod es ese `UPDATE` y que los parámetros siguen siendo `VEND_ELIMINAR` y
  `VEND_QUEDA`.

## 3. Verificación

- [x] 3.1 En DESARROLLO, con dos vendedores de prueba (el que se elimina, con una fila en
  `CALL_CENTER_LLAMADAS_ARTICULOS` y porcentajes en NULL), unirlos desde `abm/unir_vendedores_repetidos`. Verificar
  que la fila queda con el vendedor que se conserva, que el otro ya no existe en `VENDEDOR` y que hay una fila en
  `HIST_UNION_VEND` y otra en `HIST_TEMP_VENDEDOR`.
  Hecho el 2026-12-16 con 1073743221 (eliminado) y 1073743222 (queda). DESARROLLO no tiene `FK_CALL_CENTER_VENDEDOR`:
  prueba la reasignación, no el error original (eso es 3.2). Datos de prueba que quedaron: `VENDEDOR` 1073743222,
  `CALL_CENTER_LLAMADAS_ARTICULOS` (1, 6, 'CTA') y una fila en `HIST_UNION_VEND` y en `HIST_TEMP_VENDEDOR`.
- [x] 3.2 En `tepic-test`, con el SP del script 03 instalado a mano por el desarrollador, unir 1380 con 1000255 (u otro
  vendedor con filas en `CALL_CENTER_LLAMADAS_ARTICULOS`, si esos no están). Verificar que termina sin error de
  `FK_CALL_CENTER_VENDEDOR`.
  Hecho el 2026-12-16 por el agente, con autorización explícita del desarrollador para `tepic-test`. Con el SP anterior
  (igual a tepic-prod) la unión falló con `FK_CALL_CENTER_VENDEDOR`; con el del script 03 terminó sin error. Las 30
  llamadas y los 215 comprobantes de 1380 pasaron a 1000255. El SP corregido quedó instalado en `tepic-test`.

## 4. Testing automatizado (Playwright)

- [x] 4.1 `unir_vendedores_repetidos` ya está en `playwright/formularios.json`: lo cubre el smoke genérico, sin spec
  nuevo. Correr `npm test -- -g "unir_vendedores_repetidos"` y verificar que pasa.
  Hecho con `npm test -- _smoke.spec.js -g ...`: sin ese filtro la corrida se corta porque `crm_paso3.spec.js` y
  `modificarcontratos.spec.js` no cargan (`loadConfig is not a function`), ajeno a este change.

## Workflow follow-up

- Al subir la migración, tener en cuenta que las 3 tablas del script 01 ya existen en Tepic (`design.md`, Migration
  Plan).
- Con la corrección instalada en tepic-prod, repetir la unión de 1380 con 1000255.
