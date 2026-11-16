# Design

## Context

Ver proposal.md (Why). El circuito vive en la base. El formulario arma `SEMI_PAGOS_MOSTRADOR`, con el `DESCUENTO`
por cuota y con impuestos, y llama a `setProcesarPagosYF` -> `PROC_PROCESAR_PAGOS_YF`.

Orden actual de `PROC_PROCESAR_PAGOS_YF` (igual en tepic-prod y DESARROLLO):

```
1. flags FACTURAR / NOTA_CREDITO / NOTA_DEBITO / PAGO_PARCIAL, movimiento de fondos, saldos a favor
2. NC   -> PROC_PROCESAR_PAGOS_YF_GENNC  (-> PROC_PROCESAR_PAGOS_YF_NCCUOTA)
3. ND   -> PROC_PROCESAR_PAGOS_YF_GENND
4. pago parcial (CUOTAS / CUOTAS_PERIODICAS, pagos nuevos por el saldo)
5. factura -> PROC_CREAR_FACT_DE_TALON_TRANS + PROC_PROCESAR_PAGOS_YF_DET_COMP
   (DET_COMP mete el descuento de las cuotas sin factura en la factura: PROC_INSERT_DETCOMP_DESC_XDETFI)
6. cargos (CARGOS_ACTUALIZAR_COMPROBANTES / CARGAR_RECARGOS_DESCUENTOS), usa NRO_COMPROBANTE_NC
7. imputación del movimiento de fondos en las cuotas (graba la factura nueva en CUOTAS)
8. NC: CUOTAS.DESCUENTO = 0 en las cuotas que ya tenían factura;  ND: GASTOS/PUNITORIO = 0
```

Rama general actual de `GENNC`:

- Agrupa por factura de origen (`LEFT JOIN`, sin filtrar cuotas sin factura).
- Toma el `FIRST 1` artículo de la factura.
- Inserta una línea por factura con `PROC_INSERT_DETALLE_COMPROBANTE`.
- Llama a `NCCUOTA` con `SEPARAR_IVA = 1`, así que solo registra el pago NC de cuotas cuya factura es de un tipo
  con `IVA_VENTAS = 1`.

## Goals / Non-Goals

**Goals:**
- Partir de la versión de tepic-prod de cada SP del circuito. Los cambios de este change se escriben sobre ella,
  en scripts separados de la copia textual, para que el diff sea revisable.
- Que la lógica del reparto viva en un solo lugar reutilizable (un privado).
- Mantener la firma pública de `PROC_PROCESAR_PAGOS_YF`: el webservice y el JS no cambian.

**Non-Goals:**
- Rama `PRJ_PARQUES_DE_CHILE` de `GENNC`.
- Reparto del descuento dentro de la factura (`PROC_INSERT_DETCOMP_DESC_XDETFI`): se sincroniza tal cual.
- ND, pago parcial y cargos: no cambian.

## Decisions

### 1. Sincronizar primero, cambiar después (scripts 01-13, después 14-18)

Los scripts 01-12 llevan a DESARROLLO la versión textual de tepic-prod. El 13 restaura `COD_PROPUESTA_CUOTAS`.
Los scripts 14-18 aplican este change.

- **Alternativa descartada**: un solo `CREATE OR ALTER` por SP con todo junto. Sería más corto, pero mezcla "lo
  que ya corre en el cliente" con "lo nuevo" y hace imposible revisar el cambio real.
- **Excepción a la copia textual**: `PROC_INSERT_DETCOMP` declara `TEXTO_DETALLE = NULL`. En DESARROLLO lo llama
  `PROC_GEN_FACTURA_CONVENIO_CTACT` con 7 argumentos; en tepic-prod ese SP ya pasa 8.
