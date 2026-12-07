## 1. Respaldo previo (rollback)

- [x] 1.1 Extraer el DDL vigente de `PROC_INSERT_ADIC` en DESARROLLO con `extract_ddl` de
  `jk3-DESARROLLO` (`type: procedure`) y guardarlo, con `SET TERM`, en
  `db-scripts/100841137-modificarcontratos/rollback/dm-ticket-72610-proc-insert-adic-cliente-temp-rollback.sql`.
- [x] 1.2 Extraer el DDL vigente de `PROC_GET_CLI_PLAN_CON_BENF_TEMP` en DESARROLLO de la misma forma
  y guardarlo en
  `db-scripts/100841137-modificarcontratos/rollback/dm-ticket-72610-proc-get-cli-plan-benf-nombre-rollback.sql`.
- [x] 1.3 Extraer el DDL vigente de `PROC_GET_ADIC_IND` en DESARROLLO de la misma forma y guardarlo en
  `db-scripts/100841137-modificarcontratos/rollback/dm-ticket-72610-proc-get-adic-ind-cliente-temp-rollback.sql`.
- [x] 1.4 Extraer el DDL vigente de `PROC_DELETE_ADIC_IND` en DESARROLLO de la misma forma y
  guardarlo en
  `db-scripts/100841137-modificarcontratos/rollback/dm-ticket-72610-proc-delete-adic-ind-cliente-temp-rollback.sql`.

## 2. Base de datos

- [x] 2.1 `PROC_INSERT_ADIC`: resolver `COD_CLIENTE` desde `CONFIG_CUOTA_PER_CLI_TEMP` por
  (`COD_CONFIGURACION`, `PORDEN`) antes del `MAX(ORDEN_DET_CFG)`, con fallback a `PCOD_CLIENTE`;
  `COD_VENDEDOR INTEGER = NULL` con fallback a `CONFIG_CUOTAS_PER_TEMP.COD_VENDEDOR`. Script:
  `db-scripts/100841137-modificarcontratos/aplicados/20261130-dm-ticket-72610-proc-insert-adic-cliente-temp.sql`.
  **Reemplazada por la 5.3** (revisión 2026-12-07: base Plenitud prod, numeración por solicitud).
- [x] 2.2 `PROC_GET_CLI_PLAN_CON_BENF_TEMP`: `CLIENTE` desde `PRE_CONFIG_CLIENTE` por `ORDEN`
  (apellido + nombre), fallback a `CLIENTES.NOMBRE` y a categoría - edad. Script:
  `db-scripts/100841137-modificarcontratos/aplicados/20261130-dm-ticket-72610-proc-get-cli-plan-benf-nombre.sql`.
- [x] 2.3 `PROC_GET_ADIC_IND`: si no hay filas para (config, `PCOD_CLIENTE`, `PORDEN`), usar el
  `COD_CLIENTE` de `CONFIG_CUOTA_PER_CLI_TEMP` por (config, `PORDEN`). Misma firma. Script:
  `db-scripts/100841137-modificarcontratos/aplicados/20261130-dm-ticket-72610-proc-get-adic-ind-cliente-temp.sql`.
- [x] 2.4 `PROC_DELETE_ADIC_IND`: si no hay fila para (config, `PCOD_CLIENTE`, `ORDEN_DET_CFG = PORDEN`),
  tomar el `ORDEN` del integrante en `PRE_CONFIG_CLIENTE` por (config, `PCOD_CLIENTE`) y usar el
  `COD_CLIENTE` de `CONFIG_CUOTA_PER_CLI_TEMP` para ese orden en el borrado y la renumeración. Misma
  firma. Script:
  `db-scripts/100841137-modificarcontratos/aplicados/20261130-dm-ticket-72610-proc-delete-adic-ind-cliente-temp.sql`.
  **Reemplazada por la 5.4** (revisión 2026-12-07: base Plenitud prod, con beneficiarios).

## 3. Verificación de datos en DESARROLLO (solo SELECT)

- [x] 3.1 Con `firebird-desarrollo`, después del caso 4.2, confirmar que la fila nueva quedó con el
  `COD_VENDEDOR` de `CONFIG_CUOTAS_PER_TEMP` (no probar `PROC_INSERT_ADIC` con un `SELECT` suelto:
  inserta). Verificado 2026-11-30: plan 68 en 650968, orden 1, `COD_CLIENTE` 425206,
  `ORDEN_DET_CFG` 2, `COD_VENDEDOR` 1000000.
