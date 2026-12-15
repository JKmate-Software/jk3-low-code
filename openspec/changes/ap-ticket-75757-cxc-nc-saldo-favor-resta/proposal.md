**Tarea JKmate:** #7261 -- Revisar y corregir NC pendientes en CxC Plenitud que descuentan en el Balance por tercero
**Ticket JKmate:** #75757 -- Conciliación de cartera de clientes vs. balance de prueba por tercero

# Proposal

## Why

En Plenitud, la cartera de Cuentas por Cobrar no coincide con el Balance de prueba por tercero. Una causa está
en `PROC_CUENTAS_X_COBRAR_PLENITUD`: las notas de crédito con saldo a favor pendiente salen con `SALDO`
**positivo**, así que suman a la cartera, mientras la contabilidad ya las acreditó en clientes. Además lista las
NC ya consumidas con saldo 0, y por eso parecen pendientes.

En `plenitud-test`, con corte 30/09/2026, hay 16 NC con saldo por 36.222.750: la cartera sale
72.445.500 por encima de lo que corresponde. Otras 1.497 filas de NC tienen saldo 0.

NC de la tarea, según `plenitud-test`:

| NC | Situación |
|---|---|
| C-0104-00015765, 00016946, 00020512, 00020582, 00020583, 00020584 | Aplicadas, saldo 0: dejan de listarse |
| C-0104-00017641 | Consumida por una devolución, saldo 0: deja de listarse; la diferencia contable queda fuera |
| C-0104-00020692 a 00020696 | Sin datos en las copias consultadas |

## What Changes

- Las NC (comprobantes con saldo a favor) salen con `A_CUENTA` y `SALDO` negativos: restan de la cartera.
- Las NC con saldo a favor 0 dejan de listarse.
- `A_CUENTA` vuelve a 0 antes de las facturas de cuotas periódicas. Hoy esas filas heredan el `A_CUENTA` de
  la última NC; al listar solo NC con saldo, el arrastre pasaría a ocurrir siempre que haya una.

Fuera de alcance (se retoma en otra exploración de la tarea #7261):

- Las NC C-0104-00020692 a C-0104-00020696, que no están en ninguna copia consultada, y el estado en
  producción de las otras siete.
- El asiento de reclasificación de la NC C-0104-00017641 (4.850.000 entre 1.3.05.10.01 y 1.3.05.05.01), que
  requiere validación de la contadora.
- El resto de la diferencia de 1.3.05.10.01 del tercero 934397915 (3.732.985), que no sale de estas NC.
- El saldo a favor a la fecha de corte: el SP seguirá usando el saldo actual (ver design.md).
- Los movimientos de fondos con saldo a favor (ver design.md).

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `cuentas_por_cobrar_plenitud/exportacion-cuentas-por-cobrar`: se agrega cómo se informan las NC con saldo a
  favor (signo, exclusión de las consumidas) y que `A_CUENTA` no se arrastra entre filas.

## Impact

- **Código / formulario afectado**: ninguno. `abm/cuentas_por_cobrar_plenitud` (111741623) no se toca:
  `BTNEXPORTAR_CLICK` vuelca el resultado con `XLSX.utils.json_to_sheet`, sin transformar los importes.
- **Tools MCP estructurales**: ninguna.
- **Cambios de BD**: `CREATE OR ALTER` de `PROC_CUENTAS_X_COBRAR_PLENITUD`, misma firma. Sin cambios de
  esquema ni de datos. Parte de la versión con el script de migración 107 ("Se omiten los anulados"), que
  modifica el mismo SP y se aplicó en DESARROLLO el 2026-12-15. Plenitud necesita el 107 junto con este cambio.
- **Consumidores** (`JKMT_DONDE_SE_USA` y dependencias; cambia solo la lógica interna):
  - `abm/cuentas_por_cobrar_plenitud`, `BTNEXPORTAR_CLICK` (`btnExportar`), webservice
    `PROC_CUENTAS_X_COBRAR_PLENITUD` (riesgo MEDIO): menos filas, y las NC en negativo. Quien ya invierta
    el signo a mano en el Excel tiene que dejar de hacerlo.
  - `PROC_GEN_CONTROL_INFORMES`, control de clientes de `abm/control_informes_contable` (riesgo MEDIO):
    suma `SALDO` por tercero, así que `CUENTAS_POR_COBRAR` y su diferencia cambian para los terceros con NC
    pendientes. No requiere modificarlo.
  - Sin consumidores Delphi (búsqueda directa en `.pas`/`.dfm`; índice del 2026-12-03).
- **Dependencias nuevas** en `dependencias.json`: ninguna.
