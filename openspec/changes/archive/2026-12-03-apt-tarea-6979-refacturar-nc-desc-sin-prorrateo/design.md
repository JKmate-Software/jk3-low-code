# Design

## Context

Ver proposal.md (Why). Estado relevado el 2026-11-26 en tepic-prod (solo lectura):

- **La NC por descuento se vincula a su factura de origen por `CUOTAS`, no por `COMPROBANTES.*_ASOCIADO_1`.**
  - La fila de descuento tiene `MONTO = 0`, `DESCUENTO > 0` y la NC en `*_FACTURACION`.
  - La fila hermana es la que tiene el mismo `COD_CREDITO`, `CUOTA` y `COD_MOVIMIENTO_FONDO`, con
    `MONTO > 0`, y lleva la factura en `*_FACTURACION`.

  Ejemplo:

  | Fila | `PAGO` | Importe | Comprobante en `*_FACTURACION` |
  |---|---|---|---|
  | Pagada | 1 | `MONTO` 2.505,42 | F-0001-90003103 |
  | Descuento | 2 | `DESCUENTO` 125,27 | N-0001-00006499 |

  Las dos son del crédito 147662, cuota 7, movimiento 717683. En este caso `CREDITOS.NUMERO_FACTURA` es la
  misma F-0001-90003103.
- **El circuito vigente reparte por factura.** `PROC_PROCESAR_PAGOS_YF_GENNC` agrupa los descuentos de la
  transacción por factura de origen y llama a `PRV_INS_DET_NC_DESC_PRORR` una vez por factura. Una NC
  puede tener varias facturas de origen.
- **`PRV_INS_DET_NC_DESC_PRORR` reparte el descuento con impuestos en proporción al `TOTAL` de cada
  concepto con `TOTAL > 0`, por acumulado redondeado a 2 decimales.** La última línea toma la diferencia.
  Las líneas de importe 0 no se insertan.
- **Antecedente de la #6957 (`JKMT_REGENERAR_NC_DOBLES_MALAS`).** Una NC timbrada se reemplaza por una
  copia con número nuevo:
  - `PROC_COPIAR_COMPROBANTE_COEF`;
  - cancelación con motivo 01 y reemplazo;
  - `ASIENTOS_MODULOS`, `CUOTAS`, `CONTRATOS` y `SERVICIO_SEPELIO_ENTIDADES` pasan a la nueva.

  Una NC sin timbrar se corrige en el lugar. El detalle se rearmaba con `JKMT_ARREGLAR_DETCOMP_NC`, que no
  redondea. Además ese SP toma como origen `CREDITOS.NUMERO_FACTURA` y usa `COD_CAT_IVA` del cliente.
- **Límite del MCP.** En la #6957, `validateSql` de `firebird-clientes` bloqueó el `CREATE PROCEDURE` con
  `INSERT`/`DELETE`, y el DDL de los SPs lo corrió el desarrollador a mano. Las ejecuciones
  (`SELECT ... FROM TMP_*`) sí pasan por el MCP.

## Goals / Non-Goals

**Goals:**
- Universo reproducible: lo genera un SP sobre los datos, y la clasificación de cada NC queda en
  `TMP_NCP_UNIVERSO` para revisarla.
- Refacturar sin cambiar el total ni la fecha contable de ninguna NC y sin tocar `ASIENTOS`/`DET_ASIENTOS`.
- Probar la refacturación completa en una copia antes de correrla en prod.

**Non-Goals:**
- Corregir el importe de las NC con doble descuento de 2025: se relevan y quedan con su categoría.
- Corregir las NC del universo de la #6957 ni el circuito de generación.
- Cancelar o timbrar por fuera del circuito habitual.

## Decisions

**D1. Una NC está mal si su detalle por artículo no coincide con el reparto esperado.**
- **Reparto esperado:** el mismo cálculo de `PRV_INS_DET_NC_DESC_PRORR`, factura por factura de origen,
  con el descuento de las cuotas de cada una.
- **Comparación:** `SUM(ABS(esperado − actual))` por artículo, con tolerancia 0,005, solo para absorber la
  representación decimal. El reparto por acumulado es exacto, así que no hace falta una tolerancia de
  redondeo.
- **Las facturas con un solo concepto también se revisan:** `FIRST 1` sin `TOTAL > 0` pudo tomar una
  línea en 0 o negativa.
- **Alternativa descartada:** marcar como malas las NC con una línea y factura de varios conceptos. Se
  pierden los casos de artículo equivocado y las NC con varias facturas.

**D2. Factura de origen: la cuota hermana (`MONTO > 0`) en el mismo crédito, cuota y movimiento de fondo.**
- Es el criterio del circuito vigente, que usa `SEMI_PAGOS_MOSTRADOR.NRO_COMPROBANTE_FACTURACION`.
- Si no hay cuota hermana, se usa `CREDITOS.COD_TALONARIO_FACTURA`/`NUMERO_FACTURA` y se registra
  `ORIGEN_TIPO = 'CREDITO'`.