- **Verificación**: después de aplicar, el fuente de cada SP sincronizado (01-12) tiene que coincidir con el de
  tepic-prod. Se compara con `HASH(REPLACE(RDB$PROCEDURE_SOURCE, ASCII_CHAR(13), ''))` en las dos bases.
  `PROC_INSERT_DETCOMP` coincide en el cuerpo; su encabezado difiere solo por el `DEFAULT`.

### 2. Reparto en un privado nuevo `PRV_INS_DET_NC_DESC_PRORR`

Firma: `(P_COD_TALONARIO_NC, P_NRO_COMPROBANTE_NC, P_COD_TALONARIO_FAC, P_NRO_COMPROBANTE_FAC, P_DESCUENTO,
P_COD_PROPUESTA, P_COD_CAT_IVA, P_COD_ARTICULO_DEFECTO)`. Son 29 caracteres de nombre y no tiene salida.

```
base = SUM(TOTAL) de DET_COMPROBANTES de la factura con TOTAL > 0
por cada línea con TOTAL > 0, ORDER BY ORDEN:
   si no es la última:  d = ROUND(P_DESCUENTO * TOTAL / base, 2);  acumulado += d
   si es la última:     d = P_DESCUENTO - acumulado
   si d <> 0: EXECUTE PROCEDURE PROC_INSERT_DETALLE_COMPROBANTE(NC, COD_ARTICULO de la línea, d, P_COD_PROPUESTA, 1, P_COD_CAT_IVA)
sin líneas con TOTAL > 0 (resguardo): una línea con P_COD_ARTICULO_DEFECTO por P_DESCUENTO
sin P_COD_ARTICULO_DEFECTO en ese caso: EXCEPTION EX_NC_DESC_SIN_CONCEPTOS
```

- Es privado (lo llama `GENNC` dentro de la transacción), así que señaliza error con excepción y no lleva el
  contrato `RESULTADO`/`MENSAJE_ERROR`.
- Los impuestos los calcula `PROC_INSERT_DETALLE_COMPROBANTE` -> `JKMT_TOTAL_IMP_ART` con la categoría de IVA del
  cliente. El usuario lo eligió frente a copiar las alícuotas de `DET_COMPROBANTES_ALICUOTAS` de la factura de
  origen.
- **Alternativa descartada**: reutilizar `PROC_INSERT_DETCOMP_DESC_XDETFI`. Escribe en
  `DET_COMPROBANTES_DESCUENTOS` (es un descuento dentro de la factura, no un concepto de NC), depende de
  `SEMI_FILTRO_ART_DET_COMP` y no ajusta el redondeo.

### 3. Factura antes que NC en `PROC_PROCESAR_PAGOS_YF`

El bloque NC (paso 2) se mueve entre la factura (paso 5) y los cargos (paso 6).

- Los cargos usan `NRO_COMPROBANTE_NC`, así que la NC tiene que existir antes que ellos.
- La ND queda donde está.
- El pago parcial no depende de la NC. Con el cambio, el número de pago nuevo (`MAX(PAGO)+1`) que toman el pago
  parcial y `NCCUOTA` se invierte, y eso no tiene efecto funcional.

Flag nuevo en `PROC_PROCESAR_PAGOS_YF`: `DESCUENTO_EN_NC = 1` cuando `GENERA_NOTA_CRED = 1` y la instalación **no**
tiene `PRJ_PARQUES_DE_CHILE`.

- Con el flag, `DET_COMP` no mete el descuento en la factura y la NC lo cubre.
- En Parques de Chile, `GENNC` ignora las cuotas sin factura previa. Si se activara el flag allí, el descuento se
  perdería. Sin el flag, Parques de Chile queda como hoy.

Detalles que acompañan el cambio de orden:

- `IMPORTE_FACTURAR` suma `CANCELA + DESCUENTO` cuando el flag está activo. Si no, una cuota descontada al 100 %
  no emitiría factura y la NC se quedaría sin factura de origen.
