# Actualización de carga, pago y reversión de proveedores en Oasis Norte

**Tarea JKmate:** #7067 · **Ticket JKmate:** #70792 · **Change:** `ap-tarea-7067-actualizacion-pagos-reversion-oasis`
**Bases comparadas:** DESARROLLO (`firebird-desarrollo`) contra la copia `oasis` del 17/09/2026
(`firebird-clientes`). **Script candidato:** `workspace/T-70792/20261207 - Pago a proveedor.sql`
(4.713 líneas, export de migraciones del 09/09 al 07/12/2026 para `ordenescompra`,
`pagoaproveedores` y `RevertirMovimientosFondos`).
**Estado del documento:** completo para la planificación del despliegue.

## 1. Resumen

- **De los 3 problemas del ticket, ninguno lo deja la versión actual del SP de reversión de Oasis.**
  `PROC_SET_REVERTIR_MOV_FONDO_JK3` de Oasis ya desimputa las cuotas pagadas con el movimiento
  (`PROC_DESIMPUTAR_CUOTA_PROV`) y borra los `SALDOS_A_FAVOR_PROV` que generó. De las 10 reversiones
  de pagos a proveedor que hay en Oasis, 8 quedaron limpias. Las 2 que no:
  - **Crédito 3993** (MATERIALES FTP S.A.): el pago 234418 se revirtió el 10/09/2025 (234620), pero
    la factura del crédito (`COD_COMPROBANTE_PROVEEDOR` 37698) **se cargó el 03/10/2025 15:20**, y la
    cuota 1 pago 1 quedó cancelada con 234418 y `FECHA_PAGO` 03/10/2025. La cuota se imputó con un pago
    ya revertido **después** de la reversión, al cargar la factura.
  - **Saldo a favor 137** (SPINELLI ALBERTO SA, 1.038.180, movimiento 245176 revertido por 245179 el
    07/04/2026): por el orden del generador se creó **entre el 12/05/2026 17:02** (saldo 136, nota
    de crédito 38110 cargada a esa hora) **y el 13/07/2026** (saldo 138). La reversión lo borró y otro
    proceso lo volvió a crear más de un mes después.
  - En los dos casos, ningún proceso que imputa o recalcula saldos a favor controla
    `MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_REVERTIDO`, ni en Oasis ni en DESARROLLO. **Actualizar Oasis
    no evita que vuelvan a aparecer**: queda como change nuevo (sección 8).
- **×100**: 9 créditos de una sola cuota (`COD_CONDICION_COMPRA` 2, tipo 74, con decimales) tienen
  `MONTO_CUOTA` = `MONTO` × 100. **Causa confirmada**: entre el 22/07/2025 y el 07/09/2026 el
  formulario `ordenescompra` de Oasis mandaba la cuota por `formatearNumero`, que borra el punto decimal
  cuando el valor no viene con formato visual. La versión actual de Oasis (07/09/2026) ya no lo hace;
  falta corregir los datos (sección 3).
- **El script candidato no corre tal cual en Oasis**: llama a `EJECUTAR_SP_SI_EXISTE` (no existe), altera
  `COMPROBANTES_PROVEEDORES.CDC` (no existe) y trae un bloque de Colombia (DIAN) que no hace falta.
  Con 4 correcciones (sección 4) deja todos los SPs que crea o modifica compilables con el esquema de
  Oasis.
- **Huecos** (difieren en Oasis y ningún script del export los cubre): la imputación de comprobantes
  de compras (`PROC_GUARDAR_IMP_CUOTASPROV`, `GET_TOTAL_PENDIENTE_IMPUTAR`), parte del pago
  (`PROC_UPD_PAGOS_PROVEEDORES`, `PROC_GET_TOTAL_SEMI_PAGOS_PROV`, `PROC_PAGO_CREDITOS_PROVEED`) y de
  la reversión (`PROC_SET_REVERTIR_MOV_FOCUO_JK3`). Ninguno es bloqueante para el ticket (sección 8).
- **Orden recomendado**: script candidato corregido, formularios por el VCS, y recién después la
  corrección de datos con `correccion_saldos_proveedores` (sección 5).

## 2. Tabla de objetos

Comparación de la fuente (`RDB$PROCEDURE_SOURCE` / `RDB$TRIGGER_SOURCE`) sin espacios, saltos de línea ni
acentos, y de la firma de parámetros. **Ref.** = versión de referencia según D2: *cand.* = última versión
del script candidato (líneas del archivo); *DESA* = DESARROLLO (no hay script central). **Clasif.**:
*Corrige* (el problema del ticket), *Otro* (otro cambio), *Formato*.

### 2.1 Carga de comprobantes de proveedor