- [x] 3.2 Después del caso 4.2 (config 650968, integrante orden 1: 450175 en `PRE_CONFIG_CLIENTE`,
  425206 en `CONFIG_CUOTA_PER_CLI_TEMP`, con un plan que ese integrante **no** tenga asignado),
  verificar que el adicional nuevo tiene `COD_CLIENTE` 425206, `IMPORTE` > 0 y que
  `TOTAL_IMPORTE_CONFIG_TEMP` lo suma. Después del destildado, que la fila ya no está y los
  `ORDEN_DET_CFG` restantes del integrante quedaron renumerados desde 1.
  Avance 2026-11-30: alta verificada (plan 68, cliente 425206). En DESARROLLO la pantalla no
  recalcula porque con `PRJ_FUTURO` usa `jkmtEvalConfigAgregado` → `JKMT_EVAL_CONFIG_AGREGADO`, que
  es un stub (`NUEVO_IMPORTE = 0`); con `JKMT_EVAL_CONFIG(650968)` corrido a mano (ok del
  desarrollador) el plan 68 tomó 45000 y el total pasó de 142400 a 187400
  (= `TOTAL_IMPORTE_CONFIG_TEMP`). Destildado verificado: la fila del plan 68 se borró aunque la
  pantalla envió 450175, el plan 46 quedó con `ORDEN_DET_CFG` 1 y `TOTAL_IMPORTE_CONFIG_TEMP` volvió a
  142400.

## 4. Testing

- [x] 4.1 ~~Testing automatizado (Playwright): `modificarcontratos` y `crm_paso2` ya están en
  `playwright/formularios.json`, el smoke genérico los cubre (no hay spec que escribir). Correr
  `npm test -- -g "modificarcontratos"` y `npm test -- -g "crm_paso2"` (toolchain externo, ver
  `playwright/README.md`; nunca `npm install` dentro de `playwright/`). Es smoke: no valida el total.~~
  **Anulada por el desarrollador (2026-11-30): no se corre en este change.**
- [x] 4.2 Testing con Claude in Chrome (o manual del desarrollador): en `100841137-modificarcontratos`
  con `?cod_configuracion=650968` (en DESARROLLO se ve el panel "Planes individuales", la macro
  `CRMMOSPLAN` no está activa), en la columna de ALEJANDRO COSTA tildar un plan que no tenga y
  confirmar: el mensaje, que el checkbox **queda tildado** con su importe y fecha después del refresco
  (`verificarPlanIndividual`) y que `#montocotizacion` sube. Destildarlo y confirmar que el monto
  vuelve al valor anterior. El plan 46 ya asignado (fila del 2026-05-22) tiene que verse tildado al
  abrir.
  Confirmado por el desarrollador 2026-11-30: plan 46 tildado al abrir, plan 68 tildado tras
  agregar y destildado tras quitar. El monto en pantalla no cambia en DESARROLLO (stub
  `JKMT_EVAL_CONFIG_AGREGADO` por `PRJ_FUTURO`); el recálculo se verificó con `JKMT_EVAL_CONFIG` (3.2).
- [x] 4.3 Testing con Claude in Chrome (o manual): en `1002011660-crm_paso2`, en una cotización nueva,
  agregar y quitar un adicional desde el checkbox de la matriz y confirmar que el monto se recalcula
  y el checkbox se comporta como antes del cambio.
  Confirmado 2026-11-30 (solicitud 652367, manual del desarrollador + SELECT): al tildar el plan 68
  quedó con cliente 425226, `ORDEN_DET_CFG` 1, vendedor 1000000, importe 38000 y total 210000 ->
  248000; al destildar se borró la fila y el total volvió a 210000.
- [x] 4.4 Verificación manual: el desarrollador confirma con captura que en Plenitud test
  (plenitud-test y plenitud-test-viejo), tras migrar los cuatro SPs, el modal de planes por
  beneficiario de Modificar contratos (`btnGuardarPlanBenef`) suma el MESHADA del titular al total y
  `GRILLA_PLANES_BENEFICIARIOS` lo muestra con la persona real (incluye revisar que
  `PROC_DELETE_ADIC_IND` de esa base sea la versión que filtra por `ORDEN_DET_CFG` + cliente; si no,
  migrarla junto con este change).
  Confirmado 2026-11-30 en plenitud-test (4 SPs migrados por el desarrollador), solicitud 699210
  (titular MARTINEZ JUAN, Pre-Auditoría): PLAN_MESHADA1 por el modal quedó con cliente 7464430
  (CONFIG_CUOTA_PER_CLI_TEMP), importe 2412, vendedor 4241; total 5800 -> 8212 (pantalla confirmada
  por el desarrollador) y la grilla lo mostró como "MARTINEZ JUAN". Al eliminarlo desde la grilla
  se borró la fila y el total volvió a 5800. plenitud-test-viejo no verificado.

