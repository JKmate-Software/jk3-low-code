# Plenitud: pasivos pendientes vs balance de terceros - cuenta 23600501 DIVIDENDOS

- Tarea JKmate: #6896 (pedido de Sandra)
- Change: `openspec/changes/apt-pagos-pasivos-revertidos-neteo-debitos`
- Base analizada: plenitud-prod (solo lectura), 2026-11-22

## Cuentas

| Lado | Objeto | Código |
|---|---|---|
| Contable | `CUENTAS.COD_CUENTA` 4351 | 23600501 DIVIDENDOS (`ASIGNA_TERCEROS = 1`, `MUESTRA_TERCERO = 1`) |
| Fondos | `CUENTAS_FONDOS.COD_CUENTA` 13718 | 23600501 DIVIDENDOS (`GENERA_PAGO_PASIVO = 1`, `COD_CUENTA_CONTABLE = 4351`) |

## Saldos

| Fuente | Importe |
|---|---:|
| `LIST_BALANCE_PRUEBA_3RO_CONTAB`: saldo acreedor, ejercicio 20 (incluye apertura 52.592.798,73) | 122.850.382,67 |
| `PROC_LLENAR_SEMI_PAGOS_PASIVO`: pendiente de la 13718 | 495.085.349,67 |
| Diferencia | 372.234.967,00 |

El neto de todos los movimientos de fondos de la 13718 coincide con la contabilidad:

| Tipo de comprobante | Debe | Haber |
|---|---:|---:|
| Movimientos varios | 41.279.288,00 | 930.609.222,73 |
| Pago | 453.764.563,06 | 0 |
| Reversión de fondos | 331.671.045,00 | 18.956.056,00 |
| **Neto acreedor** | | **122.850.382,67** |

## Conciliación

| Concepto | Importe | Tipo |
|---|---:|---|
| Pendiente según el SP | 495.085.349,67 | |
| (-) Movimiento varios 1394437 (31/03/2026), revertido por 1658832: el SP lo seguía listando | 330.613.967,00 | SP |
| (-) Débitos del mismo movimiento y tercero que no descontaban el pasivo: 1658839 (retenciones de dividendos, 40.082.537), 1091959 (1.057.074) y 1091964 (139.677) | 41.279.288,00 | SP |
| (-) Pago 1302205 (18/03/2025) que debita la cuenta sin registro en `PAGOS_PASIVOS` | 341.712,00 | Dato |
| **= Saldo contable** | **122.850.382,67** | |

## Después del change

Con el filtro de revertidos y el neteo, la simulación sobre plenitud-prod da **124.249.168,67** para la 13718. Supera
al balance en 1.398.786, por dos errores de datos que tiene que corregir la contadora:

1. **Pago 1302205** (18/03/2025, 341.712): debita la 13718 pero no está aplicado a ningún pasivo en `PAGOS_PASIVOS`.
   Hay que aplicarlo al dividendo que corresponde.
2. **Pago 1092757** (18/03/2025, 1.057.074): está aplicado al pasivo del movimiento 1091959 (proveedor 13035,
   "DIVIDENDOS MARZ 2024 A FEB 2025"). Ese renglón tiene debe y haber de 1.057.074 en la misma fila, así que ya se
   cancelaba en su propio movimiento. Con el neteo el pasivo queda sobrepagado y no se lista. El pago debería estar
   aplicado a otro pasivo vigente del proveedor 13035.

Una vez corregidos, el pendiente de la 13718 coincide con el saldo contable.

## Detalle del movimiento 1658839 (31/03/2026)

Reemplaza al 1394437 revertido: dividendos por 369.999.990 al haber y retenciones por 40.082.537 al debe, por
proveedor, en la misma cuenta. Con el neteo, cada proveedor queda con su dividendo neto de retención. Por ejemplo,
proveedor 12535: haber 39.638.737, debe 7.927.747.