| Objeto | Oasis vs DESA | Clasif. | Qué cambia | Ref. / script |
|---|---|---|---|---|
| `PROC_INSERT_SEMI_CUOTAS_PROV` | Igual | — | — | — |
| `LIST_FINANCIAR_CREDITO_PROV` (`GetPlanCuotas`) | Igual | — | `MONTO_CUOTA = TOTAL / CANT_CUOTAS` | — |
| `PROC_GUARDAR_SEMI_COMPPROVEEDOR` | Difiere | Otro | Valida y aplica la imputación de NC a facturas (ticket 73367), convierte a moneda local (74481), graba `CODIGO_QR`/`CDC` desde `TMP_COMP_PROV_CAB` y la marca `FINALIZADO` (carga masiva XML). Copia las cuotas igual que hoy. | cand. v3, l. 2822-3285 ("CARGA MASIVA XML", 05/11). DESA atrasado: no tiene QR/CDC. |
| `PROC_SET_SEMICRECUOPROV_JK3` | Difiere | Otro | La imputación se factoriza en `PRV_IMPUTAR_CUOTA_PROV` (73367); misma lógica. | cand. l. 648-859 = DESA |
| `PRV_IMPUTAR_CUOTA_PROV`, `PRV_VAL_IMPUT_NC_PROV`, `PRV_APLICAR_IMPUT_NC_PROV`, `PROC_INS_SEMI_IMPUT_NC_PROV`, `PROC_SET_SEMI_IMPUT_NC_PROV`, `PROC_LIST_SEMI_IMPUT_NC_PROV` | Faltan en Oasis | Otro | Imputación de NC a varias facturas (73367). | cand. "NC Proveedor" (28/09) = DESA |
| `PRV_GET_COTIZ_SEMI_COMP_PROV`, `PRV_CONV_SEMI_COMP_PROV_MON`, `PROC_GET_SEMI_COMP_PROV_TOT_MON` | Faltan en Oasis | Otro | Factura en moneda extranjera a moneda local (74481). | cand. "Factura proveedor" (04/11) = DESA salvo comentario de cabecera |
| `PROC_CTRL_NRO_COMPPROV` | Difiere | Otro | Filtra por tipo de comprobante al buscar duplicados. **Quita la letra `E`** de la máscara de `PRJ_ARGENTINA` (Oasis tiene `[ABCE]`). | cand. "Validar número" l. 24-146. DESA atrasado (sin `PRJ_ARGENTINA`). |
| `PROC_AFECTAR_CBTE_CIRCUITO` | Difiere | Otro | Circuito de autorización de comprobantes. | cand. l. 159-259 = DESA (formato) |
| `PROC_GET_PROX_NRO_COMP_PRV_REAL` | Difiere | Otro | Numeración `PRJ_PARAGUAY`. | cand. l. 1487-1581 = DESA |
| `PROC_GET_PROX_NRO_COMPROB_REAL2` | Difiere | Otro | Numeración por generador del talonario. | cand. l. 1583-1640. DESA atrasado. |
| `PROC_GET_TMP_COMP_PROV_X_ESTADO`, `PROC_DEL_TMP_COMP_PROV_CAB` | Difiere / falta en ambas | Otro | Carga masiva XML de Colombia (`PREFIJOS_DIAN_LETRA`). La versión del script **pierde la rama `PRJ_ECUADOR` y la letra del talonario** que tiene Oasis. `TMP_COMP_PROV_CAB` está vacía en Oasis. | cand. l. 2730-2820 / 3287-3333. **No desplegar** (sección 4). |
| `PROC_INSERT_SEMICUO_X_CREPRO` | Falta en Oasis | — | Ningún evento de los 5 formularios lo usa. | No se despliega. |
| `PROC_ACT_NRO_COMPR_PROV_NVO` (`modificarComprobantesProveedores`) | Solo en Oasis | Otro | Cambio de número de comprobante; el evento 1030 lo usa en las dos bases, pero el SP no existe en DESARROLLO. | Oasis: no tocar. DESA atrasado (sección 9). |
| `PROC_UPDATE_COMP_PROVEEDORES` (`modificarComprobantesProveedores`) | Difiere | Otro | DESA actualiza `FECHA_VENCIMIENTO` de las cuotas desde `SEMI_CUOTAS_PROVEEDORES`; Oasis no toca cuotas. | DESA. Hueco no bloqueante. |
| `GrabarCuotas` / `cargarPlanCuotas` (`ordenescompra`, evento 1030) | Igual | — | `MONTO_CUOTA` sale de `GetPlanCuotas(TOTAL = param_Total)` sin conversión. | — |
| `grabarFacturaProveedor` (`ordenescompra`, evento 1030) | Difiere | Otro | Oasis: `param_Total = $("#total").val()`. DESA (74481): `param_Total = totalLocalFactura` (`PROC_GET_SEMI_COMP_PROV_TOT_MON`), moneda local. No interviene en el ×100. | Formulario `ordenescompra` |
| `GrabarCuotas` en el historial de Oasis (versiones 8307–8323, 22/07/2025 – 07/09/2026) | — | **Causa del ×100** | Mandaba `formatearNumero(MONTO_CUOTA.VALUE)`. Ya corregido en Oasis por la versión 10003 (sección 3.3). | — |
| `actualizarfechacuota` (`modificarComprobantesProveedores`, evento 1030) | Difiere | Otro | Oasis manda `MONTO_CUOTA: formatearNumero(data.IMPORTE)`, que borra el punto decimal (238559.36 → "23855936"). DESA manda `data.IMPORTE`. En Oasis ese `SEMI_CUOTAS_PROVEEDORES` no llega a `CUOTAS_PROVEEDORES` (sección 3). | Formulario `modificarComprobantesProveedores` |

