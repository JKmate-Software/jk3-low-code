# Tasks

## 1. Respaldo del estado actual (DESARROLLO)

- [x] 1.1 Confirmar que `db-scripts/pagos_pasivos_financieros/rollback/PROC_LLENAR_SEMI_PAGOS_PAS_JK3-rollback.sql` y `db-scripts/pagoserviciosfinancieros/rollback/PROC_LLENAR_SEMI_PAGOS_PASIVO-rollback.sql` coinciden con el cuerpo vigente en DESARROLLO (`RDB$PROCEDURE_SOURCE` por `firebird-desarrollo`) justo antes de aplicar. Si alguno cambió, re-extraerlo. Verificación: comparación sin diferencias de lógica.
- [x] 1.2 Comprobar si la base destino tiene `PRV_GET_SALDOS_PASIVOS_CORTE` (al 2026-11-22 no está en JARDINESTEPICDEV ni en plenitud-prod). Si existe, comparar su cuerpo con `db-scripts/consulta_saldos_pasivos/rollback/PRV_GET_SALDOS_PASIVOS_CORTE-rollback.sql` y re-extraerlo si difiere. Si no existe, la task 2.4 queda pendiente para la base que tenga la consulta y se informa al desarrollador. Verificación: resultado anotado en esta task.
  - 2026-11-23: no existen `PRV_GET_SALDOS_PASIVOS_CORTE` ni `PROC_LIST_SALDOS_PASIVOS_CORTE` en JARDINESTEPICDEV. Decisión del desarrollador: traer la consulta desde este repo (2.4 crea el privado con el neteo, 2.5 el público).

## 2. Scripts de BD (DESARROLLO, en este orden)

- [x] 2.1 Crear `PRV_GET_NETEO_PASIVO_MOV` con `db-scripts/pagos_pasivos_financieros/pendientes/PRV_GET_NETEO_PASIVO_MOV.sql`. Verificación: `EXECUTE PROCEDURE PRV_GET_NETEO_PASIVO_MOV(<mov>, <cuenta>, <item>)` sobre un renglón con debe y haber iguales devuelve el haber, y sobre un renglón sin débitos devuelve 0.
  - 2026-11-23: aplicado por el agente con firebird-desarrollo en JARDINESTEPICDEV (db-scripts/pagos_pasivos_financieros/aplicados/20261123-PRV_GET_NETEO_PASIVO_MOV.sql); BLR valido. JARDINESTEPICDEV no tiene cuentas con GENERA_PAGO_PASIVO = 1: la verificacion con datos queda para el grupo 3.
- [x] 2.2 Aplicar `db-scripts/pagos_pasivos_financieros/pendientes/PROC_LLENAR_SEMI_PAGOS_PAS_JK3.sql`. Verificación: con una cuenta pasiva de DESARROLLO, `SELECT * FROM PROC_LLENAR_SEMI_PAGOS_PAS_JK3(NULL, NULL, NULL, <cuenta>)` devuelve `RESULTADO = 1` y en `SEMI_PAGOS_CUENTAS_PASIVOS` del `FILTRO` no hay movimientos con `COD_MOVIMIENTO_REVERTIDO` no nulo ni filas con `MONTO_PASIVO <= 0`.
  - 2026-11-23: aplicado por el agente con firebird-desarrollo en JARDINESTEPICDEV (db-scripts/pagos_pasivos_financieros/aplicados/20261123-PROC_LLENAR_SEMI_PAGOS_PAS_JK3.sql); BLR valido. JARDINESTEPICDEV no tiene cuentas con GENERA_PAGO_PASIVO = 1: la verificacion con datos queda para el grupo 3 (smoke: PROC_LLENAR_SEMI_PAGOS_PAS_JK3(NULL, NULL, NULL, 13718) devuelve RESULTADO = 1 y 0 filas).
- [x] 2.3 Aplicar `db-scripts/pagoserviciosfinancieros/pendientes/PROC_LLENAR_SEMI_PAGOS_PASIVO.sql`. Verificación: `SELECT COUNT(*), SUM(MONTO_PASIVO) FROM PROC_LLENAR_SEMI_PAGOS_PASIVO WHERE COD_CUENTA = <cuenta>` da el mismo total que el SP del punto 2.2 para esa cuenta.
  - 2026-11-23: aplicado por el agente con firebird-desarrollo en JARDINESTEPICDEV (db-scripts/pagoserviciosfinancieros/aplicados/20261123-PROC_LLENAR_SEMI_PAGOS_PASIVO.sql); BLR valido. JARDINESTEPICDEV no tiene cuentas con GENERA_PAGO_PASIVO = 1: la verificacion con datos queda para el grupo 3.
- [x] 2.4 Aplicar `db-scripts/consulta_saldos_pasivos/pendientes/PRV_GET_SALDOS_PASIVOS_CORTE.sql` (en JARDINESTEPICDEV lo crea). Verificación, después de la 2.5: `SELECT SUM(SALDO_CORTE) FROM PROC_LIST_SALDOS_PASIVOS_CORTE(NULL, NULL, CURRENT_DATE, NULL, <cuenta>)` da el mismo total que `MONTO_PASIVO` del punto 2.2 para esa cuenta (escenario "Corte en la fecha del día").
  - 2026-11-23: aplicado por el agente con firebird-desarrollo (db-scripts/consulta_saldos_pasivos/aplicados/20261123-PRV_GET_SALDOS_PASIVOS_CORTE.sql). Con los datos de prueba, Saldo al = hoy suma 950, igual que MONTO_PASIVO de 2.2/2.3.