## 5. Revisión 2026-12-07: base Plenitud prod

Las versiones de `PROC_INSERT_ADIC` y `PROC_DELETE_ADIC_IND` de las tasks 2.1 y 2.4 partieron de
DESARROLLO: numeran `ORDEN_DET_CFG` por cliente y no manejan los beneficiarios de
`CONFIG_CUOTA_PER_BENEF_TEMP`, que prod sí maneja. Se rehacen sobre la versión de plenitud-prod
(design, decisiones 2, 7 y 9). Las versiones de la primera implementación ya están en DESARROLLO y en
plenitud-test.

- [x] 5.1 Rollbacks de Plenitud prod: con `firebird-clientes` (`base: "plenitud-prod"`, solo
  `SELECT` sobre `RDB$PROCEDURES` y `RDB$PROCEDURE_PARAMETERS`) armar el DDL vigente, con
  `SET TERM`, de `PROC_INSERT_ADIC`, `PROC_DELETE_ADIC_IND` y `PROC_GET_ADIC_IND` en
  `db-scripts/100841137-modificarcontratos/rollback/dm-ticket-72610-<sp>-plenitud-prod-rollback.sql`.
  Verificación: `HASH(RDB$PROCEDURE_SOURCE)` de prod igual al hash del cuerpo del archivo (CRLF)
  y parámetros iguales.
- [x] 5.2 Rollback en DESARROLLO de las versiones de las tasks 2.1 y 2.4: confirmar que
  `PROC_INSERT_ADIC` y `PROC_DELETE_ADIC_IND` siguen siendo las de `aplicados/` (largo de
  `RDB$PROCEDURE_SOURCE` y texto característico) y guardarlas en
  `rollback/dm-ticket-72610-proc-insert-adic-base-prod-rollback.sql` y
  `rollback/dm-ticket-72610-proc-delete-adic-ind-base-prod-rollback.sql`.
- [x] 5.3 `PROC_INSERT_ADIC` sobre la versión de prod: 5 parámetros + `COD_VENDEDOR INTEGER = NULL`
  (fallback a `CONFIG_CUOTAS_PER_TEMP`), `COD_CLIENTE` del integrante desde
  `CONFIG_CUOTA_PER_CLI_TEMP` por (config, `PORDEN`) con fallback a `PCOD_CLIENTE`, `FECHA` nula ->
  `CURRENT_DATE`, `ORDEN_DET_CFG = MAX` de la configuración + 1. Script:
  `db-scripts/100841137-modificarcontratos/pendientes/dm-ticket-72610-proc-insert-adic-base-prod.sql`.
- [x] 5.4 `PROC_DELETE_ADIC_IND` sobre la versión de prod: resolución del cliente del integrante
  (como la 2.4), lectura del `ORDEN` de la fila a borrar, borrado de beneficiarios por
  (`ORDEN_CONFCLISERVADIC` = `PORDEN`, `ORDEN_CONFCUOPERCLI` = ese `ORDEN`), renumeración con
  `1000000 + n` y arrastre de beneficiarios filtrado por el `ORDEN` de cada fila. Script:
  `db-scripts/100841137-modificarcontratos/pendientes/dm-ticket-72610-proc-delete-adic-ind-base-prod.sql`.
- [x] 5.5 Verificación en DESARROLLO (solo `SELECT` sobre datos generados desde pantalla, o caso
  armado con ok del desarrollador): dos integrantes con un adicional cada uno quedan con
  `ORDEN_DET_CFG` distintos; al quitar uno con beneficiarios se borran solo los suyos; al renumerar,
  los beneficiarios siguen con su adicional y los de otro integrante no cambian.
  **Reemplazada por la 5.6** (decisión del desarrollador, 2026-12-07): la prueba en plenitud-test
  cubrió los tres casos, incluido el de dos integrantes con el mismo cliente plantilla.