### 2.2 Pago a proveedores

| Objeto | Oasis vs DESA | Clasif. | Qué cambia | Ref. / script |
|---|---|---|---|---|
| `PROC_PAGOS_PROVEEDORES` | Difiere | Otro | Coeficiente de cotización 1 si la factura o el día no tienen cotización > 1 (74481). | cand. #3, l. 3866-3925 = DESA |
| `PROC_GET_SEMI_PAGO_X_FILTRO` | Difiere | Otro | Diferencia de cotización sobre lo pagado, redondeada (74481). | cand. #3, l. 3927-4008 = DESA |
| `PROC_GET_DIF_COTIZ_PAGO_PROV` | Falta en Oasis | Otro | Diferencia de cotización total y cuenta de fondos (74481). La usa el evento 1030 de `pagoaproveedores` en DESA. | cand. #3, l. 4010-4083 = DESA |
| `PROC_UPD_PAGOS_PROVEEDORES` | Difiere | Otro | DESA no borra `FECHA_PAGO` con monto 0 y devuelve `ROW_COUNT`. | DESA. Hueco. |
| `PROC_GET_TOTAL_SEMI_PAGOS_PROV` | Difiere | Otro | Base sin impuestos proporcional sobre `TOTAL_COMPROBANTE` (Oasis divide por `TOTAL`). Afecta retenciones. | DESA. Hueco. |
| `PROC_PAGO_CREDITOS_PROVEED` | Difiere | Otro | Graba en la cuota el número y talonario del movimiento. | DESA. Hueco. |
| `PROC_GUARDAR_IMP_CUOTASPROV` (`imputacion_comprobantes_compras`) | Difiere | Corrige en parte | DESA crea el pago siguiente por el saldo de la cuota y no inventa `FECHA_PAGO` (Oasis pone `CURRENT_DATE`). No controla movimientos revertidos en ninguna de las dos. | DESA. Hueco. |
| `GET_TOTAL_PENDIENTE_IMPUTAR` | Difiere | Otro | Permisos de tipos de comprobante por SP (`TIPOS_COMP_USUARIOS_ASIG`) en vez de tabla. | DESA. Hueco. |
| `PROC_GRABAR_MOV_FONDOS_JK3`, `PROC_INS_SEMI_TEMP_CUO_PROVPAG`, `PROC_GET_SEMI_PAGO_X_CUOTA`, `PROC_PAGO_CREDITOS_PROVEED_JK2`, `PROC_GET_DATOS_MOVIMIENTO` | Iguales | — | — | `PROC_GRABAR_MOV_FONDOS_JK3` lo toca el #38, pendiente también en DESA |
| `PROC_GEN_RETENCIONES_DE_SEMI`, `PROC_GEN_RET_DE_SEMI_CONTADO`, `PROC_GEN_RET_DE_SEMI_CONTAD_JK3`, `PROC_GET_PROX_NRO_COMP_PRV_TC`, `PROC_SET_SEMI_PROV_ACT_TOTALES` | Iguales | — | — | — |
| `PROC_GEN_RET_DE_SEMI_CREDIT_JK3` | Difiere | Otro | Oasis llama a `PROC_ACT_TERCERO_MOV`; DESA no. | Oasis adelantado: no tocar |
| Formulario `pagoaproveedores` (1111210176) | Difiere | Otro | Eventos 1000 y 1030: diferencia de cotización con `PROC_GET_DIF_COTIZ_PAGO_PROV` (74481). | VCS |

### 2.3 Reversión de movimientos de fondos

