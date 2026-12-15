# Design

## Context

Motivación en proposal.md. El análisis completo se vuelca en `docs/explorations/tarea-7126-orden-reglas-bonif.md`
(task 5.1). Estado consultado el 2026-12-04 en tepic-test. La configuración de las reglas 26/30/34 con
`ORDEN >= 1` es igual en tepic-prod.

- **Cómo se resuelve la cuenta** (`PROC_GET_CUENTA_X_COND_REGLA`, rama artículo sin alícuota):
  - junta las reglas del artículo (`ARTICULOS_REGLAS_CONDICIONALES`) y las de su subgrupo
    (`SUBGRUPOS_REGLAS_CONDICIONALES`) que el artículo no redefine;
  - las ordena por `ORDEN` y devuelve la primera cuyos condicionales (`DET_REGLAS_COND_ASIENTOS`) estén todos en
    el comprobante.

  Con `ORDEN` empatado el orden no está definido. En los casos vistos ganó la regla de venta.
- **Reglas y condicionales:**

  | Venta | Condicionales | Bonificación | Condicionales |
  |---|---|---|---|
  | 1 CONTADO PRE | 1, 8 | 26 CONTADO PRE BONIF | 1, 8, 20 |
  | 2 CORTO PLAZO PRE | 2, 8 | 30 CORTO PLAZO PRE BONIF | 2, 8, 20 |
  | 3 LARGO PLAZO PRE | 3, 8 | 34 LARGO PLAZO PRE BONIF | 3, 8, 20 |
  | 11 CONTADO UI | 1, 9 | 27 CONTADO UI BONIF | 1, 9, 20 |
  | 12 CORTO PLAZO UI | 2, 9 | 31 CORTO PLAZO UI BONIF | 2, 9, 20 |

  Toda NC de bonificación (condicional 20) cumple las dos reglas del par: la de bonificación tiene que tener
  menor `ORDEN`.
- **Empates encontrados** (bonificación a nivel artículo con `ORDEN` 1 = el de venta): 48 filas, detalle en
  proposal. No hay empates en las reglas de IVA (7/8/9 contra 24/28/32).
- **`COD_CUENTA_DESCUENTO` fuera de 4.7** (nivel artículo; en subgrupo y en `ARTICULOS` no hay casos):
  - ATAU-4437 y ATAU-4438, regla 3 -> 4202 (249, IVA). Se corrige.
  - LOCAL-0136 y LOCAL-0138, reglas 1 y 2 -> 548 / 578 (cuentas de venta). Quedan para la contadora: la
    configuración entera de esos dos artículos está corrida.
- **Universos de tepic-test:** `TMP_NCD_UNIVERSO` (1.787) y `TMP_NCP_ASI_UNIVERSO` (1.782), todos en `OK`. Se
  regeneraron por última vez el 2026-12-03, ya con la configuración de la T7112. Los SPs `TMP_NCD_REGENERAR` /
  `TMP_NCP_REGENERAR` siguen creados y válidos: regeneran las filas en `PENDIENTE` a partir de
  `COD_ASIENTO_MOD_ANT`.
- **Ajustes vigentes en prod:** las 19 filas de `TEPIC_AJUSTES_NC_T7013` (`ORIGEN`, `PERIODO`, `COD_ASIENTO`).
  Después de la T7112 coinciden con el cálculo de test (0 diferencias por origen, período y cuenta).

## Goals / Non-Goals

**Goals:**
- Que las NC de bonificación con estos artículos tomen la regla de bonificación.
- Que los asientos regenerados de los universos en tepic-test reflejen esa configuración.
- Tener la corrección de los 19 ajustes calculada y documentada, y los Excel para que la contadora revise el mayor.

**Non-Goals:**
- Tocar tepic-prod (configuración, ajustes o pólizas): es la segunda etapa.
- Corregir LOCAL-0136/0138 o los artículos sin regla de bonificación.
- Cambiar `PROC_GET_CUENTA_X_COND_REGLA` para desempatar: hace lo que dice la configuración.

## Decisions