- [x] 5.6 Prueba en plenitud-test (el desarrollador migra 5.3 y 5.4; el agente verifica por `SELECT`
  con `firebird-clientes`): en una solicitud pre-auditoría de Modificar contratos, MESHADA con
  beneficiarios al titular y al cónyuge por `btnGuardarPlanBenef`; quitar el del titular desde la
  grilla y confirmar `CONFIG_CUOTA_PER_BENEF_TEMP` (solo se fueron los del titular), los
  `ORDEN_DET_CFG` y que el total de la solicitud se recalcula.
  Verificado 2026-12-07 en plenitud-test, solicitud 699210 (Juan orden 0 y Glenda orden 2 comparten
  el cliente plantilla 7464430; Tomás orden 1, cliente 6615749). Al migrar, `COD_VENDEDOR` quedó
  sin default y el ws `PROC_INSERT_ADIC` (5 parámetros) dio *input parameter mismatch*; se corrigió
  volviendo a correr el script con `DEFAULT NULL` (revisar `RDB$DEFAULT_SOURCE` al pasar a prod).
  Altas: HADA a Tomás, Glenda y Juan quedaron con `ORDEN_DET_CFG` 2, 3 y 4 (MESHADA1 de Juan = 1),
  vendedor 4241; HADA no tiene importe en Plenitud, el total no cambió (8212). Beneficiarios:
  MARCOS (1, 2), PEPE (2, 3), JORGE (0, 4). Quitar MESHADA1 de Juan: Glenda 3 -> 1 y PEPE (2, 1),
  HADA de Juan 4 -> 2 y JORGE (0, 2), Tomás y MARCOS sin cambios, total 8212 -> 5800. Quitar HADA de
  Juan (número 2, igual que Tomás): se borraron el adicional y JORGE; MARCOS (1, 2) siguió, Glenda y
  PEPE sin cambios, total 5800. Sin beneficiarios huérfanos en la 699210.
- [x] 5.7 Prueba de `abm/crm_cotizacion_adicionales` en DESARROLLO (manual o Claude in Chrome): con
  dos integrantes, tildar y destildar planes individuales; los checkboxes quedan marcados y
  desmarcados correctamente con la numeración por solicitud.
  Hecha en plenitud-test (decisión del desarrollador, 2026-12-07), solicitud 727839 (orden 1 cliente
  7462464, orden 2 cliente 7464431). Plan 208 a la persona 1 -> `ORDEN_DET_CFG` 1 y a la persona 2 ->
  2 (antes hubiera sido 1), importe 3100 cada uno, total 11400 (2 x 2600 + 2 x 3100). El formulario
  permite un solo plan individual por integrante, así que los pasos se adaptaron: destildar persona 1,
  volver a tildarla (número 3 esperado; el valor intermedio no se verificó por SELECT), recargar,
  destildar persona 2 y persona 1. Estado final verificado: sin adicionales ni beneficiarios, total
  5200; si el formulario hubiera usado números viejos, alguna fila habría quedado.
- [x] 5.8 Delta spec de `crm_cotizacion_adicionales/planes-individuales-cotizacion` (MODIFIED del
  requirement "Listado de planes individuales asignados por integrante": el escenario de varios
  integrantes pasa a `ORDEN_PLAN` distintos dentro de la solicitud). Se crea como artefacto del
  change antes de archivar.
  Creada 2026-12-07: `specs/crm_cotizacion_adicionales/planes-individuales-cotizacion/spec.md`,
  MODIFIED de "Listado de planes individuales asignados por integrante" (numeración por solicitud)
  y de "Eliminación del plan individual destildado" (`PROC_DELETE_ADIC_IND` ya no queda "sin
  modificar": borra también los beneficiarios del plan, sin tocar los de otros integrantes).
- [x] ~~5.9 Ajustar `playwright/specs/crm_cotizacion_adicionales.spec.js` a la numeración por
  solicitud: los tests 1 y 2 afirman `data-orden-plan` = '1' para la persona 2 de la 651925, que
  después de quitar y volver a tildar su plan (la restauración del propio test) recibe el mayor de
  la configuración + 1. Cambiar esas aserciones por un número presente (`toHaveAttribute(
  'data-orden-plan', /^\d+$/)`) o leer el valor antes de actuar. Correr solo ese spec con
  `npm test -- -g "crm_cotizacion_adicionales"` (toolchain externo, ver `playwright/README.md`; nunca
  `npm install` dentro de `playwright/`) y confirmar que pasa dos veces seguidas en DESARROLLO.~~
  **Anulada por el desarrollador (2026-12-07): no se ajusta el spec de Playwright en este change.**
