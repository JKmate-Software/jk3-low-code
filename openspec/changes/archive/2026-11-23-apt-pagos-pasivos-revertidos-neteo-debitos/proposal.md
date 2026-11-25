**Tarea JKmate:** #6896 -- Plenitud: corregir saldo pendiente de pasivos (revertidos y neteo de débitos) - cuenta 23600501 DIVIDENDOS
**Cliente:** Plenitud -- pedido de Sandra

# Proposal

## Why

En Plenitud, el saldo pendiente de pago de la cuenta pasiva DIVIDENDOS (contable `23600501`, `CUENTAS.COD_CUENTA` 4351;
fondos `CUENTAS_FONDOS.COD_CUENTA` 13718) que muestra `PROC_LLENAR_SEMI_PAGOS_PASIVO` es 495.085.349,67, mientras el
balance de prueba por tercero (`LIST_BALANCE_PRUEBA_3RO_CONTAB`) da 122.850.382,67. El neto de los movimientos de
fondos de la cuenta coincide con la contabilidad: la diferencia (372.234.967) la genera el armado del pendiente.

| Causa | Importe | Tipo |
|---|---:|---|
| Movimiento original revertido (1394437, revertido por 1658832) que se sigue listando como pendiente | 330.613.967 | SP |
| Débitos de la misma cuenta y tercero dentro del mismo movimiento (no son Pago) que no descuentan el pasivo: 1658839 (retenciones de dividendos, 40.082.537), 1091959 (1.057.074) y 1091964 (139.677) | 41.279.288 | SP |
| Pago 1302205 que debita la cuenta sin registro en `PAGOS_PASIVOS` | 341.712 | Dato |

Con el neteo, además, el pasivo 1091959 queda pagado de más por 1.057.074 (el Pago 1092757 se aplicó a un renglón
que ya se cancelaba en su propio movimiento). También es un dato a corregir.

## What Changes

- `PROC_LLENAR_SEMI_PAGOS_PASIVO` (form `abm/pagoserviciosfinancieros`) deja de listar los renglones de
  movimientos originales revertidos (`MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_REVERTIDO` no nulo).
  `PROC_LLENAR_SEMI_PAGOS_PAS_JK3` (form `abm/pagos_pasivos_financieros`) ya lo hace en Plenitud (script de migración
  #5, "Se omiten los pasivos revertidos"), pero no en DESARROLLO. La versión de este change lo incluye.
- En ambos SPs, el pendiente de cada renglón al haber se reduce por los débitos del **mismo movimiento, misma cuenta y
  mismo tercero**. Ese débito se aplica sobre los renglones al haber en orden de `ITEM`, sin superar el haber de cada
  renglón. No se netea en un movimiento que figura como pago en `PAGOS_PASIVOS` (`COD_MOVIMIENTO_FONDO_PAGO`), para
  no descontar dos veces. Un renglón cuyo pendiente queda en cero o negativo no se lista.
- La consulta de saldos a fecha de corte (`abm/consulta_saldos_pasivos`, `PRV_GET_SALDOS_PASIVOS_CORTE`) aplica
  el mismo neteo: Monto original pasa a ser el haber neto de esos débitos. Así el "Saldo al" del día sigue
  coincidiendo con Pagos Pasivos Financieros. Ya excluía las altas revertidas.
- Nuevo SP privado `PRV_GET_NETEO_PASIVO_MOV` con el cálculo del neteo, compartido por los tres.
- Firma y columnas de salida de los dos SPs públicos sin cambios.
- Fuera de alcance: los datos de Plenitud (Pago 1302205 sin aplicar, Pago 1092757 aplicado a un pasivo ya
  neteado). Se informan a la contadora para que los corrija.
- Base de trabajo: DESARROLLO (versión previa al sistema de migraciones). El desarrollador lleva el cambio a Plenitud
  por ClienteFlutterMigraciones.

## Capabilities

### New Capabilities

- `pagos_pasivos_financieros/pasivos-pendientes-pago`: qué renglones de cuentas pasivas lista
  `PROC_LLENAR_SEMI_PAGOS_PAS_JK3` como pendientes y por qué importe (revertidos excluidos, neteo de débitos del
  mismo movimiento).
- `pagoserviciosfinancieros/pasivos-pendientes-pago`: la misma regla para `PROC_LLENAR_SEMI_PAGOS_PASIVO`.

### Modified Capabilities

- `consulta_saldos_pasivos/saldos-pasivos-fecha-corte`: "Cálculo del saldo al corte" descuenta del Monto
  original los débitos del mismo movimiento, cuenta y tercero.

## Impact

- **Código / formularios afectados**: ningún formulario cambia. Consumidores (por `JKMT_DONDE_SE_USA` en DESARROLLO):
  - `abm/pagoserviciosfinancieros` (riesgo MEDIO): `btnCargarDatos` -> webservice `getDatosSemiPagosPasivo` ->
    `PROC_LLENAR_SEMI_PAGOS_PASIVO`. Misma firma, cambia la lógica interna: lista menos renglones y algunos con un
    importe menor.
  - `abm/pagos_pasivos_financieros` (riesgo MEDIO): `BTN_CARGA` -> webservice `PROC_LLENAR_SEMI_PAGOS_PAS_JK3`. Misma
    firma, misma consecuencia.
  - `abm/consulta_saldos_pasivos` (riesgo MEDIO): `PROC_LIST_SALDOS_PASIVOS_CORTE` -> `PRV_GET_SALDOS_PASIVOS_CORTE`.
    Misma firma; Monto original y Saldo al corte bajan donde hay débitos en el mismo movimiento. El objeto no
    existe en JARDINESTEPICDEV ni en plenitud-prod (consultado el 2026-11-22): sólo está su script aplicado del
    change `amo-saldos-pasivos-fecha-corte`, que es la versión de partida.
- **Tools MCP estructurales**: ninguna.
- **Cambios de BD** (DESARROLLO, `db-scripts/`):
  - nuevo `PRV_GET_NETEO_PASIVO_MOV` (`db-scripts/pagos_pasivos_financieros/pendientes/`);
  - `CREATE OR ALTER` de `PROC_LLENAR_SEMI_PAGOS_PAS_JK3` (`db-scripts/pagos_pasivos_financieros/`) y de
    `PROC_LLENAR_SEMI_PAGOS_PASIVO` (`db-scripts/pagoserviciosfinancieros/`), con rollback;
  - `CREATE OR ALTER` de `PRV_GET_SALDOS_PASIVOS_CORTE` (`db-scripts/consulta_saldos_pasivos/`), con rollback.
  - Sin cambios de esquema (tablas).
- **Migraciones**: en TEPIC-DEV está pendiente el script #5 (`PROC_LLENAR_SEMI_PAGOS_PAS_JK3`, "Se omiten los pasivos
  revertidos"). Esta versión lo contiene; al subir el change, el #5 queda superado.
- **Dependencias nuevas** en `dependencias.json`: ninguna.
