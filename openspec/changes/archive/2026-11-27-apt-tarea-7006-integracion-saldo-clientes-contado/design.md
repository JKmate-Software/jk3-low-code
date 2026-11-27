# Design

## Context

- `PROC_LIST_CONTROL_MOV_CONTABLE` (Informe Control Contable Módulos) es selectable y tiene dos `FOR`:
  líneas de `ASIENTOS_MODULOS` (facturas, NC) y líneas de `MOVIMIENTOS_FONDOS` / `DET_MOVIMIENTOS_FONDOS`
  (cobros, traslados, reversiones, anticipos). `FILTRO_CUENTAS` no es un `COD_CUENTA`: es el `FILTRO` de un
  grupo de filas en `TABLA_TEMPORAL_FILTRO` (tabla persistente, generador `GEN_TABLA_FILTRO`). En las líneas
  de fondos, `COD_ASIENTO` no se reinicia y arrastra el de la última línea de módulos; `CODIGO_ASIENTO` sí se
  calcula en los dos `FOR`. Fuente leída en DESARROLLO (`extract_ddl` de `jk3-TEPIC`) el 2026-11-27, con
  tepic-prod sin conexión: la task 1.1 la compara con la de tepic-prod.
- Los datos de cartera del Excel modelo son columnas del reporte de cartera `CONSULTA_DEUDA_CREDITOS_HIST4`
  (mismos nombres: `PLAN_MODELO`, `MODALIDAD_COBRO`, `NRO_COMPROBANTE_FAC`, `TIPO_CONTRATO`,
  `TIPO_PROPUESTA`), todas derivadas del crédito.
- Verificado en tepic-prod (2026-11-26): el cobro A-L002-00055855 (mov. 622644) imputa las cuotas 2 y 3 del
  crédito 145775 (`TOTAL` 2.060,06 + 939,94 = 3.000; `SALDO_ANTERIOR` 72.101,94 y 70.041,88). El crédito es
  de la factura F-0001-90002000, propuesta 132480, legajo 132579. La NC N-0001-00002985 tiene
  `ASIENTOS_MODULOS.COD_ASIENTO` 366684 y corresponde a la propuesta 122662 (factura M-0001-00137752).

## Goals / Non-Goals

**Goals:**
- Reutilizar `PROC_LIST_CONTROL_MOV_CONTABLE` tal cual, para que los totales coincidan con el informe por
  construcción.
- Derivar los datos de cartera con el mismo criterio que el reporte de cartera, en SPs privados reutilizables.

**Non-Goals:**
- Corregir el `COD_ASIENTO` arrastrado del SP base.
- Una vista a fecha de corte (saldos de todos los contratos sin movimiento en el período).

## Decisions

### D1. Consumir el SP base con un filtro propio

`PROC_LIST_INTEG_CLI_CONTADO` busca la cuenta por `CODIGO_JERARQUICO = '1.1.06.004.001'` (4104 en tepic-prod,
no se hardcodea el código), pide un `FILTRO` a `GEN_TABLA_FILTRO`, inserta la cuenta en
`TABLA_TEMPORAL_FILTRO`, llama a `PROC_LIST_CONTROL_MOV_CONTABLE(desde, hasta, NULL, filtro, NULL, NULL, NULL,
NULL, NULL)` y al terminar borra sus filas de `TABLA_TEMPORAL_FILTRO`. Tipos de comprobante, empresa y tercero
quedan en `NULL` (todos), como en el informe sin filtros.

- *Alternativa descartada*: reescribir las dos consultas del SP base dentro del listado. Duplica lógica
  (imputaciones por centro de costo, reversiones, persona del movimiento) y los totales dejarían de coincidir
  por construcción.

### D2. Destinos de una línea de fondos

Para cada línea con `COD_MOVIMIENTO_FONDO`:

1. Si el movimiento es una reversión (`MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_REVERTIDO` no nulo), los destinos
   se buscan sobre el movimiento revertido.
2. **Créditos**: cuotas no anuladas con `COD_MOVIMIENTO_FONDO` o `COD_MOVIMIENTO_TRAS_ANT` igual al
   movimiento, agrupadas por `COD_CREDITO` con `SUM(TOTAL)` (imputado) y `MAX(SALDO_ANTERIOR)`.
3. Si no hay cuotas, **facturas**: `COMPROBANTES` no anulados con `COD_MOVIMIENTO_FONDO` igual al movimiento,
   con su `TOTAL`.
