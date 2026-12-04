## 1. Respaldo (antes de cualquier cambio de BD)

- [x] 1.1 Confirmar que `db-scripts/100841137-modificarcontratos/rollback/dm-ticket-72610-proc-sync-plan-categoria-rollback.sql`
  sigue siendo la versión vigente de `PROC_SYNC_PRE_CONFIG_CUOTAS` en DESARROLLO: volver a extraerla
  con `extract_ddl` (jk3-DESARROLLO) y compararla con el archivo. Si cambió, regenerar el respaldo y
  rehacer el script de la task 2.1 sobre la versión nueva. Verificación: comparación sin diferencias
  en el cuerpo del SP.
  Verificado 2026-12-03: `RDB$PROCEDURE_SOURCE` mide 9926 caracteres y 9926 bytes, igual que el
  cuerpo del respaldo con saltos CRLF; `DB_AUDITORIA_CAMBIOS` no tiene filas para el SP, y la fuente
  conserva los comentarios originales y no contiene `COD_PLAN_INTEGRANTE`.

- [x] 1.2 Respaldo del script de la task 2.2: `db-scripts/100841137-modificarcontratos/rollback/
  dm-ticket-72610-proc-sync-plan-pre-config-cliente-rollback.sql` es la versión aplicada en la 2.1
  (`aplicados/20261203-dm-ticket-72610-proc-sync-plan-categoria.sql`). Antes de aplicar, confirmar
  que `PROC_SYNC_PRE_CONFIG_CUOTAS` en DESARROLLO sigue siendo esa versión. Verificación: largo de
  `RDB$PROCEDURE_SOURCE` igual al cuerpo del respaldo y la fuente contiene `COD_PLAN_INTEGRANTE` sin
  `UPDATE PRE_CONFIG_CLIENTE`.

## 2. Base de datos (DESARROLLO)

- [x] 2.1 `PROC_SYNC_PRE_CONFIG_CUOTAS` (misma firma): el integrante nuevo se inserta en
  `CONFIG_CUOTA_PER_CLI_TEMP` con un plan de su `COD_CATEGORIA_AFILIADO` en
  `PLAN_SERV_SOC_CAT_AFILIADO` (primero los vigentes según `PLAN_SERVICIOS_SOCIALES`, si no uno
  vencido, desempate por `COD_PLAN_SERVICIO_SOCIAL`) y, si la categoría no tiene, con el plan por
  defecto; el plan por defecto se toma con `ORDER BY ORDEN`. Script:
  `db-scripts/100841137-modificarcontratos/pendientes/dm-ticket-72610-proc-sync-plan-categoria.sql`.
  Verificación: el SP compila y `RDB$PROCEDURE_SOURCE` contiene `PLAN_SERV_SOC_CAT_AFILIADO` y
  `COD_PLAN_INTEGRANTE` (consulta por `query_database` de jk3, ver memoria del filtro de firebird).
- [x] 2.2 `PROC_SYNC_PRE_CONFIG_CUOTAS` (misma firma): después del `INSERT` del integrante nuevo en
  `CONFIG_CUOTA_PER_CLI_TEMP`, `UPDATE PRE_CONFIG_CLIENTE SET COD_PLAN_SERVICIO =
  :COD_PLAN_INTEGRANTE` para ese `COD_CONFIGURACION` y `ORDEN`, solo si `COD_PLAN_SERVICIO IS NULL`.
  Script: `db-scripts/100841137-modificarcontratos/pendientes/dm-ticket-72610-proc-sync-plan-pre-config-cliente.sql`.
  Verificación: el SP compila y `RDB$PROCEDURE_SOURCE` contiene `UPDATE PRE_CONFIG_CLIENTE` y
  `COD_PLAN_INTEGRANTE` (consulta por `query_database` de jk3).

## 3. Verificación de datos en plenitud-test (solo SELECT)

Decisión del desarrollador (2026-12-03): las pruebas previstas en DESARROLLO (categoría 45 con plan
26 vencido y `JKMT_EVAL_CONFIG` corrido a mano, porque ahí `jkmtEvalConfigAgregado` es un stub) se
reemplazan por pruebas en plenitud-test, con los planes reales del cliente y la recotización real
del formulario. El desarrollador migra el SP; el agente verifica por `SELECT` con `firebird-clientes`.

- [x] 3.1 Mascota agregada: en la 727803, la fila nueva de la mascota PLENIPET (orden 5) en
  `CONFIG_CUOTA_PER_CLI_TEMP` tiene `COD_PLAN_SERVICIO` 201, y las filas que ya existían (órdenes 1, 2
  y 4) no cambiaron de plan ni de importe. Verificado 2026-12-03.
  El escenario "un plan vigente y otro vencido" se verificó en la propuesta con un `SELECT`
  equivalente al del SP (ninguna categoría tiene hoy dos planes).