- Si hay más de una factura distinta para la misma fila de descuento, la NC queda `ORIGEN_AMBIGUO` y no se
  refactura.

**D3. Categorías del relevamiento (`TMP_NCP_UNIVERSO.CATEGORIA`), en orden de precedencia.**

| Categoría | Condición | ¿Se refactura? |
|---|---|---|
| `EXCL_NCDOBLES` | La NC figura en `TEPIC_NCDOBLES_REHACER` (original, nueva o reemplazo) | No |
| `EXCL_CANCELADA` | Está en `COMPROBANTES_CANCELADOS` o tiene `FECHA_CANCELACION` | No |
| `SIN_ORIGEN` | No hay factura de origen o falta una | No |
| `ORIGEN_AMBIGUO` | Ver D2 | No |
| `TOTAL_DISTINTO` | `TOTAL` de la NC ≠ suma de los descuentos de sus cuotas (> 0,005) | No |
| `DOBLE_DESC` | Una factura de origen tiene renglones con `TOTAL < 0` (descuento dentro de la factura) | No |
| `OK` | Diferencia ≤ 0,005 | No |
| `MAL_IVA` | Mal y la factura de origen mezcla conceptos con y sin IVA | Sí |
| `MAL_REPARTO` | Mal, sin mezcla de tasas | Sí |

- **Las anuladas no entran.** El relevamiento solo toma `COMPROBANTES.ANULADO = 0`.
- **`DOBLE_DESC` se valida contra los 12 casos conocidos de ene–sep/2025.** Si la cantidad no coincide,
  se revisa el criterio antes de seguir.

**D4. Orden: relevar en prod → ensayar en la copia → refacturar en prod.**
- La tarea planteaba refacturar en prod y después comparar en la copia. Ensayar primero en la copia tiene
  dos ventajas:
  - la comparación de asientos (el entregable de la contadora) no depende de la refacturación en prod;
  - el SP de refacturación se prueba completo (totales, alícuotas a 2 decimales, revinculación) sobre datos
    reales antes de tocar prod.
- La copia necesita los SPs del relevamiento y de la refacturación (scripts 01 y 02) y corre las mismas
  ejecuciones. Antes de refacturar en prod se vuelve a correr el relevamiento ahí: si el universo cambió,
  se compara contra el validado.

**D5. Refacturación (`TMP_NCP_REFACTURAR`), una NC por vez y en tandas.**
- **NC timbrada (UUID en `TIMBRADOS_XML_WS`):**
  1. Número nuevo con `PROC_GET_PROX_NRO_COMPROB_GEN` y copia con `PROC_COPIAR_COMPROBANTE_COEF`
     (coeficiente 1).
  2. Se borra el detalle de la copia y se rearma con `PRV_INS_DET_NC_DESC_PRORR`:
     - una llamada por factura de origen (`TMP_NCP_ORIGEN`);
     - `COD_PROPUESTA` de la NC;
     - `COD_CAT_IVA` del cliente, como `JKMT_ARREGLAR_DETCOMP_NC`.
  3. Se recalcula el total con `PROC_ACT_TOTAL_COMPRO_DE_DET`. Después, cada alícuota de IVA de la NC toma
     el `IVA_DISCRIMINADO` de su renglón, con el mismo criterio que la corrección de la #6957.
     - **Por qué:** agregado el 2026-11-26, después del ensayo. `PRV_INS_DET_NC_DESC_PRORR`, vía el cálculo de
       impuestos por renglón, graba alícuotas con 3 decimales; en la NC testigo saltó el control.
     - **No es solo de este change:** el circuito vigente hace lo mismo. Hay 8 NC del 26/11 con 3 decimales,
       y una (N-0004-00002435) no cuadraba con su IVA.
  4. Cabecera de la nueva:
     - copia los datos CFDI de la original;
     - `FECHA = CURRENT_DATE`;
     - `FECHA_CONTABLE` = `FECHA_CONTABLE` de la original (o su `FECHA`, si es nula), para que el asiento
       siga en su mes;
     - `COD_USUARIO = P_COD_USUARIO`.
  5. La original queda en `COMPROBANTES_CANCELADOS` con motivo 01, `UUID_ANT` y reemplazo = la nueva, y con
     `ANULADO = 1`.
  6. `ASIENTOS_MODULOS`, `CUOTAS`, `CONTRATOS` y `SERVICIO_SEPELIO_ENTIDADES` pasan a la nueva, como en
     `JKMT_REGENERAR_NC_DOBLES_MALAS`.
- **NC sin timbrar:** se corrige el detalle en el lugar (pasos 2 y 3).
- **Controles por NC, antes de seguir:**
  - total nuevo = total original (±0,005);
  - ninguna alícuota con más de 2 decimales;
  - `ROUND(SUM(alícuotas de IVA), 2) = COMPROBANTES.IVA`.

  Si alguno falla, `EXCEPTION TMP_EX_NCP_CONTROL` con el número de la NC.
