# Design

## Context

Motivación y alcance: ver `proposal.md`. Requisitos: ver
`specs/devolucion_masiva_saldos_favor/devolucion-masiva-saldos-favor/spec.md`.

Cómo se graba hoy una devolución (relevado en la exploración):

- **Formulario individual** `100841290-devolucion_saldos_favor` (en `JK3-ADA/Inspect/`): carga los
  saldos seleccionados en `TABLA_TEMPORAL_FILTRO` (`PROC_LLENAR_TABLA_TEMP_FILTRO`), arma las
  líneas al debe con `PROC_CUENTAS_DEBE_DEV_SALFAVOR` (prorrateo por `HABER / TOTAL` del pago
  original, sin redondeo) y abre el ABM `abm/movimientosfondos` en un iframe (tipo "Devolución
  saldo a favor", `COD_USUARIO_CAJA` y `_modulo` del operador). El ABM llena las tablas `SEMI_*`
  (`PROC_INS_SEMI_MOVIM_FONDO_JK3`, `PROC_INS_SEMI_DET_MOV_FONDO_JK3`,
  `PROC_GRABAR_SEMICOMPROBANTE_JK3`) y al guardar llama a `PROC_GRABAR_MOV_FONDOS_JK3(COD_SEMI_MOV)`.
  Después, `despuesGuardar` llama a `PROC_DEV_SALDO_A_FAV_X_COD_JK3`, que marca `SALDOS_A_FAVOR`
  (su llamada interna a `PROC_GRABAR_MOV_FONDOS` no hace nada porque las `SEMI_*` ya se borraron).
- **Scripts masivos** `workspace/D-6729`, `workspace/D-7130`: insertan directo en `COMPROBANTES`,
  `DET_COMPROBANTES`, `MOVIMIENTOS_FONDOS`, `DET_MOVIMIENTOS_FONDOS`, actualizan `NUMEROS_EMITIR` al
  final y omiten pagos con más de una cuenta al haber.
- Una devolución del individual (plenitud-prod, mov. 1658834) y una del script 7130 (mov. 1687910)
  quedaron grabadas igual (sin `COMPROBANTES.COD_MOVIMIENTO_FONDO`, sin `COD_CLIENTE` en el detalle,
  sin imputaciones); la diferencia es módulo, usuario y concepto.

`PROC_GRABAR_MOV_FONDOS_JK3(COD_SEMI_MOV)`:
- Lee el comprobante de `SEMI_COMPROBANTES` por `ID_MOV = COD_SEMI_MOV`; si existe, lo vuelca a
  `COMPROBANTES` + `DET_COMPROBANTES` (por `COD_TALONARIO` + `NRO_COMPROBANTE` de la `SEMI_`).
- Si `TALONARIOS.NUMERACION_AUTOMATICA = 1`, el número real sale de
  `PROC_GET_PROX_NRO_COMPROB_GEN` (consume `GEN_ID` del generador del talonario); si no, usa el
  `NRO_COMPROBANTE` de la `SEMI_`.
- Vuelca `SEMI_MOVIMIENTOS_FONDOS`/`SEMI_DET_MOVIMIENTOS_FONDOS` (la leyenda del detalle se corta a
  42 y se le agregan los 8 dígitos del número), borra las `SEMI_*` y deja `NUMEROS_EMITIR` en el
  número de la `SEMI_` + 1.
- Devuelve `RESULTADO = 0`/`-9` en validaciones de cheques/tarjetas/comprobantes no emitidos (no
  aplican a una devolución con cuentas sin valores) y no captura excepciones.

Datos: en Plenitud, talonario 10307 (`D`, PV 1, `NUMERACION_AUTOMATICA = 1`, generador
`GEN_TALONARIO_10307`), tipo 10368 "Devolución saldo a favor", cuenta 13797 (código 28109501). En
DESARROLLO el tipo es 1073742272 con talonario 1073742685 (manual) y hay 1340 saldos pendientes:
sirve para probar el caso manual; el automático se prueba con un talonario de prueba (ver tasks).

## Goals / Non-Goals

**Goals:**
- Que una devolución masiva quede grabada igual que una del formulario individual, por el mismo SP
  de grabación.
- Que el lote sea atómico y que la previsualización use exactamente el mismo cálculo que la
  generación.

**Non-Goals:**
- Tocar `PROC_GRABAR_MOV_FONDOS_JK3`, `PROC_DEV_SALDO_A_FAV_X_COD_JK3` ni el formulario individual
  (incluido el resto inofensivo de `PROC_GRABAR_MOV_FONDOS` en `PROC_DEV_SALDO_A_FAV_X_COD_JK3`).
- Vincular `COMPROBANTES.COD_MOVIMIENTO_FONDO` o cargar `COD_CLIENTE` en el detalle: se replica lo
  que graba hoy el individual.
  En DESARROLLO el ABM web del individual sí vincula `COMPROBANTES.COD_MOVIMIENTO_FONDO` (task 5.5).
  Se mantiene sin vincular (decisión del desarrollador, 2026-12-09).

## Decisions

### D1 — Staging `SEMI_DEV_SALDOS_FAVOR` con el patrón SEMI_
El lote se arma en varias llamadas (buscar, importar Excel, seleccionar, previsualizar) antes de
aplicarse: es el caso del patrón de staging de `firebird-conventions`. Tabla
`SEMI_DEV_SALDOS_FAVOR` (`FILTRO` de `GEN_FILTRO_SEMI`, `COD_SALDO_A_FAVOR`, `SELECCION`, `SALDO`
al momento de cargar, `ORIGEN` 'F'/'X'), con PK (`FILTRO`, `COD_SALDO_A_FAVOR`) para no duplicar.
SPs: `PROC_INS_SEMI_DEV_SALDOS_FAV` (filtros), `PROC_INS_SEMI_DEV_SALDOS_XLS` (Excel),
`PROC_GET_SEMI_DEV_SALDOS_FAV`, `PROC_SEL_SEMI_DEV_SALDOS_FAV`, `PROC_DEL_SEMI_DEV_SALDOS_FAV`,
`PROC_UPD_SEMI_DEV_SALDOS_FAV`.

*Alternativas:* `TABLA_TEMPORAL_FILTRO` como el individual (no guarda `SELECCION` ni el saldo
cargado, que se usa para detectar cambios concurrentes, D7); mantener la selección solo en la
grilla (obliga a mandar la lista completa en cada previsualización/generación y no deja estado
para comparar).

Excepción a la regla de `PROC_UPD_SEMI`: al generar bien, el formulario llama después a
`PROC_DEL_SEMI_DEV_SALDOS_FAV` para descartar el lote (el `UPD` no borra, como pide la convención).

### D2 — Excel: una llamada con BLOB
El formulario lee el Excel en el navegador con la librería `XLSX` (SheetJS) que ya carga el IDE
(la usa `api/cWebapiJKMT.js` para exportar; ningún formulario montado la usa todavía para leer,
así que `XLSX.read` + `FileReader` se prueba en la task de importación) y manda todos los pares en un único
parámetro `BLOB SUB_TYPE 1` `P_PARES` (`COD_MOVIMIENTO_FONDO;COD_CLIENTE` por línea) a
`PROC_INS_SEMI_DEV_SALDOS_XLS`. El SP devuelve una fila por par no cargado con `MOTIVO`, y una fila
final con `RESULTADO`/`MENSAJE_ERROR`/`FILTRO`. Respeta "llamadas en bloque" de
`jk3-javascript-conventions` (nunca un webservice por fila).

*Alternativa:* `VARCHAR(16000)` como el script 7130 (449 pares ocupan ~7.200 caracteres; 1306
pares de la tarea 6729 no entran).

### D3 — Plan de devoluciones en un privado selectable compartido
`PRV_GET_PLAN_DEV_SALDOS_FAV(P_FILTRO, P_MODALIDAD, P_FECHA_DEV)` devuelve una fila por saldo
seleccionado: `NRO_DEV` (número de devolución dentro del lote), `COD_CLIENTE`, `FECHA`,
`COD_SALDO_A_FAVOR`, `COD_MOV_ORIGEN`, `CONCEPTO_ORIGEN`, `SALDO`. Las líneas al debe de cada
saldo salen de `PRV_GET_CTAS_DEBE_DEV_SALDO(P_COD_SALDO_A_FAVOR)` (`COD_CUENTA_DEBE`, `IMPORTE`).
Los dos los usan `PROC_GET_SEMI_DEV_SAL_PREVIEW` (agrupa por `NRO_DEV` y por fecha; llama al
privado de cuentas solo para validar que existan) y `PROC_UPD_SEMI_DEV_SALDOS_FAV` (graba por
`NRO_DEV`), así la previsualización y la generación no pueden divergir. La validación de
parámetros común está en `PRV_VAL_PARAMS_DEV_SALDOS`.

- Fecha: `MAXVALUE(S.FECHA, :P_FECHA_DEV)`.
- `NRO_DEV`: en modalidad 'S' (por saldo), uno por `COD_SALDO_A_FAVOR`; en 'C' (por cliente), uno
  por (`COD_CLIENTE`, fecha). Orden: fecha, nombre de cliente, `COD_SALDO_A_FAVOR` (como el
  script 7130).
- Prorrateo: por cada saldo, las líneas `DET_MOVIMIENTOS_FONDOS` con `HABER > 0` de su pago
  original, agrupadas por `COD_CUENTA`; importe = `ROUND(SALDO * HABER_CUENTA / SUM(HABER), 2)`
  para todas menos la última, y la última = `SALDO - suma de las anteriores`. Denominador
  `SUM(HABER)` en vez de `M.TOTAL` (`PROC_CUENTAS_DEBE_DEV_SALFAVOR`) para que el reparto siempre
  sume el saldo aunque el total del pago tenga otros conceptos.
- Pago sin líneas al haber: lanza `EX_DEV_SALDOS_FAVOR` (dato inconsistente; no debería existir un
  saldo a favor sin ingreso).

*Alternativa:* reutilizar `PROC_CUENTAS_DEBE_DEV_SALFAVOR` (trabaja sobre `TABLA_TEMPORAL_FILTRO`,
agrupa todos los saldos juntos sin devolver a qué saldo corresponde cada línea, y no redondea).

### D4 — Grabación: `SEMI_*` + `PROC_GRABAR_MOV_FONDOS_JK3` por devolución
Las FK de las `SEMI_*` fijan el orden: `SEMI_DET_MOVIMIENTOS_FONDOS` → `SEMI_MOVIMIENTOS_FONDOS`
→ (`COD_TALONARIO`, `NRO_COMPROBANTE`) de `SEMI_COMPROBANTES`, y la cabecera necesita el total
antes que el detalle. Por eso `PROC_UPD_SEMI_DEV_SALDOS_FAV` primero guarda en el lote
(`SEMI_DEV_SALDOS_FAVOR.NRO_DEV`, `FECHA_DEV`) la devolución de cada saldo según el plan, y después
recorre el lote agrupado por `NRO_DEV` (total = suma de saldos, porque el prorrateo de cada saldo
suma exactamente su saldo). Por cada devolución:
1. `COD_MOV = GEN_ID(GEN_MOVIMIENTOS_FONDOS, 1)`.
2. Número tentativo `NRO` (D5).
3. `SEMI_COMPROBANTES` (`ID_MOV = COD_MOV`, talonario, `NRO`, tipo, cliente, usuario, fecha,
   `FECHA_CONTABLE`, `DIRECCION` del cliente, `NETO = TOTAL`, `CONCEPTO`) y `SEMI_DET_COMPROBANTES`
   (orden 1, `DETALLE = CONCEPTO`, `CANTIDAD 1`, `IMPORTE`/`NETO = TOTAL`, `CONDICION_IMPUESTO
   'Gravado'`), con los mismos valores que los scripts 6729/7130 (que replicaron el individual);
   importes de descuento, recargo, IVA, etc. en 0 explícito porque `PROC_GRABAR_MOV_FONDOS_JK3`
   los copia tal cual. `SEMI_COMPROBANTES.COD_MOVIMIENTO_FONDO` queda NULL (FK; igual que el
   individual).
4. `SEMI_MOVIMIENTOS_FONDOS` (tipo, `COD_USUARIO = P_COD_USUARIO_CAJA`, talonario, `NRO`, fecha,
   concepto, total, `ANULADO 0`, `MODULO = P_MODULO`, `COD_CLIENTE`,
   `COD_USUARIO_CREO = P_COD_USUARIO`, `FECHA_HORA_CARGA = CURRENT_TIMESTAMP`).
5. `SEMI_DET_MOVIMIENTOS_FONDOS`: una línea al debe por saldo y cuenta
   (`PRV_GET_CTAS_DEBE_DEV_SALDO`, `ITEM` 1..n, leyenda `descripción cuenta/cliente`) y una al
   haber por el total (`ITEM 1001`, cuenta elegida).
6. `PROC_GRABAR_MOV_FONDOS_JK3(COD_MOV)`; si `RESULTADO <> 1`, `EXCEPTION EX_DEV_SALDOS_FAVOR` con
   el `MENSAJE_ERROR` (D6).
7. `UPDATE SALDOS_A_FAVOR SET SALDO = 0, COD_MOVIMIENTO_FONDO_DEV = :COD_MOV` de los saldos de esa
   devolución (mismo efecto que `PROC_DEV_SALDO_A_FAV_X_COD_JK3`; no se lo llama porque arrastra la
   llamada vacía a `PROC_GRABAR_MOV_FONDOS` y trabaja con `TABLA_TEMPORAL_FILTRO`), y
   `SEMI_DEV_SALDOS_FAVOR.COD_MOV_DEV = :COD_MOV`.

El resultado (una fila por devolución) se devuelve recién al final, leyendo el lote y
`MOVIMIENTOS_FONDOS`: el SP no hace `SUSPEND` mientras graba.

Saldos sin pago de origen (`SALDOS_A_FAVOR.COD_MOVIMIENTO_FONDO` NULL, los que vienen de una nota
de crédito: 10 pendientes en Plenitud) quedan fuera del lote: el individual los devuelve por otro
circuito (botón de NC, `PROC_REC_SALDO_A_FAV_X_COD_JK3`) y no tienen cuentas al haber que
prorratear.

Los `INSERT` en las `SEMI_*` se hacen directo (no vía `PROC_INS_SEMI_MOVIM_FONDO_JK3` y cía.) para
cargar las `SEMI_*` de un SP de servidor sin pasar 30 parámetros posicionales por fila; son las
mismas columnas que cargan esos SPs.

*Alternativa descartada:* insertar directo en las tablas reales como los scripts (opción B de la
exploración): duplica la lógica de grabación y se desactualiza si cambia `PROC_GRABAR_MOV_FONDOS_JK3`.

### D5 — Número tentativo sin consumir el generador
`PRV_GET_NRO_TENTATIVO_TAL(P_COD_TALONARIO)` devuelve el número que va a tener el próximo
comprobante, sin consumirlo:
- Manual: `PROC_GET_PROX_NRO_COMPROB_GEN` (MAX + 1 sobre `COMPROBANTES`; no tiene efectos). Como el
  comprobante anterior del lote ya se insertó en la misma transacción, el siguiente da +1.
- Automático (`NUMERACION_AUTOMATICA = 1` y `GENERADOR`): letra-PV-`GEN_ID(<generador>, 0) + 1`
  con `EXECUTE STATEMENT`. `PROC_GRABAR_MOV_FONDOS_JK3` después consume el generador y obtiene ese
  mismo número; así el número de la `SEMI_` coincide con el real, las `SEMI_*` se borran bien y
  `NUMEROS_EMITIR` queda correcto.

*Alternativa descartada:* pedir el número con `PROC_GET_PROX_NRO_COMPROB_GEN` también en el caso
automático: consume el generador dos veces por devolución y deja huecos de numeración.

Después de cada `PROC_GRABAR_MOV_FONDOS_JK3` se lee `MOVIMIENTOS_FONDOS.NRO_COMPROBANTE` real para
el resultado.

### D6 — Atomicidad: validaciones antes de escribir, excepciones después
Contrato `RESULTADO`/`MENSAJE_ERROR` solo para validaciones previas a cualquier escritura
(parámetros, lote vacío, saldos que cambiaron). Una vez que empieza a grabar, cualquier falla lanza
`EX_DEV_SALDOS_FAVOR` (excepción nueva) sin `WHEN ... DO`: Firebird deshace todo lo hecho por la
invocación y el backend loguea y muestra el error. Un `RESULTADO = 0` a mitad del loop dejaría
grabadas las devoluciones anteriores, porque el backend confirma la transacción.

### D7 — Concurrencia
Antes de grabar, `PROC_UPD_SEMI_DEV_SALDOS_FAV` bloquea los saldos seleccionados con
`FOR SELECT ... WITH LOCK` (no un `UPDATE SET SALDO = SALDO`, que dispararía
`TR_SALDOS_A_FAVOR_HIST` y dejaría historia basura) y después verifica que todos sigan pendientes
con el mismo `SALDO` que en el lote. Si alguno cambió, devuelve `RESULTADO = 0` con los saldos que
cambiaron, sin grabar ninguna devolución. Si otra transacción modificó o tiene bloqueada una de
esas filas, el `WITH LOCK` falla por conflicto y el error se propaga (D6).

### D8 — Formulario y combos
Formulario común (sin `NOMBRE_TABLA`), grillas `SELGRID` (GRID-01). Combos `SELECT AJAX` (CTRL-01)
con datasets existentes, como `100385020-generar_traslado_anticipo_cl`:
- Tipo de comprobante: `PROC_GET_TIPO_COMP_X_TCUSUMOD` (`PTIPO_COMPROBANTE` = 'Devolución saldo a
  favor', `PCOD_USUARIO`, `PMODULO`).
- Talonario: `PROC_GET_TALONARIOS_ACT_X_TC` (`COD_TIPO_COMPROBANTE` del combo anterior).
- Cuenta haber: `PROC_BUSCAR_CUENTAS_FONDOS_JK3` (`FILTRO_TIPO_COMPROBANTE`, `ES_CUENTA_DEBE = 0`,
  `CRITERIO_BUSQUEDA`), igual que el ABM de movimientos de fondos; por defecto se busca la cuenta
  de `CODIGO` '28109501'.
- Estado del cliente: `SELECT` (15) con lista fija Todos / ACTIVO / INACTIVO / Sin solicitudes
  (excepción de CTRL-01); el cálculo replica el de `PROC_SALDOS_FAVOR` (solicitudes en
  `CONFIG_CUOTAS_PERIODICAS` con `ESTADOS_DEUDAS.ACTIVA`).
`PRV_VAL_PARAMS_DEV_SALDOS` exige además que la cuenta haber esté habilitada al haber para el tipo
(`CUENTAS_TIPOS_COMPROBANTES.IMPUTACION_HABER <> 0`), el mismo criterio con que el combo la ofrece:
así no se puede generar con una cuenta cargada por fuera del combo (agregado en la implementación).
Terceros y centros de costo: el masivo no carga `IMPUTACIONES_DET_FONDOS`. Antes de grabar cada
devolución, `PROC_UPD_SEMI_DEV_SALDOS_FAV` llama a `PROC_VAL_CC_3RO_MOV_FONDO`, la misma validación
del ABM de movimientos de fondos que usa el individual (solo exige con `PRJ_PLENITUD`). Si una
cuenta exige centro de costo o tercero, se rechaza todo el lote con ese mensaje. Se descartó copiar
las imputaciones del pago original (decisión del desarrollador, 2026-12-09; agregado en la
implementación). Riesgo: en Plenitud, si la cuenta haber o las cuentas del pago exigen centro de
costo, el masivo no podrá generar esas devoluciones.
El formulario se habilita en Fondos y Ventas, como el individual: el tipo de comprobante se filtra
por `_modulo`.
Importes con `jk_Moneda` fuera de grilla y `jk_Numero` en columnas (CTRL-02, GRID-02); fechas con
`INPUT DATE2` y `moment` (EVT-03). Usuario de caja y módulo: `_usuario.COD_USUARIO_CAJA` y
`_modulo`, como el individual.

## Risks / Trade-offs

- [El número tentativo en talonario automático puede no coincidir si otro proceso consume el
  generador entre el `GEN_ID(..., 0)` y el de `PROC_GRABAR_MOV_FONDOS_JK3`] → el comprobante igual
  queda con el número real correcto; solo `NUMEROS_EMITIR` podría quedar desfasado y las `SEMI_*`
  de esa devolución no borrarse (las borra el barrido habitual). Ventana de milisegundos; se
  documenta.
- [Lotes grandes (1300 saldos) en una sola transacción y una sola llamada al webservice] → probar
  el tiempo con ~1300 saldos en DESARROLLO (task de prueba); si supera el timeout del webservice,
  partir por fecha de devolución (decisión a tomar con la medición, no ahora).
- [`PROC_GRABAR_MOV_FONDOS_JK3` cambia en el futuro y exige algo más en las `SEMI_*`] → es el
  mismo riesgo que tiene el ABM; la prueba de comparación con el individual (task 6.x) lo detecta.
- [DESARROLLO no tiene la versión vigente de `PROC_GRABAR_MOV_FONDOS_JK3` (script 38 pendiente)] →
  aplicarlo antes de probar (task 1.1).

## Migration Plan

1. Aplicar en DESARROLLO los scripts de `db-scripts/devolucion_masiva_saldos_favor/pendientes/` en
   el orden de `tasks.md` (todos objetos nuevos; inverso en el encabezado de cada uno).
2. Crear el formulario, compilar y probar.
3. Pase a Plenitud: migración de los scripts por ClienteFlutterMigraciones (al archivar) y envío del
   formulario a la central. Rollback: `DROP` de los objetos nuevos en orden inverso; no hay datos
   existentes modificados por el despliegue.