- [x] 2.5 Crear `PROC_LIST_SALDOS_PASIVOS_CORTE` con `db-scripts/consulta_saldos_pasivos/pendientes/PROC_LIST_SALDOS_PASIVOS_CORTE.sql` (copia sin cambios de `aplicados/20261019-02-proc-list-saldos-pasivos-corte.sql`). Verificación: `SELECT * FROM PROC_LIST_SALDOS_PASIVOS_CORTE(NULL, NULL, NULL, NULL, NULL)` devuelve `RESULTADO = 0` con el mensaje de fecha de corte faltante.
  - 2026-11-23: aplicado por el agente con firebird-desarrollo (db-scripts/consulta_saldos_pasivos/aplicados/20261123-PROC_LIST_SALDOS_PASIVOS_CORTE.sql). Sin fecha de corte devuelve RESULTADO = 0 y 'Falta ingresar la fecha de corte (Saldo al)'.

## 3. Verificación funcional

- [x] 3.1 Cargar en DESARROLLO `db-scripts/pagos_pasivos_financieros/datos-prueba/pasivos-neteo-revertidos.sql` (cuenta ZZPRUEBAPAS con los casos de Plenitud: retención por ITEM, débito de otro tercero, debe = haber en la misma fila, revertido, retención con pago parcial y sobrepago). Verificación: `PROC_LLENAR_SEMI_PAGOS_PAS_JK3` y `PROC_LLENAR_SEMI_PAGOS_PASIVO` devuelven para ZZPRUEBAPAS sólo A-P1 (haber 300) 250, A-P2 200 y D-P2 500, total 950 (escenarios "Débito mayor que el primer renglón al haber", "Débito de otro tercero", "Renglón con debe y haber iguales", "Renglón neteado y además pagado"); `PROC_LIST_SALDOS_PASIVOS_CORTE` con Saldo al = hoy suma 950 y con Saldo al = hoy - 20 suma 1350.
  - 2026-11-23: datos cargados en JARDINESTEPICDEV (primera corrida rechazada por CK_CUENTAS_FONDOS2: la cuenta imputable exige COD_CUENTA_CONTABLE; corregido en el script). PROC_LLENAR_SEMI_PAGOS_PAS_JK3 y PROC_LLENAR_SEMI_PAGOS_PASIVO: A-P1 (haber 300) 250, A-P2 200, D-P2 500 = 950. PRV_GET_NETEO_PASIVO_MOV por renglon: A-P1 100 -> 100, A-P1 300 -> 50, A-P2 -> 0, A-P3 -> 70, D -> 100, F -> 50. PROC_LIST_SALDOS_PASIVOS_CORTE: hoy 950 (D: original 900, pagado 400), hoy-20 1350 (D: pagado 0).
- [x] 3.2 Revertido: el movimiento B del fixture está revertido por C (`COD_MOVIMIENTO_REVERTIDO`), igual que 1394437/1658832 en Plenitud. Verificación: ni B ni C aparecen en los tres SPs (escenario "Movimiento varios revertido").
  - 2026-11-23: B (revertido) y C (reversion) no aparecen en ninguno de los tres SPs.
- [x] 3.3 Verificación manual en `abm/pagos_pasivos_financieros` (`BTN_CARGA`), `abm/pagoserviciosfinancieros` (`btnCargarDatos`) y, si se aplicó la 2.4, `abm/consulta_saldos_pasivos` (`BTN_BUSCAR` con "Saldo al" de hoy): la grilla carga sin error y muestra los importes netos del caso 3.1 (en la consulta, Monto original 250 para el `ITEM` de 300). El desarrollador lo confirma, con captura si se puede.
  - 2026-11-23: `abm/pagos_pasivos_financieros` confirmado por el desarrollador con captura. Para ZZPRUEBAPAS, la grilla carga sin error y muestra A-P2 200, D-P2 500 y A-P1 250 (Total 950, Cant Debe 3). `abm/pagoserviciosfinancieros` también confirmado con captura: "Cargar datos" para ZZPRUEBAPAS muestra A-P1 250, A-P2 200 y D-P2 500. `abm/consulta_saldos_pasivos` no está en esta instancia: sus SPs quedaron verificados en la 3.1.

## 4. Documentación

- [x] 4.1 Redactar en `docs/explorations/plenitud-dividendos-23600501-pasivos-vs-balance.md` el análisis de la cuenta 23600501: las tres causas, la conciliación y los dos datos a corregir (Pago 1302205 sin aplicar, Pago 1092757 aplicado al pasivo 1091959 ya neteado). Verificación: el archivo existe y sus importes cierran contra 122.850.382,67.

## Testing automatizado (Playwright)

No aplica: el cambio es sólo de stored procedures, sin cambios de estructura de formulario. Si los formularios están en `playwright/formularios.json`, el smoke genérico los cubre (`npm test -- -g "pagos_pasivos_financieros"`, `npm test -- -g "pagoserviciosfinancieros"`).

## Workflow follow-up

- Archivar con `jkmate-archive`, subir los objetos aplicados al repositorio de migraciones y aplicarlos en Plenitud desde ClienteFlutterMigraciones. Con el cambio aplicado, la cuenta 13718 debería dar 124.249.168,67 (balance + 341.712 + 1.057.074) hasta que se corrijan los dos datos.
