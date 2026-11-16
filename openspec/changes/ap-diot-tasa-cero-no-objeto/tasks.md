# Tasks

> Base destino (design.md D1): primero DESARROLLO, por el agente con `firebird-desarrollo` y `change`,
> con ok explícito sobre el grupo de `pendientes/`. Después tepic-prod: los mismos scripts y la
> corrección de `otras-bases/`, que corre el desarrollador a mano. El agente solo valida en tepic-prod
> con `SELECT` por `firebird-clientes`.

## 1. Respaldo y línea base

- [ ] 1.1 Extraer el DDL actual de `PROC_EXPORTAR_DIOT_BORRADOR` y de `PROC_EXPORTAR_DIOT` (`RDB$PROCEDURE_SOURCE` + `RDB$PROCEDURE_PARAMETERS` con tipos) como `CREATE OR ALTER PROCEDURE` completos con `SET TERM`, sin caracteres por encima de U+00FF. Destinos:
  - de DESARROLLO: `db-scripts/exportar_diot/rollback/01-proc_exportar_diot_borrador_tasa0-rollback.sql` y `rollback/02-proc_exportar_diot_tasa0_no_objeto-rollback.sql`;
  - de tepic-prod: `rollback/tepic-prod-01-...` y `rollback/tepic-prod-02-...`.

  Verificar 2 entradas / 34 salidas en el borrador y 3 entradas / 54 salidas en la DIOT. Confirmar que el cuerpo de DESARROLLO coincide con `aplicados/20261113-01-*` y `20261113-02-*`, que son la base de los scripts nuevos. Si difiere, avisar antes de seguir.
- [ ] 1.2 Guardar en el scratchpad (no versionada) la línea base de tepic-prod: `SELECT * FROM PROC_EXPORTAR_DIOT(10, 2026, 1)` y `(11, 2026, 1)` completos, antes de cualquier cambio.

## 2. DESARROLLO

- [ ] 2.1 Aplicar en DESARROLLO `db-scripts/exportar_diot/pendientes/01-proc_exportar_diot_borrador_tasa0.sql`. Verificar en `RDB$PROCEDURE_PARAMETERS` 36 salidas: las 34 anteriores sin cambios, más `IMPORTE_TASA_0` e `IMPORTE_NO_GRAVADO` `NUMERIC(18,3)` (escenario "Firma del borrador"). Registrar en `aplicados/AAAAMMDD-01-proc_exportar_diot_borrador_tasa0.sql` (`Base: desarrollo`).
- [ ] 2.2 Aplicar en DESARROLLO `db-scripts/exportar_diot/pendientes/02-proc_exportar_diot_tasa0_no_objeto.sql`, después de 2.1. Verificar que la firma sigue con 3 entradas / 54 salidas (escenario "Firma de la DIOT sin cambios") y que `SELECT * FROM PROC_EXPORTAR_DIOT(10, 2026, 1)` corre sin error. Registrar en `aplicados/AAAAMMDD-02-proc_exportar_diot_tasa0_no_objeto.sql` (`Base: desarrollo`).

## 3. tepic-prod (a mano, validación por el agente)

- [ ] 3.1 El desarrollador corre el paso 1 (conteo previo) de `db-scripts/exportar_diot/otras-bases/tepic-prod-correccion-tasa0-oct-nov-2026.sql`. Comparar con lo esperado al 2026-11-16:
  - octubre: 80 renglones de CAFE-0899 (27,933) y 7 de CAFE-0909 (44,460);
  - noviembre: 31 de CAFE-0899 (11,533) y 3 de CAFE-0909 (20,520).

  Si hay artículos nuevos con alícuota 102, confirmarlos con el desarrollador antes de seguir.
- [ ] 3.2 El desarrollador corre los pasos 2 y 3 del mismo script, revisa la verificación y hace `COMMIT`. Después, el agente confirma por `firebird-clientes` los escenarios "Corrección de un renglón" y "Cabecera consistente":
  - 3a da tantas filas como el conteo de 3.1;
  - 3b no devuelve filas;
  - 3c muestra 0-0000-05816242 y 0-0000-00009399 con `NETO` y alícuota 102, y 0-0000-00009456 con CAFE-0909 en `NETO` y CAFE-0910 en `EXENTO`.

  Volver a correr el paso 1: debe dar 0 renglones (escenario "Reejecución").
- [ ] 3.3 El desarrollador corre a mano en tepic-prod los scripts 01 y 02 desde `aplicados/`, en ese orden, y lo confirma (esa corrida no mueve archivos). El agente verifica las firmas como en 2.1 y 2.2.
- [ ] 3.4 Validar el borrador con `PROC_EXPORTAR_DIOT_BORRADOR(10, 2026)` y `(11, 2026)`:
  - 0-0000-05816242: `IMPORTE_TASA_0` = 738;
  - 0-0000-00009399: `IMPORTE_TASA_0` = 8550;
  - A-0000-00000480: `IMPORTE_NO_GRAVADO` = 25000 e `IMPORTE_TASA_0` = 0;
  - en noviembre, 0-0000-00009456: CAFE-0909 con `IMPORTE_TASA_0` = 8550 y CAFE-0910 con `IMPORTE_TASA_0` = 0;
  - los renglones de comisión: 0 en las dos columnas.

  Escenarios "Renglón con alícuota 102", "Renglón exento sin alícuota", "Donativo no objeto" y "Renglón de comisión bancaria".
- [ ] 3.5 Validar la DIOT con `PROC_EXPORTAR_DIOT(10, 2026, 1)` y `(11, 2026, 1)` contra la línea base (1.2):
  - 'FAN900512SD5': `NO_OBJETO_IVA_NACIONAL` = 25000, `P_COL_50` = 0 y `P_COL_51` = 0;
  - 'ENA831219N64' y 'VABV720402QI5': `P_COL_50` + `P_COL_51` + `NO_OBJETO_IVA_NACIONAL` = `P_COL_50` de la línea base (±1);
  - en noviembre, los 8550 de 9456 en `P_COL_51` y los 370 en `P_COL_50`;
  - el resto de las columnas de todos los proveedores, igual que la línea base.

  Escenarios "Proveedor con tasa 0%", "Proveedor no objeto", "Comprobante mixto tasa 0% y exento" y "Renglón con IVA y no gravado".

## Testing

- **Testing automatizado (Playwright)**: no aplica. El change no toca ningún formulario de
  `playwright/formularios.json`: son dos SP y un script de datos, consumidos por el webservice
  `PROC_EXPORTAR_DIOT` sin formulario linkeado en este repo.
- **Verificación manual**: las tasks 3.1 a 3.5, sobre datos reales de tepic-prod. El desarrollador
  confirma la corrida de los scripts a mano, y el agente compara los valores con `SELECT`.

## Workflow follow-up

- Avisar en el ticket que los artículos tasa 0% tienen que tener asignada la alícuota 102 para salir
  en la columna 51; los que no la tengan siguen como exentos. Mencionar también que el 0-0000-00009456
  sale en la DIOT de noviembre (se pagó el 05/11).
- Si hay que deshacer en tepic-prod: los SP desde `rollback/tepic-prod-02-*` y `01-*`, en ese orden,
  y después `otras-bases/tepic-prod-correccion-tasa0-oct-nov-2026-reversion.sql`.
- Al archivar, adoptar y subir como migración los DDL que el change aplicó en DESARROLLO.