- `GENNC` recibe `COD_PROPUESTA_CUOTAS`, la misma propuesta que la factura, en lugar del parámetro de entrada
  `:COD_PROPUESTA`.
- Si `GENNC` no generó NC (todas las cuotas con descuento quedaron en la factura), `NOTA_CREDITO` pasa a 0. Así
  los cargos y el `DESCUENTO = 0` no actúan sobre una NC inexistente.

### 4. Parámetros nuevos con `DEFAULT`, al final de la firma

| SP | Parámetro nuevo | Uso |
|---|---|---|
| `PROC_PROCESAR_PAGOS_YF_DET_COMP` | `P_DESCUENTO_EN_NC SMALLINT = 0` | Con 1, no llama a `PROC_INSERT_DETCOMP_DESC_XDETFI` ni graba `CUOTAS`/`CUOTAS_PERIODICAS.DESCUENTO` (todas las ramas). |
| `PROC_PROCESAR_PAGOS_YF_GENNC` | `P_COD_TALONARIO_FAC INTEGER = NULL`, `P_NRO_COMPROBANTE_FAC VARCHAR(15) = NULL`, `P_DESCUENTO_EN_NC SMALLINT = 0` | La factura de origen de una cuota sin factura es la emitida en la corrida, solo si `P_DESCUENTO_EN_NC = 1`. |
| `PROC_PROCESAR_PAGOS_YF_NCCUOTA` | `P_COD_TALONARIO_FAC INTEGER = NULL`, `P_NRO_COMPROBANTE_FAC VARCHAR(15) = NULL` | Mismo criterio para encontrar las cuotas: `COALESCE(S.COD_TALONARIO_FACTURACION, :P_COD_TALONARIO_FAC)`. |

- Los tres tienen un único llamador, que se actualiza en este change.
- El `DEFAULT` hace que la versión vieja del llamador siga compilando mientras se aplican los scripts en orden.

### 5. Rama general de `GENNC` reescrita

```
factura de origen de cada cuota con DESCUENTO > 0 =
   S.COD_TALONARIO_FACTURACION / S.NRO_COMPROBANTE_FACTURACION, o
   la factura de la corrida si S.NRO_COMPROBANTE_FACTURACION IS NULL y P_DESCUENTO_EN_NC = 1
   (cuotas sin factura y sin el flag quedan afuera: su descuento va en la factura)
si no hay ninguna: no se crea NC (NRO_COMPROBANTE_NC_SAL queda NULL)
crear la NC (PROC_CREAR_FACT_DE_TALON_TRANS con PCOD_TALONARIO_NC / PCOD_TIPO_COMPROBANTE_NC)
FOR factura de origen, SUM(DESCUENTO) GROUP BY factura:
   PRV_INS_DET_NC_DESC_PRORR(NC, factura, suma, COD_PROPUESTA, PCOD_CAT_IVA, COD_ARTICULO_NOTA_CREDITO)
PROC_ACT_TOTAL_COMPRO_DE_DET(NC)
sucursal: TABLA1 = 'CUOTAS' -> CREDITOS; si no -> CONFIG_CUOTAS_PERIODICAS
NCCUOTA(..., SEPARAR_IVA = 2, P_COD_TALONARIO_FAC, P_NRO_COMPROBANTE_FAC)
```

- `SEPARAR_IVA = 2` (todas) reemplaza al 1 que se usa hoy, para que cada cuota que tiene líneas en la NC tenga su
  pago NC. Hoy, una cuota cuya factura es de un tipo con `IVA_VENTAS = 0` entra en las líneas pero no en
  `CUOTAS`.
- El agrupamiento ya no incluye `CODIGO`/`TABLA`: el reparto es por factura.
- Se elimina el fallback `FIRST 1` sin `ORDER BY` y la búsqueda de artículo en plan / cuota periódica (con
  `:CODIGO` mal puesto). Con la factura siempre presente no hacen falta, y el resguardo es
  `P_COD_ARTICULO_DEFECTO`.