- **Sin `WHEN ... DO`** (firebird-conventions). Una NC con error deshace toda la tanda (undo automático) y
  el mensaje la identifica. Se excluye (`ESTADO = 'EXCLUIDA'` en `TEPIC_NCDESC_REHACER`) y se repite la
  tanda. Por eso las tandas son chicas: 50 por defecto, se ajusta tras la prueba.
- **Traza en `TEPIC_NCDESC_REHACER`:**
  - NC original y nueva;
  - total antes y después;
  - asiento de módulo y contable;
  - `ASOCIADO_1` previo de la original;
  - `PASO` (`SUSTITUCION` / `EN_LUGAR`);
  - `ESTADO`, usuario y fecha.

  Esa tabla también es la base del rollback.

**D6. Rollback: `TMP_NCP_REVERTIR`, solo mientras la NC nueva no esté timbrada.** Revierte una NC:

- devuelve `CUOTAS`, `CONTRATOS`, `SERVICIO_SEPELIO_ENTIDADES` y `ASIENTOS_MODULOS` a la original;
- restaura su `ASOCIADO_1`;
- borra su fila de `COMPROBANTES_CANCELADOS` y pone `ANULADO = 0`;
- deja la nueva con `ANULADO = 1`.

Con la nueva ya timbrada no hay rollback por datos: se resuelve con una nueva sustitución. Para las
corregidas en el lugar (`EN_LUGAR`) no hay rollback automático: son pocas y se rehacen con el reparto viejo
si hiciera falta. El riesgo es bajo porque se prueban antes en la copia.

**D7. Comparación de asientos: los scripts de la #6957 adaptados (`tepic-copia-03`/`04`).**
- **Universo:** `TEPIC_NCDESC_REHACER` con `ESTADO = 'OK'` en la copia.
- **Como está:** el asiento contable vigente de cada NC, que es el mismo de la original porque
  `ASIENTOS_MODULOS` solo cambia de NC.
- **Como debió ser:** el asiento de módulo regenerado con `GENERAR_ASIENTO_COMPROBANTE` sobre la NC
  refacturada.
- **Neto por cuenta** y período = mes del asiento contable vigente. Los dos totales son iguales, así que el
  ajuste solo mueve entre cuentas (ventas por concepto e IVA).
- `TMP_NCP_REGENERAR` mantiene el `WHEN ANY DO` por NC que el desarrollador autorizó en la #6957 para el
  mismo SP: corre solo en la copia y deja `ESTADO = 'ERROR'` sin cortar la tanda. **Hay que confirmar la
  excepción para este change** (task 4.2).

**D8. Ejecución.**
- **DDL** (tablas, excepción, SPs): con ok por script, lo intenta el agente con `firebird-clientes` y el
  parámetro `change`. Si `validateSql` lo rechaza, no se reescribe: lo corre el desarrollador a mano y
  confirma.
- **Ejecuciones de SPs y consultas:** las corre el agente por MCP, con `change` en las que escriben datos
  en prod.
- **Recorridos largos:** cuando son pesados (el relevamiento de un año entero), se corren por mes. Si un
  mes tarda demasiado, el desarrollador lo corre en SQLHammer.

## Risks / Trade-offs

- **[El universo de `SIN_ORIGEN`/`ORIGEN_AMBIGUO` puede ser grande, por cuotas periódicas sin
  `COD_CREDITO` o por pagos parciales]** → el relevamiento las cuenta aparte. Si son muchas, se revisa D2
  con el desarrollador antes de validar (task 2.2).
- **[`PROC_COPIAR_COMPROBANTE_COEF` copia campos que la NC nueva no debería heredar, como el UUID]** → la
  prueba de 3.1 revisa la cabecera completa de 3 NC contra la original.
- **[Volumen de timbrado y cancelación (~1.176 CFDI)]** → se refactura por período en tandas, y entre
  período y período se controla la cola de timbrado y los rechazos (task 5.3). Si el receptor tiene que
  aceptar la cancelación, queda pendiente en el SAT: se informa como pendiente, sin bloquear.
- **[Un rechazo del PAC en una NC nueva]** → los controles de D5 cubren las causas conocidas
  (CFDI40119/40221). Si aparece otra, se corrige esa NC antes de seguir con el período.
- **[Las cuentas del asiento regenerado salen de la configuración actual de reglas y artículos]** → igual
  que en la #6957: se avisa en la hoja Notas del Excel para que la contadora revise las cuentas nuevas.
- **[Objetos `TMP_` en prod]** → se anotan en `apt-limpieza-fin-excepcion-tepic-prod/objetos-a-borrar.md`.
  `TEPIC_NCDESC_REHACER` queda como traza, igual que `TEPIC_NCDOBLES_REHACER`.

## Migration Plan

Relevamiento (prod) → validación del desarrollador → ensayo y comparación (copia) → Excel → refacturación
por período (prod) → control de timbrado y cancelaciones. Rollback: `TMP_NCP_REVERTIR` mientras la NC nueva
no esté timbrada (D6).

## Open Questions

- Tamaño de la tanda y cantidad de períodos por corrida en prod: se decide con el tiempo medido en la copia
  (task 3.1).
