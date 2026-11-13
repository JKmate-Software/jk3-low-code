# Tasks

> Base destino de todo el change: `tepic` local (`firebird-clientes`, `base: "tepic"`), por excepción
> (design.md D1). Nada de este change se ejecuta en DESARROLLO, tepic-test ni tepic-prod.

## 1. Respaldo y línea base

- [ ] 1.1 Extraer de tepic el DDL actual de `PROC_EXPORTAR_DIOT_BORRADOR` y de `PROC_EXPORTAR_DIOT` (`RDB$PROCEDURE_SOURCE` + `RDB$PROCEDURE_PARAMETERS` con tipos, por `firebird-clientes`) a `db-scripts/exportar_diot/rollback/01-proc_exportar_diot_borrador_comisiones-rollback.sql` y `rollback/02-proc_exportar_diot_cod_proveedor-rollback.sql`, como `CREATE OR ALTER PROCEDURE` completos con `SET TERM`, sin caracteres por encima de U+00FF. Verificar 2 entradas / 33 salidas en el borrador y 3 entradas / 54 salidas en la DIOT, con el cuerpo idéntico al actual.
- [ ] 1.2 Guardar la línea base en el scratchpad (no versionada): el resultado de `SELECT * FROM PROC_EXPORTAR_DIOT(9, 2026, 0.7525)` y, del borrador de septiembre, la cantidad de renglones y la suma de `IMPORTE_IVA`, antes de cualquier cambio. Verificar que el borrador no tiene renglones con `COD_COMPROBANTE_PROVEEDOR` nulo.

## 2. Borrador DIOT con comisiones bancarias

- [ ] 2.1 Aplicar en tepic `db-scripts/exportar_diot/pendientes/01-proc_exportar_diot_borrador_comisiones.sql`, según D1: a mano, o por el agente con `firebird-clientes` con ok explícito sobre el script. Verificar en `RDB$PROCEDURE_PARAMETERS` que hay 34 salidas, la última `COD_PROVEEDOR` INTEGER y las 33 primeras sin cambios. Mover el script a `aplicados/AAAAMMDD-01-proc_exportar_diot_borrador_comisiones.sql` con encabezado `Base: tepic`.
- [ ] 2.2 Sin datos de prueba (bancos sin proveedor), verificar que `PROC_EXPORTAR_DIOT_BORRADOR(9, 2026)` devuelve los mismos renglones que la línea base (1.2), con `COD_PROVEEDOR` = el de su comprobante. Escenarios "Banco sin proveedor" y "Renglón de factura".
- [ ] 2.3 Aplicar `db-scripts/exportar_diot/datos-prueba/diot_comisiones_bancos_proveedor.sql` en tepic local (descartable, sin pasar por `aplicados/`). Verificar con un `SELECT` que las entidades 1101231, 1101232 y 5005539 tienen `COD_PROVEEDOR` = 11274 y la cuenta 14523 tiene `COD_BANCO` = 5005539.
- [ ] 2.4 Validar los renglones de comisión con `PROC_EXPORTAR_DIOT_BORRADOR(9, 2026)`:
  - Con `COD_COMPROBANTE_PROVEEDOR` nulo hay 32 renglones y su `IMPORTE_IVA` suma 12381.01.
  - Cada uno tiene `IMPORTE_BASE` = debe de la cuenta 14413, `TOTAL_FACTURA` = base + IVA, `TIPO_IVA` = 'IVA NO IDENTIFICADO ACREDITABLE', `RFC` = 'BSM970519DU8' y `COD_PROVEEDOR` = 11274.
  - Repetir con octubre (`(10, 2026)`): C-0009-00000596 da base 3737.99, IVA 598.07 y total 4336.06; C-0009-00000656 sale con `IMPORTE_PAGADO` = 580.

## 3. DIOT final

- [ ] 3.1 Aplicar en tepic `db-scripts/exportar_diot/pendientes/02-proc_exportar_diot_cod_proveedor.sql` (después de 2.1, D7), con el mismo criterio de 2.1. Verificar que la firma no cambió (3 entradas / 54 salidas) y mover el script a `aplicados/AAAAMMDD-02-proc_exportar_diot_cod_proveedor.sql` con encabezado `Base: tepic`.
- [ ] 3.2 Validar el banco en la DIOT con `PROC_EXPORTAR_DIOT(9, 2026, 1)` y `(9, 2026, 0.7525)`. El renglón de RFC 'BSM970519DU8' debe cumplir:
  - `P_COL_23` + `P_COL_36` = ROUND(suma del IVA no identificado de 11274 en el borrador, 2), comisiones incluidas.
  - Con factor 1, `P_COL_36` = 0.
  - El resto de los proveedores dan igual que en la línea base (1.2).
- [ ] 3.3 Revertir los datos de prueba con el inverso del encabezado de `datos-prueba/diot_comisiones_bancos_proveedor.sql`. Verificar que `PROC_EXPORTAR_DIOT(9, 2026, 0.7525)` vuelve a dar exactamente la línea base (1.2), renglón por renglón (escenario "Facturas sin cambios").

## Testing

- **Testing automatizado (Playwright)**: no aplica. El change no toca ningún formulario de
  `playwright/formularios.json`: son dos SP y un webservice sin formulario linkeado.
- **Verificación manual**: las tasks 2.2, 2.4, 3.2 y 3.3. El desarrollador confirma los valores
  comparados (captura o descripción explícita de lo visto).

## Workflow follow-up

- Pedirle a Tepic que cargue el proveedor de cada banco en `ENTIDADES` (Banorte 13673, Santander 11274,
  BBVA 13674) y que asigne banco a la cuenta 14523 BANORTE INVERSION.
- Coordinar el pase a tepic-prod (los dos scripts de este change, más el change
  `ap-diot-factor-iva-no-identificado` si todavía no pasó). Ahí validar octubre contra
  `workspace/IVA DE COMISIONES BANCARIAS.xlsx`: 31 movimientos, $10,538.37.
- Al archivar, no hay migración para adoptar ni subir: el DDL no pasó por DESARROLLO (design.md D1).