| Objeto | Oasis vs DESA | Clasif. | Qué cambia | Ref. / script |
|---|---|---|---|---|
| `PROC_SET_REVERTIR_MOV_FONDO_JK3` | Difiere | **Corrige** | Restaura los saldos a favor de proveedor devueltos o reclasificados por el movimiento revertido (`COD_MOVIMIENTO_FONDO_DEV`) y los recalcula con `PRV_ACT_SALDO_FAVOR_PROV` (#55, ticket 75494). Además: libera cuotas trasladadas (`COD_MOVIMIENTO_TRAS_ANT`/`_TRAS_IVA`, tarea 6679) y graba `POBSERVACIONES` (tarea 6355). El desimputado de cuotas (`PROC_DESIMPUTAR_CUOTA_PROV` por `CUOTAS_PROVEEDORES.COD_MOVIMIENTO_FONDO`) y el `DELETE` de `SALDOS_A_FAVOR_PROV` por `COD_MOVIMIENTO_FONDO` ya están en Oasis. | cand. v3 #55, l. 4140-4531. DESA atrasado (sin #55). |
| `PROC_SET_REVERTIR_MOVF_CONTROL` | Difiere | **Corrige** | Bloquea revertir un movimiento cuyo saldo a favor fue devuelto o reclasificado, o cuyo anticipo reclasificado ya se aplicó (#55); bloquea si las facturas hijas tienen asiento. Oasis ya tiene "ya se encuentra revertido" y la búsqueda de talonario `PRJ_CHILE` (merge de Plenitud). | cand. #55, l. 4532-4709. DESA atrasado. |
| `PRV_ACT_SALDO_FAVOR_PROV` | Falta en ambas | **Corrige** | Recalcula `SALDO` de un saldo a favor de proveedor. | cand. #55, l. 4102-4139. DESA atrasado. |
| `PROC_DESIMPUTAR_CUOTA_PROV` | Difiere | **Corrige** | Desimputar un pago intermedio con pagos posteriores cancelados dejaba el pago en 0 con su `MONTO_CUOTA` original (ticket 75218). | cand. "Desimputar pagos" l. 3346-3472 = DESA |
| `PROC_SET_REVERTIR_MOV_FONDO` | Difiere | Otro | Envoltorio de `_JK3`; distinta lista de argumentos. | Hueco no bloqueante |
| `PROC_SET_REVERTIR_MOV_FOCUO_JK3` | Difiere | Otro | DESA: cancelaciones para México y fecha de reversión (no `CURRENT_DATE`) en las NC/ND generadas; salida extra `FILTRO_CUOTAS`. | DESA. Hueco no bloqueante. |
| `REVERTIR_DETALLE_MOVIMIENTO` | Difiere | Otro | Oasis maneja `ITEM` de cupones de tarjeta; DESA no. | Oasis adelantado: **no tocar** |
| `INSERTAR_REVER_PRESUPUESTO`, `ACTUALIZAR_COMP_RENDICION`, `PROC_ANULAR_COMPROBANTE_VENTAS` | Difieren | Otro | Presupuesto, rendición de cobradores, anulación de ventas: fuera del circuito. | No tocar |
| `PROC_ANULAR_RETENCION_MOV` | Difiere solo en formato | Formato | — | — |
| `PROC_ACT_SALDO_FAVOR_CLI`, `PROC_VALIDAR_PER_CERRADO_EMPR` | Iguales | — | — | — |
| Triggers de `CUOTAS_PROVEEDORES`, `SALDOS_A_FAVOR_PROV`, `CREDITOS_PROVEEDORES`, `SEMI_CUOTAS_PROVEEDORES`, `MOVIMIENTOS_FONDOS` (`CRE_CREDITOS_PROVEEDORES`, `CRE_SALDOS_A_FAVOR_PROV`, `CRE_MOVIMIENTOS_FONDOS`, `TR_MOVIMIENTOS_FONDOS_INS`, entre otros) | Iguales | — | `TR_MOV_SECTOR` solo en Oasis (sector 42 por defecto, personalización); `TR_MOVIMIENTOS_FONDOS_BI` solo en DESA (sepelios). | No tocar |
| Formulario `RevertirMovimientosFondos` (1111210262) | Difiere | Otro | Evento 1030: manda `POBSERVACIONES` en cualquier instalación (6355). | VCS |

## 3. Origen del ×100

**Estado: causa confirmada (07/12/2026). Corregido en Oasis desde el 07/09/2026; quedan los datos.**

### 3.1 Datos (Oasis)

- 9 créditos con la cuota 1 pago 1 inflada: 3968, 3969, 3972, 4000, 4001, 4029, 4039, 4040 y 4042,
  usuarios 124 y 129. Todos de una cuota, condición de compra 2, tipo de comprobante 74, con
  decimales. La cuota es exactamente `MONTO × 100` (238.559,36 → 23.855.936). El change
  `correccion_saldos_proveedores` contó 41 créditos porque incluye los que tienen pagos posteriores: en
  el 3993 el pendiente es 89.840.137 − 1.197.868,50 = 88.642.268,50.
- Es salteado: 1 o 2 por mes (por fecha del comprobante) de 07/2025 a 09/2026, mezclados con 53
  créditos con decimales y 43 enteros que quedaron bien. No coincide con un cambio de versión.
- `CREDITOS_PROVEEDORES.MONTO` está bien en todos (sale de `SEMI_CREDITOS_PROVEEDORES.MONTO`, que el
  formulario manda como `$("#totalCuota").val()`). Las filas `SEMI_*` de esos comprobantes ya no
  existen: la base no guarda qué texto se mandó.
- El monto del crédito y el de la cuota pasan por el mismo camino (webservice `DATASET_SQL` con
  `@PARAM`, parámetro `NUMERIC(…,3)` en los dos SPs). Que uno quede bien y el otro no significa que
  el **texto** enviado fue distinto.

### 3.2 Prueba en DESARROLLO (Claude in Chrome, sin grabar)

Sobre `/abm/ordenescompra`, llamando solo a `GetPlanCuotas` (de solo lectura) con condición 11 (una
cuota):

| `TOTAL` enviado | Cuota devuelta |
|---|---|
| `216887.66` (número) / `"216887.66"` | 216887.66 |
| `"216,887.66"` | 216887.66 |
| `"216887,66"` | **21688766** (×100) |
| `"12499,99"` | **1249999** (×100) |
| `"216.887,66"` | error "Input string was not in a correct format." |

- El navegador manda el parámetro como texto (form-urlencoded): un número y su texto viajan igual.
- **El servidor convierte con cultura invariante: la coma es separador de miles.** Cualquier monto
  enviado como `"<entero>,<decimales>"` se graba ×100. Un entero no cambia, y por eso solo se inflan
  importes con decimales.
- La celda "Monto" de `GRILLA_CUOTAS` (`jk_Numero`) muestra "216.887,66" pero, con la plataforma
  actual de DESARROLLO, guarda en la grilla el valor real con punto ("216887.66", texto) al salir de la
  celda: en DESARROLLO no se reproduce el ×100 tocando o editando la celda.

### 3.3 Causa: versión del formulario de Oasis entre el 22/07/2025 y el 07/09/2026

Historial del evento 1030 de `ordenescompra` en Oasis (`PROCESOS_SISTEMAS_EVENTOS`):

| Versión (`COD_PROCESO_SISTEMA_EVENTO`) | Fecha | `GrabarCuotas` manda |
|---|---|---|
| 1050 … 8125 | 28/11/2023 – 01/11/2024 | el valor de la grilla |
| **8307, 8321, 8323** | **22/07/2025 – 21/08/2025** | **`formatearNumero(MONTO_CUOTA.VALUE)`** |
| 10003 (actual) | 07/09/2026 | `data_aux[i].MONTO_CUOTA` (igual que DESARROLLO) |

`formatearNumero` (función global de la plataforma, probada en DESARROLLO) espera el formato visual:

| Entrada | Salida |
|---|---|
| `"238.559,36"` / `"238559,36"` | `"238559.36"` (bien) |
| `238559.36` / `"238559.36"` | **`"23855936"`** (quita el punto decimal: ×100) |
| `12000` | `12000` (entero: sin cambio) |

- Con esas versiones, cuando la celda "Monto" de la grilla entregaba el valor con punto decimal (el
  número que devuelve `GetPlanCuotas`) en lugar del formato visual, la cuota viajaba como "23855936" y
  se grababa ×100. Los enteros no cambian, y cuando la celda entregaba el formato visual el monto
  quedaba bien: por eso es salteado y solo con decimales.
- El período de esas versiones coincide con el de los 9 créditos inflados (el último, 4042, es del
  02/09/2026; la versión 10003 es del 07/09/2026) y no hay inflados después.
- Qué decide si la celda entrega uno u otro formato depende de la plataforma web de Oasis en ese
  momento (cómo `FuncionesGrillas.controles(...).porFila(i)` arma `VALUE`) y no se puede reproducir
  desde DESARROLLO, cuya plataforma ya guarda el valor real con punto.

**Conclusión: el ×100 ya está corregido en Oasis desde el 07/09/2026** (versión 10003, igual a la de
DESARROLLO en `GrabarCuotas`/`validarMontoTotal`). Actualizar el formulario no cambia esto. Lo que
queda es corregir los datos (`correccion_saldos_proveedores`).

Debilidades que siguen en la versión actual (no causan el ×100, pero no lo frenarían):

- `validarMontoTotal` pasa con un monto no numérico (`NaN` no cumple ninguna comparación).
- El servidor lee la coma como separador de miles: cualquier evento que mande un monto con coma
  decimal lo graba ×100 (sección 3.2).

Descartado:

- **SP**: `PROC_INSERT_SEMI_CUOTAS_PROV` y `LIST_FINANCIAR_CREDITO_PROV` son iguales en las dos bases.
- **`modificarComprobantesProveedores`**: su `actualizarfechacuota` también usa `formatearNumero`, pero
  en Oasis ese `SEMI_CUOTAS_PROVEEDORES` no llega a `CUOTAS_PROVEEDORES` y los inflados conservan el
  vencimiento del plan. Mismo patrón de riesgo: conviene revisarlo.
- **El total de la factura** (`param_Total`): llega con punto y el servidor lo lee bien; el crédito,
  que usa ese valor, está bien.

## 4. Validación del script candidato (D7)

| # | Hallazgo | Corrección o paso previo |
|---|---|---|
| 1 | No trae `SET TERM`: cada procedimiento termina con `;` en línea propia, salvo `PROC_GET_DIF_COTIZ_PAGO_PROV`, que termina en `END;` (l. 4083). | Ejecutarlo con la misma herramienta que generó el export y revisar ese cierre antes. |
| 2 | Llama 4 veces a `EJECUTAR_SP_SI_EXISTE` (l. 3865, 4085, 4099, 4710), que no existe en Oasis (tampoco `SPDB_INICIAR_MIGRACION`/`SPDB_FINALIZAR_MIGRACION`). | Quitar esas 4 sentencias, o crear antes `EJECUTAR_SP_SI_EXISTE` (en DESA existe, 138 caracteres). Sin ellas no hay auditoría de migración en Oasis: no la usa. |
| 3 | `ALTER TABLE COMPROBANTES_PROVEEDORES ALTER COLUMN CDC TYPE VARCHAR(5000)` (l. 2716): Oasis no tiene `CDC` ni `CODIGO_QR`, y la versión final de `PROC_GUARDAR_SEMI_COMPPROVEEDOR` (v3) los graba. | Reemplazar por `ADD CDC VARCHAR(5000)` y `ADD CODIGO_QR T_TEXTO`, como indica el comentario del propio script (l. 2719-2721). `T_TEXTO` existe en Oasis. |
| 4 | Bloque "CARGA MASIVA XML" (ZALO, 05/11): `CREATE TABLE PREFIJOS_DIAN_LETRA` con 20 prefijos DIAN, `PROC_GET_TMP_COMP_PROV_X_ESTADO`, `PROC_DEL_TMP_COMP_PROV_CAB`. Oasis es `PRJ_ARGENTINA`, no usa la carga XML (`TMP_COMP_PROV_CAB` vacía) y la versión del SP pierde la rama `PRJ_ECUADOR` y la letra del talonario. | Omitir la tabla, los `INSERT` y esos 2 SPs. Mantener `ALTER TABLE TMP_COMP_PROV_CAB ADD PREFIJO, QR, CUFE` (l. 2724): la v3 de `PROC_GUARDAR_SEMI_COMPPROVEEDOR` lee `QR` y `CUFE`. |
| 5 | DDL no idempotente: `ADD FILTRO_IMPUTACION` (l. 273), `CREATE TABLE SEMI_IMPUTACIONES_NC_PROV`, `CREATE GENERATOR GEN_SEMI_IMPUTACIONES_NC_PROV`, `ADD OBSERVACIONES` en `MOVIMIENTOS_FONDOS` y `SEMI_MOVIMIENTOS_FONDOS` (l. 1653-1657). Ninguno existe en Oasis. | Corren una sola vez. Si el script falla a la mitad, no relanzarlo entero: seguir desde la sentencia que falló. |
| 6 | SPs con varias versiones: `PROC_GUARDAR_SEMI_COMPPROVEEDOR` (l. 1048, 2244, 2822) y `PROC_SET_REVERTIR_MOV_FONDO_JK3` (l. 1659, 3485, 4140). Las intermedias compilan con el esquema del momento (sus columnas se agregan antes). | Alcanza con la última versión de cada uno; correr las intermedias no rompe nada. |
| 7 | `PROC_CTRL_NRO_COMPPROV` quita la letra `E` de la máscara argentina. En Oasis no hay comprobantes de proveedor con `E` desde 2025. | Riesgo bajo. Confirmar con el cliente o mantener `[ABCE]`. |
| 8 | Precondiciones: todas las tablas, columnas y SPs que usan los SPs del script existen en Oasis o los crea el mismo script (verificado contra `RDB$DEPENDENCIES` de DESA y `RDB$RELATION_FIELDS`/`RDB$PROCEDURES` de Oasis). | — |
| 9 | Cobertura: no toca los objetos de la sección 8 (huecos). | Ver sección 8. |

## 5. Plan de ejecución en Oasis

Orden de D5. Ninguna de estas operaciones se ejecuta desde este change: cada una lleva su propia
confirmación.

1. **Recomparar contra la base real** (la copia es del 17/09/2026): repetir la consulta de la sección 6.1
   en producción para los objetos de la sección 2 y revisar que no cambió nada desde la copia.
2. **Pasos previos**: correcciones 2, 3 y 4 de la sección 4 (sobre una copia del script; el original no
   se edita).
3. **Script candidato corregido**, en el orden del archivo. Respeta las dependencias: los SPs nuevos
   (`PRV_IMPUTAR_CUOTA_PROV`, `PRV_VAL_IMPUT_NC_PROV`, `PRV_APLICAR_IMPUT_NC_PROV`,
   `PRV_CONV_SEMI_COMP_PROV_MON`, `PRV_ACT_SALDO_FAVOR_PROV`) van antes de sus usuarios.
4. **Formularios por el VCS** (`jkmate-form-checkout`), con su versión de DESARROLLO y sus
   dependencias linkeadas (`PROC_GET_DIF_COTIZ_PAGO_PROV`, imputación de NC, total en moneda local):
   `ordenescompra` (1002011537), `pagoaproveedores` (1111210176), `RevertirMovimientosFondos`
   (1111210262). Si se cubren los huecos: `imputacion_comprobantes_compras` (111161049) y
   `modificarComprobantesProveedores` (1111210261).
5. **Corrección de datos** con `correccion_saldos_proveedores`. Requiere `PRV_GET_INCONS_SALDOS_PROV`,
   que no existe en Oasis (lo trae ese change).

Personalizaciones de Oasis (D6): precompilador `PRJ_ARGENTINA`. `REVERTIR_DETALLE_MOVIMIENTO`,
`PROC_GEN_RET_DE_SEMI_CREDIT_JK3` y `TR_MOV_SECTOR` están más nuevos o son propios de Oasis: el script
no los toca y no hay que tocarlos. `PROC_SET_REVERTIR_MOVF_CONTROL` ya tiene el merge de Plenitud y el
script lo conserva.

## 6. Verificación posterior en Oasis

### 6.1 Versiones

```sql
SELECT TRIM(P.RDB$PROCEDURE_NAME) N, CHAR_LENGTH(P.RDB$PROCEDURE_SOURCE) L,
  CAST(HASH(REPLACE(REPLACE(REPLACE(REPLACE(P.RDB$PROCEDURE_SOURCE, ASCII_CHAR(13),''),
    ASCII_CHAR(10),''), ASCII_CHAR(9),''),' ','')) AS VARCHAR(30)) H
FROM RDB$PROCEDURES P
WHERE P.RDB$PROCEDURE_NAME IN ('PROC_SET_REVERTIR_MOV_FONDO_JK3','PROC_SET_REVERTIR_MOVF_CONTROL',
  'PRV_ACT_SALDO_FAVOR_PROV','PROC_DESIMPUTAR_CUOTA_PROV','PROC_GUARDAR_SEMI_COMPPROVEEDOR',
  'PROC_PAGOS_PROVEEDORES','PROC_GET_SEMI_PAGO_X_FILTRO','PROC_GET_DIF_COTIZ_PAGO_PROV')
ORDER BY 1
```

El hash debe coincidir con el de DESARROLLO una vez que DESARROLLO tenga el #55, salvo
`PROC_GUARDAR_SEMI_COMPPROVEEDOR` (DESA no tiene QR/CDC) y los SPs cuyo comentario de cabecera difiere
del script (`PROC_DESIMPUTAR_CUOTA_PROV`, `PROC_GET_DIF_COTIZ_PAGO_PROV`).

### 6.2 Sin casos nuevos

- `PRV_GET_INCONS_SALDOS_PROV` (del change `correccion_saldos_proveedores`) sin filas nuevas después de la
  fecha de despliegue.
- Reversiones de pagos a proveedor que dejan cuotas o saldos vivos:

```sql
SELECT M.COD_MOVIMIENTO_FONDO, R.FECHA,
  (SELECT COUNT(*) FROM CUOTAS_PROVEEDORES C WHERE C.COD_MOVIMIENTO_FONDO = M.COD_MOVIMIENTO_FONDO) CUOTAS,
  (SELECT COUNT(*) FROM SALDOS_A_FAVOR_PROV S WHERE S.COD_MOVIMIENTO_FONDO = M.COD_MOVIMIENTO_FONDO) SALDOS
FROM MOVIMIENTOS_FONDOS M
JOIN MOVIMIENTOS_FONDOS R ON R.COD_MOVIMIENTO_FONDO = M.COD_MOVIMIENTO_REVERTIDO
WHERE M.COD_PROVEEDOR IS NOT NULL
ORDER BY R.FECHA DESC
```

- Cuotas infladas: `MONTO_CUOTA BETWEEN MONTO * 99 AND MONTO * 101` en la cuota 1 pago 1 de los
  créditos cargados después del despliegue.

## 7. Riesgos

- **La copia es del 17/09/2026**: la base real puede tener otras versiones (paso 1 del plan).
- **Los casos del 3993 y del saldo 137 pueden repetirse** después de actualizar: ningún proceso impide
  imputar o recrear el saldo de un movimiento revertido (sección 8).
- **×100**: la causa ya está corregida en Oasis; los 9 créditos siguen con la cuota inflada hasta
  correr `correccion_saldos_proveedores`. El servidor sigue leyendo la coma como separador de miles
  (sección 3.2).
- **Script no idempotente**: si falla a la mitad, se retoma desde la sentencia que falló.
- **Formularios de DESA** dependen de webservices y SPs nuevos: enviarlos después del script, nunca
  antes.
- **Scripts pendientes en DESARROLLO** (28, consulta del 07/12/2026): el #55 (reversión de saldos a
  favor) sigue sin aplicar en DESARROLLO. El #38 (`PROC_GRABAR_MOV_FONDOS_JK3`) y el #51 (pasivos
  revertidos) no forman parte del export ni del ticket.