- `COD_ARTICULO_NOTA_CREDITO` deja de ser obligatorio cuando todas las facturas tienen conceptos: el error
  `'FALTA EL PARAMETRO COD_ARTICULO_NOTA_CREDITO'` pasa a darse solo si hace falta el resguardo. Lo detecta el
  privado con su excepción, que se captura en `GENNC` y se devuelve en `ERROR` como hasta ahora.

### 6. `DESCUENTO = 0` del pago imputado

El paso 8 de `PROC_PROCESAR_PAGOS_YF` hoy pone `DESCUENTO = 0` solo si `S.NRO_COMPROBANTE_FACTURACION IS NOT NULL`.
Pasa a hacerlo también cuando `:DESCUENTO_EN_NC = 1` y la cuota tiene `DESCUENTO > 0`. Así queda un solo pago con
el descuento: el de la NC, que inserta `NCCUOTA`.

### 7. Restauración de `COD_PROPUESTA_CUOTAS` y encabezado

- El script 13 vuelve a agregar, antes del `UPDATE MOVIMIENTOS_FONDOS`, el bloque de cálculo de
  `aplicados/20260922-movimiento-fondo-propuesta.sql` (líneas 304-330).
- El encabezado de `pendientes/encabezado-procesar-pagos-yf.sql` ya está en la base: la versión vigente tiene las
  dos entradas del 2026-09-22. Por eso ese script queda reemplazado.
- El 18 suma su propia entrada de "Ultima modificacion".

## Risks / Trade-offs

- [`PROC_INSERT_DETALLE_COMPROBANTE` y `PROC_ACT_TOTAL_COMPRO_DE_DET` cambian para unos 50 SPs de facturación de
  DESARROLLO] -> Es la versión que ya corre en tepic-prod y Plenitud. La task de prueba incluye una factura fuera
  de Imputación y Facturación para comparar totales antes y después.
- [Las 5 dependencias nuevas de `DET_COMP` podrían arrastrar otras que falten] -> Antes de escribir los scripts se
  verificó su existencia en DESARROLLO. Si aparece algo más al aplicar, la ejecución se detiene en el primer error
  y el rollback está en `rollback/`.
- [Redondeo: la última línea puede quedar con unos centavos de más o de menos respecto de su proporción exacta]
  -> Así está especificado: el total de la NC tiene que cerrar exacto.
- [Cambio de orden factura/NC en el procedure central de cobranza] -> Misma firma. Los pasos que dependían del
  orden (cargos con `NRO_COMPROBANTE_NC`) siguen después de la NC. Prueba manual de las tres combinaciones del spec
  más pago parcial con descuento.
- [`pendientes/encabezado-procesar-pagos-yf.sql` del change de propuesta queda reemplazado] -> Se descarta al
  aplicar el 13 y se anota en el `tasks.md` de ese change.
- [La base es tepic-prod y no plenitud-prod, que no estuvo accesible] -> Se usó la copia local de Plenitud del
  2026-08-15: todo lo que difiere es más viejo que tepic-prod.

## Migration Plan

1. Aplicar 01-18 en orden en DESARROLLO (`jkmate-apply`, con confirmación). Cada SP modificado tiene su respaldo en
   `rollback/`.
2. Verificar los hashes de 01-12 contra tepic-prod y probar las combinaciones del spec.
3. Rollback: aplicar los respaldos en orden inverso (18 -> 01).
   - Para 14-18 el estado previo es el resultado de 10-13; si hay que volver a ese punto, se reaplican esos
     scripts.
   - Los SPs nuevos se eliminan con el `DROP` de su encabezado.
4. Llevar a clientes: lo sube `jkmate-archive` al repositorio central de migraciones. En tepic-prod los scripts
   01-12 no cambian nada, salvo el `DEFAULT` de `PROC_INSERT_DETCOMP`.