### D1. `ORDEN` -1 para la regla de bonificación

Es el valor que tienen esas mismas reglas en los otros 147 artículos (26/30/34 con -1). No pisa otras reglas en
-1 del artículo, porque sus condicionales son excluyentes. Las reglas de pago de más 333/334/335 y las de
devolución con -1/-10 tienen condicionales propios.

**Alternativa descartada:** subir la de venta a `ORDEN` 2. Mueve la regla de muchos comprobantes, no solo los de
bonificación, y se aparta de la configuración de los demás artículos.

### D2. `UPDATE` acotado e idempotente

Cada `UPDATE` filtra por regla, artículos, `ES_IVA = 0` y el valor viejo (`ORDEN = 1` o `COD_CUENTA_DESCUENTO =
4202`). Si se repite, afecta 0 filas. Se espera:

| UPDATE | Filas |
|---|---:|
| U1 regla 26 | 8 |
| U2 regla 30 | 8 |
| U3 regla 34 | 9 |
| U4 regla 27 | 12 |
| U5 regla 31 | 11 |
| U6 regla 3, `COD_CUENTA_DESCUENTO` 4202 -> 4781 | 2 |

Si una cantidad no coincide, se para. El inverso (paso 99) vuelve a `ORDEN = 1` / 4202 por las mismas
claves. El script sirve después para prod sin cambios: en la segunda etapa se repite el PRE para confirmar que
las listas coinciden allá.

### D3. Regenerar solo las NC afectadas

El conjunto es: NC de un universo en `OK`, con condicional 20 y con algún artículo de la lista corregida.
Son 59 de #6957 y 10 de #6979. Incluye las 49 + 8 que hoy tienen líneas de venta, y algunas que no cambian
(su artículo empataba en una regla que no aplica a esa NC). Regenerarlas no tiene efecto y deja el conjunto
definido por la configuración, no por el síntoma.

**Alternativa descartada:** regenerar los 3.569 asientos. Da el mismo resultado y tarda mucho más.

Pasos del script 18:
1. Tablas `TMP_T7126_NC` (traza: origen, NC, asiento anterior y nuevo), `TMP_T7126_ASI_ANT` (neto por cuenta,
   copiado de `TMP_NC*_ASI_NUEVO`) y `TMP_T7126_CC_ANT` (neto por cuenta, centro de costo y sucursal, de
   `IMPUTACIONES_DET_MOD` con el signo `IIF(D.DEBE > 0, I.MONTO, -I.MONTO)`, igual que el script 01).
2. Carga del conjunto y de las fotos.
3. Reseteo: `ESTADO = 'PENDIENTE'`, `COD_ASIENTO_MOD_ANT = COD_ASIENTO_MOD_NUEVO`, `COD_ASIENTO_MOD_NUEVO =
   NULL`, y borrado de sus filas en `TMP_NC*_ASI_NUEVO`.
4. `TMP_NCD_REGENERAR(200)` y `TMP_NCP_REGENERAR(200)` hasta `PENDIENTES = 0`.
5. Se completa `TMP_T7126_NC.COD_ASIENTO_NUEVO`.

Se reusan los SPs existentes sin modificarlos, con su `WHEN ANY DO` por NC ya autorizado en la #6957 y la #6979:
una NC que falla queda en `ERROR` sin afectar a las otras. No se crean SPs nuevos. Las tablas `TMP_T7126_*`
son descartables y se borran en el paso 99.

### D4. Corrección = asiento nuevo menos foto anterior, solo sobre el conjunto

Como solo cambian las NC del conjunto, el ajuste nuevo es el ajuste actual más:

`CORR(origen, período, cuenta) = SUM(neto nuevo) - SUM(neto anterior)` sobre las NC del conjunto.

El período es el mes de `FECHA_ASIENTO_CONTABLE`, igual que en la T7013. Lo mismo vale por centro de costo y
sucursal. Lo calcula el script 19 (E-A y E-B).

Controles:
- cada origen y período suma 0;
- la cuenta 4104 no cambia en ninguna NC (el total de la NC es el mismo);
- por cuenta con centro de costo, la suma de E-B es igual a E-A.