4. Si no hay ninguna, una sola fila sin cartera.

**Verificado en tepic-prod (2026-11-27), distinto de lo supuesto en el paso 1:** `COD_MOVIMIENTO_REVERTIDO` lo
lleva el movimiento **original** y apunta a su reversión, no al revés. Además, al revertir, las cuotas quedan
desvinculadas del cobro. Por eso el paso 1 trata el cobro original como reversión, pero no encuentra cuotas en
ninguno de los dos movimientos: el cobro revertido y su reversión caen en facturas o sin cartera (paso 3 o 4)
y salen como dos filas que se compensan (p. ej. R-0002-00004893 / R-0001-00000177, 1.492,25 haber / debe). Los
totales del período no cambian, por lo que se acepta así y el código no se modifica.

Con varios destinos, el debe y el haber de la línea se reparten en proporción al importe de cada destino,
redondeado a 2 decimales; el último destino lleva el resto, así la suma es exacta.

- *Alternativa descartada*: una fila por línea con el primer crédito. Pierde la integración de los demás
  créditos del cobro.

### D3. Saldo anterior

- Cobro o traslado: `MAX(CUOTAS.SALDO_ANTERIOR)` de las cuotas imputadas al crédito (el saldo antes de la
  primera cuota que el movimiento cancela; las siguientes ya lo traen descontado).
- Reversión: saldo anterior = `MAX(SALDO_ANTERIOR)` del movimiento original menos lo imputado a ese crédito
  (es decir, el saldo después del cobro revertido), para que `SALDO_FINAL` vuelva al saldo previo al cobro.
- Línea de módulos que es la factura de origen del crédito: 0.
- Línea de módulos cuyo crédito sale de las cuotas facturadas con el comprobante (D4 c, p. ej. una NC):
  `MAX(CUOTAS.SALDO_ANTERIOR)` de esas cuotas, igual que en los cobros (opción A, elegida por el
  desarrollador el 2026-11-27). Para N-0001-00002985 da 54.422,04 y saldo final 0,36: el Excel modelo
  muestra 54.421,68 / 0; la diferencia es un resto de redondeo de las cuotas del crédito 137752. La hipótesis
  original (`SUM(CUOTAS.MONTO)` impagas a la fecha) no sirve: la NC deja esas cuotas con `MONTO` 0.
- Otra línea de módulos imputada a un crédito (por `COMPROBANTES.COD_CREDITO` o la factura asociada): saldo
  del crédito a la fecha de la línea = `SUM(CUOTAS.MONTO)` de las cuotas con `CUOTA > 0`, no anuladas, sin
  pago o con `COALESCE(FECHA_PAGO, FECHA_RENDICION) >= FECHA` (sin caso verificado).
- Sin crédito: `NULL` (y `SALDO_FINAL` `NULL`).

### D4. Crédito de una línea de módulos

En orden: (a) crédito cuya factura de origen es el comprobante (`CREDITOS.COD_TALONARIO_FACTURA` /
`NUMERO_FACTURA`); (b) `COMPROBANTES.COD_CREDITO` del comprobante; (c) crédito de las cuotas facturadas con
el comprobante (`CUOTAS.COD_TALONARIO_FACTURACION` / `NRO_COMPROBANTE_FACTURACION`, no anuladas; si hubiera
más de un crédito, el de más cuotas): así se vinculan las NC que cancelan cuotas, que no tienen
`COD_CREDITO` ni comprobante asociado (N-0001-00002985 → crédito 137752); (d) crédito cuya factura de origen
es la factura asociada del comprobante (`COD_TALONARIO_ASOCIADO_1` / `NRO_COMPROBANTE_ASOCIADO_1`). Sin crédito, la
cartera sale del comprobante o, si es una NC, de su factura asociada.

### D5. `COD_ASIENTO` = asiento contable general

`COD_ASIENTO` se toma de `ASIENTOS_MODULOS.COD_ASIENTO_CONTABLE` (módulos) o
`MOVIMIENTOS_FONDOS.COD_ASIENTO_CONTABLE` (fondos), no del `COD_ASIENTO` del SP base: en fondos ese valor es el
arrastrado de la última línea de módulos (el 376298 del Excel modelo es ese caso; el asiento real del cobro es
669844). Así la columna identifica el mismo tipo de asiento en todas las filas.