## 8. Huecos y seguimiento

Difieren en Oasis y ningún script del export los cubre (procesos o fechas fuera del export). Ninguno
bloquea el despliegue del ticket:

- `imputacion_comprobantes_compras`: `PROC_GUARDAR_IMP_CUOTASPROV` (pago pendiente por el saldo),
  `GET_TOTAL_PENDIENTE_IMPUTAR` y su formulario.
- `pagoaproveedores`: `PROC_UPD_PAGOS_PROVEEDORES`, `PROC_GET_TOTAL_SEMI_PAGOS_PROV`,
  `PROC_PAGO_CREDITOS_PROVEED` (cambios anteriores al 09/09/2026; el formulario de DESA puede
  depender de ellos: revisarlo antes de enviarlo).
- Reversión: `PROC_SET_REVERTIR_MOV_FOCUO_JK3`, `PROC_SET_REVERTIR_MOV_FONDO`.
- `modificarComprobantesProveedores`: `PROC_UPDATE_COMP_PROVEEDORES` y su formulario.

Subir un hueco al repositorio central requiere un ok aparte sobre la previsualización.

**Seguimiento del ×100** (opcional, preventivo): que `validarMontoTotal` falle con montos no
numéricos, y revisar los usos de `formatearNumero` sobre montos que pueden venir sin formato visual
(`actualizarfechacuota` en `modificarComprobantesProveedores`).

