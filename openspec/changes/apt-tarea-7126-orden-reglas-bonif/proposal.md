**Tarea JKmate:** #7126 -- Analizar en tepic-test la configuración de generación de asientos de NC ajustadas (T7013)
**Ticket JKmate:** #72215 -- Reportes Fiscales - ISR

# Proposal

## Why

En las NC de bonificación, el descuento de algunos artículos se contabiliza en la cuenta de venta del concepto
(ingreso, 4.1 a 4.3) en vez de en la de bonificación (4.7). La causa es de configuración: en
`ARTICULOS_REGLAS_CONDICIONALES`, la regla de bonificación del artículo tiene el mismo `ORDEN` (1) que la regla de
venta. `PROC_GET_CUENTA_X_COND_REGLA` toma la primera regla cuyos condicionales están todos en el comprobante, y una
NC de bonificación cumple las dos: la de venta pide {3, 8} y la de bonificación {3, 8, 20}. Con el empate, gana
la de venta. En los demás artículos la regla de bonificación tiene `ORDEN` -1 o -5 y sale bien.

Los asientos de módulo regenerados en tepic-test, con los que se calcularon los ajustes T7013, tienen este error:

| Origen | Regla y cuenta | Asientos | Neto |
|---|---|---:|---:|
| #6957 | 3 -> 570 ATAUD MEDIO (LP PREV) | 48 | 3.317,23 |
| #6957 | 2 -> 548 TERRENO NICHOS (EXENTAS CP) | 1 | 220,80 |
| #6979 | 3 -> 570 | 5 | 322,18 |
| #6979 | 2 -> 548 | 3 | 662,40 |

Además, las reglas 3 de ATAU-4437 y ATAU-4438 tienen `COD_CUENTA_DESCUENTO` = 4202 (249 IVA POR TRASLADAR VENTAS
CONTADO), una cuenta de IVA. Con eso, el descuento de una NC con renglón de descuento cae en una cuenta de IVA. Es
el caso de N-0004-00000102, que pasó la contadora como ejemplo.

El IVA de los descuentos está bien: no hay empates entre las reglas de IVA de bonificación (24/28/32) y las de
IVA de venta (7/8/9), y la T7112 ya corrigió las cuentas de las reglas 28 y 32.

## What Changes

Este change trabaja **solo en tepic-test**.

- **Configuración (`ARTICULOS_REGLAS_CONDICIONALES`, `ES_IVA = 0`):** las reglas de bonificación empatadas con su
  regla de venta pasan de `ORDEN` 1 a -1, como en el resto de los artículos:

  | Regla bonif. | Empata con | Artículos | Filas |
  |---|---|---|---:|
  | 26 CONTADO PRE BONIF | 1 CONTADO PRE | LOCAL-0137, 0144, 0145, 0146, 0147, 0148, 0149, 0150 | 8 |
  | 30 CORTO PLAZO PRE BONIF | 2 CORTO PLAZO PRE | los mismos 8 LOCAL | 8 |
  | 34 LARGO PLAZO PRE BONIF | 3 LARGO PLAZO PRE | ATAU-4437, ATAU-4438 y LOCAL-0137, 0144-0147, 0149, 0150 | 9 |
  | 27 CONTADO UI BONIF | 11 CONTADO UI | ATAU-4214, 4664, 4902, SERVADD-0067 y los 8 LOCAL | 12 |
  | 31 CORTO PLAZO UI BONIF | 12 CORTO PLAZO UI | los mismos, menos LOCAL-0146 | 11 |

  y la regla 3 de ATAU-4437 y ATAU-4438 pasa de `COD_CUENTA_DESCUENTO` 4202 (249) a 4781 (827 BONIFICACION ATAUD
  MEDIO (LP PREV)), la misma cuenta que su regla 34. Son 50 filas en total.
- **Asientos de módulo regenerados en tepic-test:** se vuelven a regenerar, con la configuración corregida, los
  asientos de las NC de los universos que tienen condicional 20 y alguno de esos artículos: 59 de #6957
  (`TMP_NCD_UNIVERSO`) y 10 de #6979 (`TMP_NCP_ASI_UNIVERSO`). Antes de regenerarlos se guarda una foto de cómo
  estaban, para medir la diferencia.