- *Alternativa descartada*: mantener el `COD_ASIENTO` del SP base. En módulos es el id de `ASIENTOS_MODULOS`
  (366684 en el modelo) y en fondos es un valor incorrecto.

### D6. Cartera en dos privados

- `PRV_GET_CARTERA_CREDITO(P_COD_CREDITO)`: como `CONSULTA_DEUDA_CREDITOS_HIST4`. `DESCRIPCION` y
  `NRO_COMPROBANTE_FAC` del crédito; `ESTADO` de `ESTADOS_DEUDAS`; `MODALIDAD_COBRO` =
  `LUGAR_COBRO_SEGUN_MEDIO(COD_MEDIO_COBRO).NOMBRE_MODALIDAD`; `SUCURSAL` y `CONDICION_VENTA` del crédito;
  `TIPO_CONTRATO` de `PROC_TIPO_CONT_POR_CREDITO`; `PLAN_MODELO` del contrato de `PROC_CONTRATO_DE_CREDITO`;
  propuesta de `CREDITOS.COD_PROPUESTA` o, si falta, `PROC_PROPUESTA_POR_CREDITO`, con `LEGAJO` y
  `TIPOS_PROPUESTAS.NOMBRE`.
- `PRV_GET_CARTERA_COMPROBANTE(P_COD_TALONARIO, P_NRO_COMPROBANTE)`: contrato por
  `CONTRATOS.COD_TALONARIO` / `NRO_COMPROBANTE` (no anulado), con `TIPOS_CONTRATOS.NOMBRE`,
  `CONTRATOS.DESCRIPCION`, `PLANES_VENTAS_MODELOS.NOMBRE` y la propuesta; `SUCURSAL` del contrato o, si no hay,
  del comprobante; `CONDICION_VENTA` del comprobante; `MODALIDAD_COBRO` y `ESTADO` nulos.

Son privados (`PRV_`): sin contrato `RESULTADO`/`MENSAJE_ERROR`, solo los llama el listado.

### D7. Webservice y panel por script

Igual que el antecedente `apt-tarea-5963-cruce-recupero-iva-mayor`: `PROC_INS_METODOS_WEBSERVICES` /
`PROC_INS_PARAMS_METODOS_WEBSERV` con el usuario 1522 y alta directa en `PANELES` / `PARAMETROS_PANELES`,
idempotentes.

## Risks / Trade-offs

- [La fuente del SP base en tepic-prod difiere de la de DESARROLLO] → task 1.1 la compara antes de aplicar;
  si cambian los parámetros o las columnas usadas, se ajusta el script 03 antes del ok.
- [Rendimiento: el SP base recorre el período y el listado agrega consultas por fila] → task 2.5 mide un mes;
  si tarda mucho más que el informe, materializar en una GTT como en `PROC_LIST_CRUCE_RECUPERO_IVA`.
- [Saldo de las NC (D3)] → resuelto en la task 2.4 con la opción A (`MAX(SALDO_ANTERIOR)` de las cuotas que
  la NC factura); la NC muestra el resto de redondeo del crédito en `SALDO_FINAL`.
- [Reversiones cuyas cuotas quedaron desvinculadas del movimiento original] → confirmado en la task 2.3: el
  cobro revertido y su reversión salen como dos filas sin cartera que se compensan (D2).
- [Rendimiento] → resuelto en la task 2.5 sin tabla temporal: con `GROUP BY CU.COD_CREDITO`, Firebird 3
  recorría el índice de `COD_CREDITO` en cada línea (13 min para junio). Agrupando por `COD_CREDITO + 0`,
  junio tarda 10 s, frente a 1,8 s del SP base.
- [`TABLA_TEMPORAL_FILTRO` persistente] → el listado borra sus filas al terminar; si la ejecución se corta,
  quedan filas huérfanas inofensivas (otro `FILTRO`), igual que con el SP base.

## Migration Plan

Scripts en `db-scripts/exportador_excel/` (01 a 05, más 06 y 07: versiones nuevas de
`PROC_LIST_INTEG_CLI_CONTADO` para la NC y el rendimiento), aplicados en tepic-prod con el ok del
desarrollador el 2026-11-27 y registrados en `aplicados/`. Todos crean objetos nuevos; el inverso está en el encabezado de cada uno. Al cerrar la
excepción, el desarrollador los sube al repositorio de migraciones.
