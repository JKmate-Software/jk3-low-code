# Tasks

> Base destino (design.md D1, revisado el 2026-11-13): primero DESARROLLO, por el agente con
> `firebird-desarrollo` y `change`, con ok explícito sobre el grupo. Después, la base local `tepic`
> para validar con datos: los mismos scripts, que corre el desarrollador a mano. Nada de este change se
> ejecuta en tepic-test ni en tepic-prod.

## 1. Respaldo y línea base

- [x] 1.1 Extraer el DDL actual de `PROC_EXPORTAR_DIOT_BORRADOR` y de `PROC_EXPORTAR_DIOT` (`RDB$PROCEDURE_SOURCE` + `RDB$PROCEDURE_PARAMETERS` con tipos) como `CREATE OR ALTER PROCEDURE` completos con `SET TERM`, sin caracteres por encima de U+00FF: de DESARROLLO a `db-scripts/exportar_diot/rollback/01-proc_exportar_diot_borrador_comisiones-rollback.sql` y `rollback/02-proc_exportar_diot_cod_proveedor-rollback.sql`, y de tepic a `rollback/tepic-01-...` y `rollback/tepic-02-...`. Verificar 2 entradas / 33 salidas en el borrador y 3 entradas / 54 salidas en la DIOT, con el cuerpo idéntico al actual.
- [x] 1.2 Guardar en el scratchpad (no versionada) la línea base de tepic: el resultado de `SELECT * FROM PROC_EXPORTAR_DIOT(9, 2026, 0.7525)` y, del borrador de septiembre, la cantidad de renglones y la suma de `IMPORTE_IVA`, antes de cualquier cambio. Verificar que el borrador no tiene renglones con `COD_COMPROBANTE_PROVEEDOR` nulo.

## 2. DESARROLLO

- [x] 2.0 Aplicar en DESARROLLO `db-scripts/exportar_diot/pendientes/00-entidades_cod_proveedor.sql` (DESARROLLO no tenía `ENTIDADES.COD_PROVEEDOR`; tepic sí, así que allá no se corre). Verificar la columna (`T_CLAVE_UNICA`, nula) y `FK_ENTIDADES_PROV` a `PROVEEDORES` con `ON UPDATE CASCADE`. Registrar en `aplicados/AAAAMMDD-00-entidades_cod_proveedor.sql` (`Base: desarrollo`).
- [x] 2.1 Aplicar en DESARROLLO `db-scripts/exportar_diot/pendientes/01-proc_exportar_diot_borrador_comisiones.sql` (después de 2.0). Verificar en `RDB$PROCEDURE_PARAMETERS` que hay 34 salidas, la última `COD_PROVEEDOR` INTEGER y las 33 primeras sin cambios. Registrar en `aplicados/AAAAMMDD-01-proc_exportar_diot_borrador_comisiones.sql` (`Base: desarrollo`).
- [x] 2.2 Aplicar en DESARROLLO `db-scripts/exportar_diot/pendientes/02-proc_exportar_diot_cod_proveedor.sql` (después de 2.1, D7). Verificar que la firma no cambió (3 entradas / 54 salidas) y que `SELECT * FROM PROC_EXPORTAR_DIOT(9, 2026, 0.7525)` y `SELECT * FROM PROC_EXPORTAR_DIOT_BORRADOR(9, 2026)` corren sin error. Registrar en `aplicados/AAAAMMDD-02-proc_exportar_diot_cod_proveedor.sql` (`Base: desarrollo`).

## 3. Validación con datos en tepic local

- [x] 3.1 El desarrollador corre a mano en tepic los scripts 01 y 02 de `aplicados/` (el 00 no: tepic ya tiene la columna), primero el 01 y después el 02, y lo confirma (la corrida no mueve archivos). Verificar las firmas como en 2.1 y 2.2.
- [x] 3.2 Sin datos de prueba (bancos sin proveedor), verificar que `PROC_EXPORTAR_DIOT_BORRADOR(9, 2026)` devuelve los mismos renglones que la línea base (1.2), con `COD_PROVEEDOR` = el de su comprobante. Escenarios "Banco sin proveedor" y "Renglón de factura".
- [x] 3.3 Aplicar `db-scripts/exportar_diot/datos-prueba/diot_comisiones_bancos_proveedor.sql` en tepic local (descartable, sin pasar por `aplicados/`). Verificar con un `SELECT` que las entidades 1101231, 1101232 y 5005539 tienen `COD_PROVEEDOR` = 11274 y la cuenta 14523 tiene `COD_BANCO` = 5005539.
- [x] 3.4 Validar los renglones de comisión con `PROC_EXPORTAR_DIOT_BORRADOR(9, 2026)`:
  - Con `COD_COMPROBANTE_PROVEEDOR` nulo hay 32 renglones y su `IMPORTE_IVA` suma 12381.01.
  - Cada uno tiene `IMPORTE_BASE` = debe de la cuenta 14413, `TOTAL_FACTURA` = base + IVA, `TIPO_IVA` = 'IVA NO IDENTIFICADO ACREDITABLE', `RFC` = 'BSM970519DU8' y `COD_PROVEEDOR` = 11274.
  - Repetir con octubre (`(10, 2026)`): C-0009-00000596 da base 3737.99, IVA 598.07 y total 4336.06; C-0009-00000656 sale con `IMPORTE_PAGADO` = 580 (no se pudo en tepic local: la copia es del 13/10; queda para tepic-prod, ver Workflow follow-up).
- [x] 3.5 Validar el banco en la DIOT con `PROC_EXPORTAR_DIOT(9, 2026, 1)` y `(9, 2026, 0.7525)`. El renglón de RFC 'BSM970519DU8' debe cumplir:
  - `P_COL_23` + `P_COL_36` = ROUND(suma del IVA no identificado de 11274 en el borrador, 2), comisiones incluidas.
  - Con factor 1, `P_COL_36` = 0.
  - El resto de los proveedores dan igual que en la línea base (1.2), salvo el proveedor 10575, que es vendedor y ahora entra (D1, codScript 8).
- [x] 3.6 Revertir los datos de prueba con el inverso del encabezado de `datos-prueba/diot_comisiones_bancos_proveedor.sql`. Verificar que `PROC_EXPORTAR_DIOT(9, 2026, 0.7525)` vuelve a dar la línea base (1.2) renglón por renglón, salvo el proveedor 10575 (escenario "Facturas sin cambios").

## Testing

- **Testing automatizado (Playwright)**: no aplica. El change no toca ningún formulario de
  `playwright/formularios.json`: son dos SP y un webservice sin formulario linkeado.
- **Verificación manual**: las tasks 3.2, 3.4, 3.5 y 3.6. El desarrollador confirma los valores
  comparados (captura o descripción explícita de lo visto).

## Workflow follow-up

- Pedirle a Tepic que cargue el proveedor de cada banco en `ENTIDADES` (Banorte 13673, Santander 11274,
  BBVA 13674). La cuenta 14523 BANORTE INVERSION ya está en tepic-prod como 'Bancos' con banco 5005539
  (verificado el 2026-11-13).
- Coordinar el pase a tepic-prod (los dos scripts de este change, más el change
  `ap-diot-factor-iva-no-identificado` y el codScript 8 si todavía no pasaron). Ahí validar octubre
  contra `workspace/IVA DE COMISIONES BANCARIAS.xlsx`: 31 movimientos, $10,538.37.
- Al archivar, adoptar y subir como migración los DDL que el change aplicó en DESARROLLO (design.md D1).