**Change nuevo propuesto** (afecta también a DESARROLLO): impedir que se imputen a cuotas o se
recalculen como saldo a favor los movimientos revertidos (`COD_MOVIMIENTO_REVERTIDO IS NOT NULL`). Los
candidatos a revisar son `PROC_SET_SEMICRECUOPROV_JK3`/`PRV_IMPUTAR_CUOTA_PROV`,
`PROC_GUARDAR_IMP_CUOTASPROV` y los SPs que insertan en `SALDOS_A_FAVOR_PROV` por movimiento
(`PROC_INSERTAR_SALDO_FAVOR_PROV`, `PROC_MODIFICAR_COMP_MOV_FONDOS`, `PROC_UPD_COMPOSICION_SALDOS`,
entre otros). Falta ubicar cuál recreó el saldo 137 entre el 12/05 y el 13/07/2026.

## 9. Objetos atrasados en DESARROLLO

Respecto de la versión de referencia (script candidato / repo central):

- `PRV_ACT_SALDO_FAVOR_PROV` (no existe), `PROC_SET_REVERTIR_MOV_FONDO_JK3` y
  `PROC_SET_REVERTIR_MOVF_CONTROL`: falta el #55 (pendiente en DESARROLLO). En `MOVF_CONTROL` además
  faltan "ya se encuentra revertido" y la búsqueda de talonario `PRJ_CHILE`.
