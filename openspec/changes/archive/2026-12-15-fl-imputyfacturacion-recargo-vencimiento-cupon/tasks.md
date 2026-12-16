# Tasks

## 1. Base de datos

- [x] 1.1 Extraer la versión actual de `PROC_CONSULTA_DEUDA_CONFIG` de DESARROLLO (la del script 94) a `db-scripts/imputyfacturacion/rollback/proc-consulta-deuda-config-recargo-cupon-rollback.sql`, con `SET TERM` y `CREATE OR ALTER` completo
- [x] 1.2 Aplicar `db-scripts/imputyfacturacion/pendientes/proc-consulta-deuda-config-recargo-cupon.sql` en DESARROLLO (reemplaza `PROC_CONSULTA_DEUDA_CONFIG` por la versión de Zunda con la corrección)

## 2. Verificación

- [x] 2.1 Confirmar en DESARROLLO que `PROC_CONSULTA_DEUDA_CONFIG` quedó con 43 parámetros (incluye `ID_UNICO_CUOTA`) y que `PROC_CONSULTA_DEUDA_AGRUP`, `PROC_CONSULTA_DEUDA_AGRUP_SEMI` y `PROC_CONSULTA_DEUDA_AGRUP_SEMI2` siguen válidos (`RDB$VALID_BLR = 1`)
- [x] 2.2 Si DESARROLLO tiene un cupón con filas en `VENCIMIENTOS_COMPROBANTES` y cuotas impagas, cobrarlo de prueba en `abm/imputyfacturacion` (sin confirmar el cobro) y verificar que el recargo vigente aparece una sola vez; si no hay, dejar anotado que el recargo se validó en la copia de Zunda (cupón de la config 16295)
  - Hecho 2026-12-15 contra el webservice consultaDeudaAgrupSemi del formulario (cupón L-0001-00000001 del talonario 53, config 466458, vencimientos 20/12 con recargo 0 y 10/01 con recargo 500): al 15/12 y 20/12 da 0, al 21/12 y 10/01 da 500, al 11/01 da 0 (sin interés por mora configurado). El cupón tiene una sola cuota; el recargo una vez por cupón con varias cuotas se validó en la copia de Zunda (config 16295).
- [x] 2.3 Confirmar que la fila del `CREATE OR ALTER` quedó en `DB_AUDITORIA_CAMBIOS` con `NOMBRE_CHANGE = 'fl-imputyfacturacion-recargo-vencimiento-cupon'`

## 3. Testing automatizado (Playwright)

- [x] 3.1 Correr el smoke de `abm/imputyfacturacion` (formulario 1111111704, cubierto por el ritual genérico de `playwright/formularios.json`): `npx playwright test -c playwright/playwright.config.js playwright/specs/_smoke.spec.js --project=PLENITEST -g "imputyfacturacion"` (`npm test -- -g "imputyfacturacion"` hoy se corta por `crm_paso3.spec.js` y `modificarcontratos.spec.js`)

## Workflow follow-up

- Al archivar, `jkmate-archive` sube la migración a ClienteFlutterMigraciones (paso 7).
- En la base real de Zunda el desarrollador aplica la migración (no el script de `db-scripts/`).
- El mensaje al cliente del ticket 75711 va en el cierre del ticket, no en este change.