- [x] 3.2 Recotización: la mascota agregada quedó con importe 17000 (el de 2077 PLENIPET dados de alta
  con plan 201 en plenitud-test) y el total de la solicitud pasó de 26548 a 43548. Verificado
  2026-12-03.

## 4. Testing

- [x] 4.1 ~~Testing automatizado (Playwright) de `modificarcontratos`, `crm_paso2` y
  `crm_cotizar_ss`~~. Anulada por el desarrollador el 2026-12-03: el smoke falla al abrir los tres
  formularios en DESARROLLO por causas del entorno (errores de `ES_ADMIN` y
  `COD_VENDEDOR_POR_DEFECTO` con el usuario de prueba en `modificarcontratos`; ningún control
  reconocido en `crm_paso2` y `crm_cotizar_ss`), ajenas al SP, y no valida plan ni total.
- [x] 4.2 Prueba manual en plenitud-test (con la versión de la 2.2): en `abm/modificarcontratos`,
  en una solicitud pre-auditoría, agregar con `btnGuardar` una persona (hijo o cónyuge). Confirmar por
  `SELECT` que su fila en `CONFIG_CUOTA_PER_CLI_TEMP` y en `PRE_CONFIG_CLIENTE` tiene el plan del
  integrante de `ORDEN` más bajo, que las demás filas no cambiaron, y que al darla de baja se borra
  de `CONFIG_CUOTA_PER_CLI_TEMP`. Se puede hacer junto con la 4.5.
  Verificado 2026-12-03 en la 727803: el hijo agregado (orden 7) quedó con plan 100 (el del titular)
  en `CONFIG_CUOTA_PER_CLI_TEMP` y en `PRE_CONFIG_CLIENTE`, importe 5400, y los órdenes 1, 2, 4 y 5 no
  cambiaron. La baja se probó con una mascota agregada en la misma prueba (orden 6, cliente nuevo):
  su fila se borró de `CONFIG_CUOTA_PER_CLI_TEMP` y el total bajó sus 2800. La lógica de bajas no
  cambia con este change.
- [x] 4.3 Venta inicial sin cambios: en plenitud-test, la solicitud 727805 (cargada el 2026-12-03,
  con el SP nuevo) tiene la mascota PLENIPET con plan 201 e importe 17000, el titular con plan 80 e
  importe 2600, y total 19600. Verificado 2026-12-03 (reemplaza la prueba de `crm_paso2` en
  DESARROLLO).
- [x] 4.4 Verificación manual: el desarrollador migra el SP a plenitud-test y confirma (con captura)
  que, en una solicitud pre-auditoría de Modificar contratos (como la 727803 del cliente), una
  mascota PLENIPET agregada queda con plan 201 en `CONFIG_CUOTA_PER_CLI_TEMP`, con el importe de
  PLENIPET y no el de un humano, y que el total de la solicitud lo refleja.
  Verificado 2026-12-03 en plenitud-test (por SELECT, falta la captura): en la 727803 la mascota
  agregada (orden 5) quedó con plan 201 e importe 17000 (el de 2077 PLENIPET dados de alta con plan
  201) y el total pasó de 26548 a 43548; en la 727805 (alta) la mascota sigue con 201 y 17000.
  Confirmado por el desarrollador en pantalla el 2026-12-03: la mascota se ve con 17000 y el total
  43548; su columna de plan principal sale vacía porque se agregó antes de la versión de la 2.2.
- [x] 4.5 Verificación manual con la versión de la 2.2: el desarrollador la migra a plenitud-test y,
  en una solicitud pre-auditoría de Modificar contratos, agrega una mascota PLENIPET y una persona.
  Confirmar que `GRILLABENEFICIARIOS` muestra el plan de ambos después del refresco (PLENIPET y el
  del titular), que `PRE_CONFIG_CLIENTE.COD_PLAN_SERVICIO` quedó con 201 y con el plan del titular, y
  que los integrantes que ya estaban no cambiaron (por SELECT en plenitud-test).
  Verificado 2026-12-03 en la 727803: la mascota PLENIPET agregada (orden 8) quedó con plan 201 en
  `CONFIG_CUOTA_PER_CLI_TEMP` y en `PRE_CONFIG_CLIENTE`, importe 17000, y el desarrollador la ve como
  PLENIPET en la grilla; el hijo (orden 7) se ve con el plan del titular. Total: 43548 -> 51748
  (mascota 532 + hijo) -> 65948 (baja de la 532, alta de la PLENIPET). Una mascota agregada con la
  categoría 532 MASCOTA (sin plan asignado) toma el plan del titular, como prevé la spec.
