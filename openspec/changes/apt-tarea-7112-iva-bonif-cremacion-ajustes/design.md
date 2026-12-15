# Design

## Context

Motivación en proposal.md y análisis completo en `docs/explorations/tarea-7112-asientos-nc-cuentas-iva.md`.
Estado consultado el 2026-12-03.

- **Configuración (igual en prod y test):** `ARTICULOS_REGLAS_CONDICIONALES` tiene una fila por
  (`COD_ARTICULO`, `COD_REGLA_CONDICIONAL`, `ES_IVA`). Las 4 filas a corregir tienen `ORDEN = -5` y
  `ES_IVA = 1`. La tabla no tiene triggers.
- **Cuentas:**
  - 4496 · 543 y 4526 · 573 asignan centro de costo (`ASIGNA_CENTRO_COSTO = 1`);
  - 4188 · 235 y 4178 · 225 no lo asignan;
  - las cuatro tienen exactamente una cuenta de fondos `Otras`.
- **Cómo se calcularon los ajustes T7013** (`tepic-test-01-calcular-ajuste.sql`):
  - por origen (`NCD` = #6957, `NCP` = #6979) y período (mes de `FECHA_ASIENTO_CONTABLE`);
  - `DIF = neto debió − neto vigente`, por cuenta y, para los centros de costo, por (cuenta, CC, sucursal);
  - el "debió" son los asientos de módulo regenerados en test (`COD_ASIENTO_MOD_NUEVO`); el vigente, el
    asiento contable;
  - los ajustes tienen una línea por cuenta e imputaciones netas por (cuenta, CC, sucursal), cargadas por
    `TMP_T7013_CARGAR_AJUSTE`.
- **Pólizas** (`TMP_T7013_CREAR_POLIZA`): espejo línea a línea del asiento.
  - `DET_MOVIMIENTOS_FONDOS`: `ITEM` 1, 2… al debe y 1001, 1002… al haber;
  - `IMPUTACIONES_DET_FONDOS`: copia de `IMPUTACIONES_DET_ASIENTOS`;
  - `MOVIMIENTOS_FONDOS.TOTAL`, `COMPROBANTES.NETO` y `DET_COMPROBANTES.IMPORTE`/`NETO` = total al debe.
    `COMPROBANTES.TOTAL` es `COMPUTED BY`.
- **Fecha de los 19 asientos y pólizas:** 30/11/2026, por el script 10. No cambia.
- **Triggers:**
  - `TR_COMPROBANTES_UPD` solo completa `FECHA_HORA_CARGA`;
  - `TR_COMPROBANTES_AU` solo actúa al anular;
  - `TR_MOVIMIENTOS_FONDOS_BI` solo actúa con `COD_MOVIMIENTO_REVERTIDO`;
  - `DET_ASIENTOS`, `IMPUTACIONES_DET_ASIENTOS`, `DET_MOVIMIENTOS_FONDOS` e `IMPUTACIONES_DET_FONDOS` no
    tienen triggers de update ni de delete.
- **Filtro de seguridad de `firebird-clientes`:** rechaza `UNION`. Las consultas de cálculo van una por origen.

## Goals / Non-Goals

**Goals:**
- Que las NC de bonificación nuevas con SERV-0005 y SERV-0031 imputen el IVA a 235/225.
- Que el neto vigente más el ajuste de cada origen y período quede con todo el IVA de esas NC en 235/225 y
  nada en 543/573, también en centros de costo.
- Que cada póliza siga siendo el espejo exacto de su asiento.
- Que la corrección sea idempotente, controlada y reversible por asiento.

**Non-Goals:**
- Recalcular los ajustes completos.
- Tocar los asientos vigentes de las NC, los asientos de módulo, ni el staging `TMP_T7013_*`.
- Corregir otras reglas de IVA dudosas.

## Decisions

### D1. La corrección se calcula solo con el asiento regenerado

Para cada origen, período y cuenta errónea, `X` = neto (debe − haber) de las líneas con `LEYENDA = 'IVA'` en
4496/4526 de los asientos de módulo regenerados (`COD_ASIENTO_MOD_NUEVO` de `TMP_NCD_UNIVERSO` /
`TMP_NCP_ASI_UNIVERSO`).

En el ajuste se aplica:

| Cuenta | Corrección |
|---|---|
| 4496 · 543 | −X |
| 4188 · 235 | +X (lo restado de 543) |
| 4526 · 573 | −X |
| 4178 · 225 | +X (lo restado de 573) |

Por centro de costo, la corrección de 543/573 es −(neto de `IMPUTACIONES_DET_MOD` de esas líneas por CC y
sucursal). Se usa la misma regla de signo del cálculo T7013: `IIF(D.DEBE > 0, I.MONTO, -I.MONTO)`.

Totales esperados (= análisis): NCD 575,13 + 76,81; NCP 2.565,18 + 330,98; en total 3.548,10, en 38 pares
(origen, período, cuenta).

**Por qué alcanza:** el ajuste es `debió − vigente`. Con la configuración corregida, el debió tendría ese IVA
en 235/225. Por eso `ajuste nuevo = ajuste actual − X en 543/573 + X en 235/225`.

**Alternativa descartada:** recalcular todo el ajuste contra un test regenerado otra vez. Implica regenerar
3.569 asientos de módulo y rehacer los 19 ajustes y sus pólizas, para corregir solo 4 cuentas.

### D2. Los 84,48 del vigente de #6957 no llevan un movimiento extra

El desarrollador pidió que también quede corregido el IVA que los asientos vigentes de #6957 ya tenían en
543/573. Eso pasa sin mover nada más.

- El ajuste revierte el vigente completo: −vigente en cada cuenta.
- La corrección de D1 deja el debió de esas NC con su IVA en 235/225.
- Entonces vigente + ajuste queda en 0 en 543/573 para ese IVA y con todo el IVA en 235/225.

Restar otra vez los 84,48 lo contaría dos veces: dejaría 543/573 en negativo.

Comprobación, NCD 2026-03 (543):

| Concepto | Importe |
|---|---:|
| Ajuste actual | 33,04 |
| X | 66,70 |
| Ajuste nuevo | −33,66 |
| IVA del vigente | 33,66 |
| **Vigente + ajuste nuevo** | **0** |

### D3. Corrección en el lugar, por asiento, con un SP descartable

`TMP_T7112_CORREGIR_AJUSTE(P_COD_ASIENTO)` hace una llamada por asiento de la traza. No usa `WHEN`, así que
cualquier error deshace la llamada completa. Usa su propia excepción, `TMP_EX_T7112_CONTROL`, para no
depender de objetos T7013 que la limpieza va a borrar.

1. **Validaciones:**
   - el asiento está en `TEPIC_AJUSTES_NC_T7013` y en el respaldo, sin `CORREGIDO_EN`;
   - su detalle sigue igual al respaldo;
   - el staging del origen y período suma 0;
   - las imputaciones de cada cuenta del staging suman lo mismo que su línea.
2. **Líneas de `DET_ASIENTOS`:** para cada cuenta del staging, neto nuevo = neto actual + `DIF`.
   - Si existe la línea:
     - con neto nuevo 0, se borran sus imputaciones y la línea;
     - si no, se actualizan `DEBE`/`HABER` (puede cambiar de lado, como 543 en NCD 2026-03 y 04).
   - Si no existe, se inserta con `ITEM = MAX + 1` y `LEYENDA = 'AJUSTE T7013 (T7112)'`.
3. **Imputaciones de 543/573:** por (cuenta, CC, sucursal):
   - neto actual = suma con signo de las filas existentes, que pueden tener signos opuestos;
   - neto nuevo = neto actual + `DIF` del staging de CC;
   - se borran las filas de esa clave y se inserta una sola si el neto nuevo es distinto de 0, con
     `DEBE` según el signo, `MONTO` en valor absoluto y `PORCENTAJE = 0`, como la carga T7013.
4. **Póliza:** se borran `IMPUTACIONES_DET_FONDOS` y `DET_MOVIMIENTOS_FONDOS` del movimiento (talonario 10707
   con `COD_ASIENTO_CONTABLE` = el asiento). Se vuelven a copiar desde el asiento corregido, con la misma
   lógica que el paso 5 de `TMP_T7013_CREAR_POLIZA`. Se actualizan:
   - `MOVIMIENTOS_FONDOS.TOTAL`;
   - `COMPROBANTES.NETO`;
   - `DET_COMPROBANTES.IMPORTE`/`NETO`.
5. **Traza:** `TEPIC_AJUSTES_NC_T7013.TOTAL`, `N_LINEAS` y `N_IMPUT`, y `CORREGIDO_EN` en el respaldo.
6. **Controles posteriores:**
   - asiento balanceado;
   - cada línea con imputaciones cuadra;
   - no quedan líneas en 0;
   - póliza: debe = haber = total, misma cantidad de líneas e imputaciones que el asiento, e imputaciones
     iguales por (cuenta, CC, sucursal, lado);
   - las 4 cuentas del staging quedan con `neto respaldo + DIF`.

**Por qué volver a copiar la póliza entera en vez de parchear líneas:** el `ITEM` de la póliza depende del lado
(1…/1001…), y una línea que cambia de lado o desaparece desordena la numeración. Volver a copiarla garantiza
el espejo y reusa una lógica ya probada.

**Alternativa descartada:** un asiento de corrección nuevo con su póliza. El desarrollador pidió corregir los
asientos de ajuste existentes, y un asiento más separaría la corrección de su ajuste.

### D4. Totales

Mover IVA de una cuenta al debe a otra al debe no cambia el total. Cuando una línea al debe de 543/573 queda
en cero y la línea de 235/225 está al haber, se reducen las dos, y el total del asiento baja en `X`. Pasa, por
ejemplo, en NCD 2026-02 y 2026-05 a 08. El SP recalcula el total desde el detalle y lo propaga a la póliza y a
la traza. No se precalcula a mano.

### D5. Respaldo previo y rollback por asiento

`tepic-prod-13` crea tablas `TMP_T7112_BKP_*` y las llena con un `INSERT … SELECT` de los 19 asientos y sus
pólizas, antes de cualquier corrección:

| Tabla | Contenido |
|---|---|
| `TMP_T7112_BKP_CAB` | asiento, movimiento, comprobante y totales de la traza, el movimiento y el comprobante; `CORREGIDO_EN` |
| `TMP_T7112_BKP_DET_ASI` | `DET_ASIENTOS` |
| `TMP_T7112_BKP_IMP_ASI` | `IMPUTACIONES_DET_ASIENTOS` |
| `TMP_T7112_BKP_DET_MOV` | `DET_MOVIMIENTOS_FONDOS` |
| `TMP_T7112_BKP_IMP_MOV` | `IMPUTACIONES_DET_FONDOS` |

`tepic-prod-16-correccion-rollback.sql` restaura un asiento o los 19 desde el respaldo:
- borra el detalle actual y lo vuelve a insertar;
- restaura los totales;
- limpia `CORREGIDO_EN`.

La configuración se revierte con el bloque inverso de `config-12`.

### D6. Configuración: `UPDATE` acotado, primero en test

`UPDATE … SET COD_CUENTA = <nueva> WHERE COD_ARTICULO IN ('SERV-0005','SERV-0031') AND
COD_REGLA_CONDICIONAL = <regla> AND ES_IVA = 1 AND COD_CUENTA = <vieja>`.

Va primero en tepic-test y después en prod. Cada sentencia debe afectar exactamente 2 filas. El orden
respecto de los asientos es indistinto: el cálculo de la corrección lee asientos ya regenerados, no la
configuración.

## Scripts

En `db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/`, siguiendo la numeración de la T7013:

| Script | Base | Contenido |
|---|---|---|
| `tepic-test-11-calcular-correccion.sql` | test | Solo lectura: A (por cuenta) y B (por CC), una consulta por origen. |
| `config-12-reglas-iva-bonif.sql` | test y prod | `UPDATE` de configuración, verificación e inverso. |
| `tepic-prod-13-correccion-estructura.sql` | prod | Staging, respaldo, excepción, SP y paso 99 (`DROP`). |
| `tepic-prod-14-correccion-datos.sql` | prod | `INSERT` del staging; lo arma el agente en el apply desde el resultado del 11. |
| `tepic-prod-15-correccion-controles.sql` | prod | PRE y POST. |
| `tepic-prod-16-correccion-rollback.sql` | prod | Restaura desde el respaldo. |

## Risks / Trade-offs

- **[La contadora editó un ajuste o una póliza después del 01/12]** → PRE-1 compara los 19 contra la traza y la
  póliza. Si no coinciden, se para y se decide con el desarrollador.
- **[El staging copiado a prod difiere del cálculo]** → PRE-2 compara las sumas de control de prod con las del
  script 11 (cantidad, suma absoluta y `SUM(DIF * COD_CUENTA)`).
- **[Una línea del ajuste tenía imputaciones de signos opuestos]** → el SP neta por clave antes de aplicar la
  diferencia y controla que la línea cuadre.
- **[Excel y documentación T7013 con importes viejos]** → se agrega una nota en
  `docs/explorations/7013-asientos-ajuste-nc.md` con la corrección por asiento.
- **[NC de diciembre con el error]** → fuera de alcance. Se mencionan en el cierre para decidir aparte.

## Migration Plan

1. Configuración en test (`config-12`), con ok.
2. Cálculo en test (script 11). El agente arma el script 14 con el resultado.
3. Prod, con un ok por grupo:
   - estructura y respaldo (13);
   - staging (14);
   - PRE (15);
   - 19 llamadas al SP, en orden de `COD_ASIENTO`;
   - POST (15);
   - configuración (`config-12`).
4. Si algo falla:
   - a mitad de una llamada, la llamada se deshace sola;
   - con asientos ya corregidos, se revierte con el script 16 (por asiento o todos) y, si hace falta, con el
     inverso de `config-12`.
5. Los objetos `TMP_T7112_*` se anotan en
   `openspec/changes/apt-limpieza-fin-excepcion-tepic-prod/objetos-a-borrar.md`.