- **Cálculo de la corrección y Excel:** con los asientos nuevos se recalcula el ajuste T7013 completo y la
  corrección que habrá que aplicar a los 19 ajustes de prod (nuevo menos anterior, por origen, período, cuenta y
  centro de costo). Se entrega un juego nuevo de Excel de NC y de asientos de ajuste para que la contadora revise
  el mayor.
- **Fuera de alcance, para una segunda etapa con el ok de la contadora:**
  - la misma configuración en tepic-prod;
  - la corrección de los 19 asientos de ajuste T7013 (795969 a 795987) y de sus pólizas (movimientos de
    fondos), como en la T7112.

  Se hacen con `jkmate-update` sobre este change o en un change nuevo, partiendo de la corrección calculada acá.
- **Fuera de alcance, para revisar con la contadora:**
  - LOCAL-0136 y LOCAL-0138: sus reglas 1/2/3/26/30/34 tienen las cuentas corridas (regla 1 a 533 UI, regla 26
    a 548 de venta, regla 34 a 782 de contado, `COD_CUENTA_DESCUENTO` de las reglas 1 y 2 en cuentas de venta);
  - los artículos que no tienen regla de bonificación (DEVS-*, BONS-*, CAFGOUR-*, algunos SERVADD-*): parecen
    ser intencionales;
  - los asientos vigentes de NC fuera de los universos (como N-0004-00000102 y N-0004-00000167, de enero) y
    las NC de bonificación nuevas generadas antes de corregir la configuración.

## Capabilities

### New Capabilities

Ninguna. Es una corrección de configuración y de datos de análisis, sin cambio de comportamiento del sistema
(`skip_specs: true`, igual que la T7013 y la T7112).

### Modified Capabilities

Ninguna.

## Impact

- **Formularios:** ninguno se modifica. Lo que cambia se ve en la configuración de reglas condicionales del
  artículo y en los asientos que genera una NC de bonificación nueva.
- **Tools MCP de estructura:** no aplica.
- **Base de datos (solo tepic-test, por `firebird-clientes` con ok):**
  - **Sin cambios de esquema** en objetos existentes;
  - `UPDATE` de 50 filas de `ARTICULOS_REGLAS_CONDICIONALES` (script `config-17`, con su inverso);
  - **objetos descartables nuevos:** `TMP_T7126_NC`, `TMP_T7126_ASI_ANT` y `TMP_T7126_CC_ANT`, la foto de
    antes y la traza de qué se regeneró;
  - se reusan `TMP_NCD_REGENERAR` y `TMP_NCP_REGENERAR`, que siguen en tepic-test, con la excepción
    `WHEN ANY DO` ya autorizada en la #6957 y la #6979;
  - se regeneran 69 asientos de módulo de tepic-test y se reescriben sus filas en `TMP_NCD_ASI_NUEVO` /
    `TMP_NCP_ASI_NUEVO`.
- **tepic-prod:** solo lectura, para comparar los 19 ajustes vigentes con el cálculo.
- **Dependencias (`dependencias.json`):** ninguna.
- **Scripts:** en `db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/`, siguiendo la numeración de la T7013:
  `config-17-orden-reglas-bonif.sql`, `tepic-test-18-regenerar-afectadas.sql` y
  `tepic-test-19-calcular-correccion.sql`.
- **Entregables:** `docs/explorations/6957-ajuste-asientos-nc-dobles-t7126.xlsx`,
  `docs/explorations/6979-ajuste-asientos-nc-desc-prorrateo-t7126.xlsx` y
  `docs/explorations/7126-correccion-ajustes-t7013.xlsx`. Análisis en
  `docs/explorations/tarea-7126-orden-reglas-bonif.md`.
- **Riesgos:**
  - **Regenerar reescribe datos de tepic-test:** `GENERAR_ASIENTO_COMPROBANTE` también reescribe
    condicionales y variables de la NC. Es la misma operación que ya se hizo dos veces en esa copia. No tiene
    vuelta atrás exacta: se puede revertir la configuración y regenerar de nuevo.
  - **Las NC de bonificación de prod con estos artículos** siguen generándose mal hasta la segunda etapa.