Como verificación independiente, se vuelve a correr el script 01 completo (A y B) con los asientos nuevos.
Por cuenta, el ajuste vigente de prod más `CORR` tiene que dar ese resultado (F, contra los 19 asientos de prod,
solo lectura). Esto confirma que la corrección de la segunda etapa deja prod igual al cálculo de test.

### D5. Excel

Python + openpyxl, script en el scratchpad, con el mismo formato que los de la T7013/T7112:

| Archivo | Contenido |
|---|---|
| `6957-ajuste-asientos-nc-dobles-t7126.xlsx` | Ajuste completo recalculado (script 01 A/B, NCD). Hojas: Ajuste mensual, Detalle, Controles, Notas. |
| `6979-ajuste-asientos-nc-desc-prorrateo-t7126.xlsx` | Idem, NCP. |
| `7126-correccion-ajustes-t7013.xlsx` | Hojas: **NC afectadas** (por NC y cuenta: antes, después, diferencia), **Corrección por ajuste** (origen, período, cuenta: ajuste vigente en prod, corrección, ajuste nuevo), **Centros de costo** (E-B), **Configuración** (las 50 filas, antes y después) y **Notas**. |

Los Excel de la T7013 y la T7112 no se modifican.

## Scripts

En `db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/`, siguiendo la numeración:

| Script | Base | Contenido |
|---|---|---|
| `config-17-orden-reglas-bonif.sql` | test (prod en la segunda etapa) | PRE, U1 a U6, POST e inverso. |
| `tepic-test-18-regenerar-afectadas.sql` | test | Tablas `TMP_T7126_*`, carga, fotos, reseteo, ejecución, cierre y 99 (`DROP`). |
| `tepic-test-19-calcular-correccion.sql` | test (F en prod) | Solo lectura: C (controles), E-A / E-B (corrección), F (prod). |

Como en la T7013/T7112, van por `firebird-clientes` con `base` explícito y ok del desarrollador, fuera de
`pendientes/`: tepic-test es una base de cliente. Cada sentencia que escribe lleva `change:
"apt-tarea-7126-orden-reglas-bonif"`.

## Risks / Trade-offs

- **[El `CREATE TABLE` o el `UPDATE` los rechaza `validateSql`]** -> se corren a mano (IBExpert), igual que los
  scripts de la #6957. No se reescriben.
- **[Una NC queda en `ERROR` al regenerar]** -> se revisa `SALIDO` y se reintenta (pasa a `PENDIENTE`). Si
  persiste, se excluye del cálculo y se anota en el Excel.
- **[La regeneración cambia algo más que las cuentas de bonificación]** (por ejemplo, porque cambió otra
  configuración desde el 03/12) -> el control C muestra todas las cuentas que cambian por NC. Si aparece algo
  ajeno a la bonificación, se para y se revisa con el desarrollador.
- **[Diferencia entre la configuración de test y la de prod en 27/31]** -> se verifica en la segunda etapa con el
  PRE del script 17 en prod.
- **[Sin vuelta atrás exacta de la regeneración]** -> es una copia de análisis. Con el inverso del 17 y otra
  regeneración se vuelve al estado anterior; además, las fotos `TMP_T7126_*_ANT` quedan hasta el paso 99.

## Migration Plan

1. Con ok, `config-17` en tepic-test.
2. Con ok, `tepic-test-18` pasos 1 a 3. Después, la regeneración (paso 4) y el cierre (paso 5).
3. `tepic-test-19` y script 01 (solo lectura). Con eso se arman los 3 Excel y el documento del análisis.
4. Entrega a la contadora. Con su ok, la segunda etapa: `config-17` en prod y corrección de los 19 ajustes y
   sus pólizas con la corrección E, en otro change o actualizando este con `jkmate-update`.
5. Los objetos `TMP_T7126_*` se borran con el paso 99 cuando la segunda etapa ya no los necesite. Son de
   tepic-test, no de prod: no van a `apt-limpieza-fin-excepcion-tepic-prod`.