- `PROC_GUARDAR_SEMI_COMPPROVEEDOR`: sin QR/CDC (carga masiva XML); `COMPROBANTES_PROVEEDORES` sin
  `CDC`/`CODIGO_QR`.
- `PROC_GET_PROX_NRO_COMPROB_REAL2`: sin numeración por generador.
- `PROC_CTRL_NRO_COMPPROV`: versión anterior a "Validar número" (sin `PRJ_ARGENTINA`).
- `PROC_GET_TMP_COMP_PROV_X_ESTADO`, `PROC_DEL_TMP_COMP_PROV_CAB`, `PREFIJOS_DIAN_LETRA`: carga masiva XML.
- `PROC_ACT_NRO_COMPR_PROV_NVO`: no existe en DESARROLLO aunque el evento 1030 de
  `modificarComprobantesProveedores` lo usa (en Oasis sí existe).

## Anexo: método

- Fuentes y firmas extraídas por SQL de solo lectura a archivos (no al contexto), comparadas de a tres
  con `git diff --no-index -w` sobre copias sin acentos (el script está en UTF-8 y las bases en
  ISO8859_1).
- Eventos de formulario: `PROCESOS_SISTEMAS.JAVASCRIPT`, `PROCESOS_SISTEMAS_SCRIPTS`, la última versión
  (`COD_MODIFICACION`) de `PROCESOS_SISTEMAS_EVENTOS`, `PROCESOS_SIS_CONTROL_EVENTOS` y
  `DET_PROC_SIS_CONTROL_EVENTOS`, para los procesos 1111210261, 1002011537, 1111210176, 1111210262 y
  111161049, en las dos bases.
- Migraciones pendientes: `--pendientes` de ClienteFlutterMigraciones (conexión OFICINA), filtrado por los
  5 procesos, 7 tablas y 30 SPs: 3 coincidentes de 28 (#49, #55, #63; solo el #55 toca estos SPs).
