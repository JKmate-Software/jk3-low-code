**Tarea JKmate:** #6768 -- Revisar prorrateo del descuento entre conceptos en NC por descuento de Imputación y Facturación (abm/imputyfacturacion)

# Proposal

## Why

En Imputación y Facturación (`abm/imputyfacturacion`), un **pago parcial con descuento** deja la cuota con un
saldo que no coincide con lo cobrado más lo descontado. Lo detectó la prueba 4.6 del change
`ap-tarea-6768-nc-descuento-prorrateo-conceptos` en tepic-test (2026-11-12). El caso fue el crédito 131442, cuota 32,
de 534,56, con cancela 300 y descuento 26,73. Se emitió la NC N-0001-00006474 por 26,73, pero la cuota quedó con
pago 1 = 315,791 y pago 2 pendiente = 218,769. Lo esperado era 207,83 (534,56 - 300 - 26,73), así que hay una
diferencia de 10,939. El cliente recibe crédito por el descuento completo y la cuota solo absorbe una parte.

La causa está en el bloque de pago parcial de `PROC_PROCESAR_PAGOS_YF` (`IF (:PAGO_PARCIAL = 1)`), y no la introdujo
6768: el bloque es idéntico al de la versión anterior (script 13 de ese change). Ese bloque distingue por
`GENERA_NOTA_CRED`:

- **Créditos** (`TABLA = 'CUOTAS'`): `PROP_PAGO` divide por `CAPITAL + INTERES - DESCUENTO` (con
  `GENERA_NOTA_CRED = 0`) o por `CAPITAL + INTERES` sin sumar el descuento al numerador (con `= 1`). En ninguno de los
  dos casos el pago saldado cubre `cancela + descuento`.
- **Cuotas periódicas**: con `GENERA_NOTA_CRED = 1`, `SALDO` no resta el descuento, pero el pago saldado sí lo
  incluye. Entre los dos pagos suman más que el total de la cuota. Este caso no se probó todavía.

Después de 6768, el descuento siempre baja la cuota: va en la factura (cuota sin factura, `GENERA_NOTA_CRED = 0`) o
en la NC (cuota facturada, o `GENERA_NOTA_CRED = 1`). Por eso el saldo del pago parcial tiene que ser siempre
`total - cancelado - descuento`.

## What Changes

- Se prueba el pago parcial con descuento **antes** de corregir nada, en créditos y en cuotas periódicas, con
  `GENERA_NOTA_CRED` 0 y 1 y con cuota facturada y sin factura (la matriz está en el spec). Se registra qué
  combinaciones fallan.
- Se corrige el bloque de pago parcial de `PROC_PROCESAR_PAGOS_YF` para que, en las dos ramas (`CUOTAS` y
  `CUOTAS_PERIODICAS`) y con cualquier valor de `GENERA_NOTA_CRED`:
  - el pago saldado cubra `cancela - punitorio - gastos + descuento` del capital más interés;
  - el pago nuevo quede pendiente por `capital + interés + gastos + punitorio - descuento - cancela`.
- Sin descuento, el resultado es el mismo que hoy.
- Se repite la matriz después de la corrección.
- Misma firma del SP: el webservice `setProcesarPagosYF` y el JS del formulario no cambian.
- Se corrige el checkbox de NC de `abm/imputyfacturacion` (hallazgo de la matriz previa, 2026-11-17):
  - El control 11228 (`chkGeneraNotaCredito`) es el único que el JS manda como `GENERA_NOTA_CRED`, pero dice
    "Generar nota de débito". Pasa a decir "Generar nota de crédito".
  - El control 11230 (`CONTROL_FORM_11231`, "Generar nota de credito") no lo usa ningún evento: queda con
    `ACTIVO = 0`.
  - Sin cambios de JS ni de SP. Igual en tepic-prod.

## Capabilities

### New Capabilities
- `imputyfacturacion/pago-parcial-con-descuento`: cómo queda una cuota (de crédito o periódica) cuando se paga en
  parte con descuento: el pago saldado, el pago pendiente nuevo y su coherencia con la NC o la factura que lleva el
  descuento.

### Modified Capabilities
- Ninguna. La NC por descuento (`nc-descuento-prorrateo-conceptos`, del change 6768 todavía sin archivar) no cambia
  su reparto. Este change solo ajusta cómo se parte la cuota.

## Impact

- **Formulario**: `abm/imputyfacturacion` (proceso 1111111704).
  - Cambio de estructura con `modificar_control` en dos controles (título del 11228, `ACTIVO = 0` del 11230) y
    `compilar_y_previsualizar`. Sin cambios de eventos JS.
  - **Aviso a los cajeros**: el checkbox que hoy tildan para obtener la NC ("Generar nota de débito") pasa a decir
    "Generar nota de crédito", y el otro ("Generar nota de credito") desaparece.
- **BD**: `CREATE OR ALTER PROCEDURE PROC_PROCESAR_PAGOS_YF`, solo con cambios de lógica interna y la misma firma.
  - Script: `db-scripts/imputyfacturacion/pendientes/pago-parcial-descuento-PROC_PROCESAR_PAGOS_YF.sql`.
  - Respaldo: `db-scripts/imputyfacturacion/rollback/pago-parcial-descuento-PROC_PROCESAR_PAGOS_YF-rollback.sql`.
  - Sin cambios de esquema.
- **Consumidores** (`JKMT_DONDE_SE_USA('PROC_PROCESAR_PAGOS_YF')`):
  - Webservice `setProcesarPagosYF`, que usa `abm/imputyfacturacion` desde `FORM_SCRIPTS`. **Riesgo MEDIO**: cambia
    la lógica interna con la misma firma, y afecta a todo pago parcial con descuento de ese formulario.
- **Dependencias**: parte de la versión de `PROC_PROCESAR_PAGOS_YF` del script 18 de
  `ap-tarea-6768-nc-descuento-prorrateo-conceptos`. Esa versión ya está aplicada en DESARROLLO y en tepic-test (hash
  idéntico, verificado el 2026-11-12). En la instancia TEPIC, DESARROLLO es tepic-dev (`JARDINESTEPICDEV`): el
  2026-11-17 `PROC_PROCESAR_PAGOS_YF` tenía el mismo hash en tepic-dev, tepic-test y tepic-prod. Hay que archivarlo
  después de 6768, o junto con él, para que el repositorio de migraciones reciba las dos versiones en orden.
- **Entorno de pruebas**: tepic-dev, desde la app web `http://192.168.70.19:7200`. Es la base más actualizada: tiene
  todo el circuito igual a tepic-prod, mientras que tepic-test conserva `PRV_INS_DET_NC_DESC_PRORR` anterior a 6788.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
