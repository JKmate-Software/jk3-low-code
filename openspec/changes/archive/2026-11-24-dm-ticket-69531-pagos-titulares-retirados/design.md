## Context

Ver proposal.md (Why). Estado actual relevante:

- La consulta de deuda del formulario es `consultaDeudaAgrupSemi` → `PROC_CONSULTA_DEUDA_AGRUP_SEMI` →
  `PROC_CONSULTA_DEUDA_CONFIG`. En DESARROLLO `PROC_CONSULTA_DEUDA_CONFIG` arma un `EXECUTE STATEMENT` dinámico con
  `INNER JOIN ESTADOS_DEUDAS E ON ... AND E.ACTIVA = 1 AND E.PERMITIR_IMPUTAR = 1`; es el único corte por estado.
- `generarFiltro`/`insertTablaTemporalFiltro`, `PROC_GET_CUOTAS_X_REF_PAGOS_YF`,
  `PROC_VALIDAR_PROCESAR_PAGOS_YF` y `PROC_PROCESAR_PAGOS_YF` no miran el estado de la deuda (verificado en
  `plenitud-test`). **Corrección 2026-11-19:** antes de la consulta, el formulario lista las deudas del cliente para
  elegir con el browser `getDeudasXClie` → `PROC_GET_DEUDAS_X_CLIE`, que filtra `EC.ACTIVA = 1` en todas sus ramas
  (en DESARROLLO y en `plenitud-test`). Ese corte no se había visto en la exploración: hay que abrir también ese SP
  (Decisión 1b). La búsqueda del cliente en sí (`PROC_GET_CLIE_X_NOM_O_DOC_JK3`) no filtra por estado; solo la
  columna `CARNETS` lista las configuraciones activas, y se deja así (es informativa).
- La reactivación masiva (ticket 75335, `PROC_SET_REACTIVACION_MASIVA`) ya definió las macros `ESTREACORI`
  (`VALOR_CARACTER`, lista de estados de baja reactivables) y `ESTREACDES` (`VALOR_NUMERICO`, estado destino, debe ser
  `ACTIVA = 1`). Plenitud: `2008,5000` y `1`. DESARROLLO: `23,1014` y `1`.
- En Plenitud `CONTRATOS_SS` es el plan (el 20039 agrupa 19.349 configuraciones): la baja del titular vive en
  `CONFIG_CUOTAS_PERIODICAS`.
- `PROC_PROCESAR_PAGOS_YF` vigente en DESARROLLO = `aplicados/20261118-proc-procesar-pagos-yf-valida-total-mov.sql`
  (largo del fuente 44.633 caracteres con CRLF, coincide con el cuerpo del archivo; incluye `TOTAL_DEBE_MOV` de la
  migración #38).

## Goals / Non-Goals

**Goals:**
- Reusar la configuración de estados de la reactivación masiva en vez de crear una segunda lista.
- Que la reactivación sea atómica con el cobro.

**Non-Goals:**
- Anular cuotas del período de baja o mover `SUSPENDIDO_HASTA` (lo hace la reactivación masiva; acá el titular paga lo
  que debe).
- Registrar la reactivación en `MENSAJES_CLIENTES` o en `REACTIVACIONES_SOLICITUDES`.
- Exponer `REACTIVA_AL_DIA` en una pantalla de ABM: se configura por script al desplegar.
- Reactivar integrantes (`CONFIG_CUOTA_PER_CLIENTES`).
- Búsqueda por carnet: `buscarClienteCarnet()` llama al browser `CONSULTA_CO_TITULAR_FILTRO` con `SOLO_ACTIVO: 1`
  fijo, así que un retirado no aparece por carnet (verificado con la solicitud 37546: 0 filas con 1, 7 con 0). Queda
  fuera de alcance por decisión del desarrollador (2026-11-19): al retirado se lo busca por documento o nombre. Si el
  cliente lo necesita, se evalúa aparte (cambiar el JS a `SOLO_ACTIVO: 0`, o aceptar `ESTREACORI` en
  `CONSULTA_CO_TITULAR_FILTRO_JK3`, que comparten JK2 y el Mostrador de Servicios Sociales). Las búsquedas por
  propuesta, parcela y referencia no se revisaron.

## Decisions

### 1. Estados cobrables: macro `ESTREACORI`
`PROC_CONSULTA_DEUDA_CONFIG` lee `ESTREACORI` al inicio (`REPLACE(TRIM(VALOR_CARACTER), ' ', '')`). Si el valor cumple
`SIMILAR TO '[0-9]+(,[0-9]+)*'`, el join del SQL dinámico pasa a
`... AND ((E.ACTIVA = 1 AND E.PERMITIR_IMPUTAR = 1) OR E.COD_ESTADO_DEUDA IN (<lista>))`; si no, queda igual que hoy.
Validar el formato evita inyectar texto arbitrario en el `EXECUTE STATEMENT`.

*Alternativas descartadas*: columna nueva en `ESTADOS_DEUDAS` (duplicaría la lista de la reactivación masiva, elegido
por el desarrollador); códigos fijos 2008/5000 (son de Plenitud, el SP es común); cambiar `ACTIVA` de los estados de
baja (afecta facturación masiva y otros procesos).

### 1c. `PROC_CONSULTA_DEUDA_CONFIG`: se adopta la versión de Plenitud
La comparación con `plenitud-test` (2026-11-19) mostró que Plenitud tiene otra implementación de este SP: `FOR SELECT`
estático, cotización (`DATOS_MONEDA`) y empresa (`PROC_EMPRESA_CRED_CONFIG`) una vez por configuración, punitorio con
`PROC_CALCULAR_PUNITORIO` y la salida `TIEMPO_PERIODO_INTERES VARCHAR(3)` (posición 25 de 40). Desplegar la versión de
DESARROLLO (SQL dinámico, 39 salidas) la habría perdido. Por decisión del desarrollador, el script 06 trae a
DESARROLLO esa versión con el mismo filtro de `ESTREACORI` (validación de formato y `CONTAINING`, como en el script 05)
y reemplaza lo aplicado por el script 03. Los que llaman al SP (`PROC_CONSULTA_DEUDA_AGRUP`, `_AGRUP_SEMI` y, en
Plenitud, `_AGRUP_SEMI2`) leen las columnas por nombre, así que la columna extra no los rompe.

### 1b. Lista de deudas para elegir: `PROC_GET_DEUDAS_X_CLIE` con la misma macro
En las tres ramas de `CUOTAS_PERIODICAS` (por configuración, cliente y propuesta), `WHERE EC.ACTIVA = 1` pasa a
`WHERE (EC.ACTIVA = 1 OR ',' || :V_ESTADOS_REACT || ',' CONTAINING ',' || EC.COD_ESTADO_DEUDA || ',')`. Si la macro
no existe o no cumple `SIMILAR TO '[0-9]+(,[0-9]+)*'`, `V_ESTADOS_REACT = ''` y el filtro queda como antes. Las ramas
de créditos y documentos de fondos no cambian: `ESTREACORI` es una lista de estados de solicitudes. El browser
`getDeudasXClie` lo usa solo `abm/imputyfacturacion` (`JKMT_DONDE_SE_USA`). SQL estático, así que no hay riesgo de
inyección; igual se valida el formato para no aceptar valores sucios.

### 2. Vencimientos que reactivan: columna `TIPOS_VENCIMIENTOS.REACTIVA_AL_DIA`
`SMALLINT DEFAULT 0`, nullable; el SP la lee con `COALESCE(..., 0) = 1`, así las filas existentes quedan en "no
reactiva". Elegida por el desarrollador sobre una macro.

### 3. `PRV_REACTIVAR_CONFIG_AL_DIA (P_COD_CONFIGURACION INTEGER, P_FECHA DATE)`
SP privado (convención `PRV_`): sin contrato `RESULTADO`/`MENSAJE_ERROR`, sin `WHEN ANY`, sin excepciones propias (si
algo no aplica, sale sin hacer nada). Pasos: leer `ESTREACORI` y `ESTREACDES`; salir si `ESTREACDES` no es un estado
activo o el estado de la configuración no está en la lista (comparación `',' || lista || ','` `CONTAINING`
`',' || COD_ESTADO_DEUDA || ','`, mismo patrón que la reactivación masiva); salir si el tipo de vencimiento del contrato
no tiene `REACTIVA_AL_DIA = 1`; salir si existe una cuota vencida impaga (spec); si no, un `UPDATE` de
`CONFIG_CUOTAS_PERIODICAS` por PK con estado destino, `FECHA_BAJA = NULL`, `COD_USUARIO_BAJA = NULL`.

"Al día" se mide con cuotas, no con importes: un pago que no cubre gastos o punitorio deja un pago pendiente (bloque
`PAGO_PARCIAL` de `PROC_PROCESAR_PAGOS_YF`), y eso alcanza para no reactivar. Las cuotas con `COD_PREIMPRESION`
cuentan como impagas.

### 4. Llamada desde `PROC_PROCESAR_PAGOS_YF`
Inmediatamente después de `RESULTADO = 1;` (antes del bloque de rendición), un `FOR SELECT DISTINCT S.CODIGO FROM
SEMI_PAGOS_MOSTRADOR S WHERE S.SELECCION = 1 AND S.COD_TRANSACCION = :COD_TRANSACCION AND S.TABLA =
'CUOTAS_PERIODICAS'` que ejecuta `PRV_REACTIVAR_CONFIG_AL_DIA(:CODIGO, :FECHA)`. Reusa la variable `CODIGO` ya
declarada. Así cubre corridas con más de una configuración y no depende del parámetro `COD_CONFIGURACION`.
`:FECHA` (`VARCHAR(12)`) se pasa a un parámetro `DATE`, con la misma conversión implícita que ya usan las llamadas a
`PROC_CREAR_FACT_DE_TALON_TRANS`.

*Alternativas descartadas*: llamar desde el JS después de `setProcesarPagosYF` (no atómico); trigger sobre
`CUOTAS_PERIODICAS` (se dispararía en pagos masivos).

## Risks / Trade-offs

- [`ESTREACORI` pasa a tener dos usos] → Documentado en proposal (Impact). Sacar un estado de la macro deja de
  permitir cobrarlo acá y reactivarlo masivamente a la vez, que es coherente.
- [Otro cliente con `ESTREACORI` configurada para la reactivación masiva] → El cobro de retirados no se activa por
  cliente sino por tener la macro: al desplegar en un cliente que ya la configuró, Imputación y Facturación empieza a
  listar y cobrar las solicitudes en esos estados (la reactivación automática no, porque `REACTIVA_AL_DIA` queda en
  0). Antes de desplegar en un cliente que no sea Plenitud, consultar `ESTREACORI` en su base y confirmar con el
  cliente que quiere ese comportamiento (tarea 5.4). Hoy está en DESARROLLO (`23,1014`) y `plenitud-test`
  (`2008,5000`); las demás bases no se revisaron.
- [Versiones distintas en Plenitud] → `PROC_CONSULTA_DEUDA_CONFIG` de `plenitud-test` es SQL estático, distinto del de
  DESARROLLO. Al desplegar con ClienteFlutterMigraciones se reemplaza por la versión de DESARROLLO; hay que revisar en
  ese momento que no se pierda nada propio de Plenitud (tarea 5.2).
- [`PROC_PROCESAR_PAGOS_YF` cambia de nuevo sobre una versión reciente] → El script parte del vigente (incluye #38). La
  tarea de rollback extrae el DDL actual y lo compara contra la base del script antes de aplicar.
- [Titular sin cuotas generadas durante la baja se reactiva con cualquier pago] → Aceptado por el desarrollador.
- [Retirados sin servicios no se pueden facturar] → En `plenitud-test` (2026-11-20), las solicitudes en estado 2008
  revisadas (476844 y otras 29) no tienen filas en `CUOTAS_PERIODICAS_SERVICIOS`; las de estado 5000 sí. Si las cuotas
  no están facturadas, `PROC_VALIDAR_PROCESAR_PAGOS_YF` rechaza el cobro con "En una cuenta tipo Cuota Periodica no
  están configurados los servicios a facturar". El change no lo resuelve: aparecen y se seleccionan, pero no se cobran,
  y una reactivada sin servicios tampoco se podría facturar después. Queda para consultar con el cliente qué servicios
  e importes corresponden (fuera de alcance de este change).

## Despliegue en Plenitud (decisión 2026-11-20)

La comparación con `plenitud-test` (tarea 5.2) mostró que el `PROC_PROCESAR_PAGOS_YF` de DESARROLLO no compila en
Plenitud: llama a `PROC_PROCESAR_PAGOS_YF_GENNC` (24 parámetros) y `PROC_PROCESAR_PAGOS_YF_DET_COMP` (12), que en
Plenitud tienen 21 y 11 (tarea 6768). Además trae cambios de comportamiento ajenos al ticket: NC por conceptos y pago
parcial (6768/6788), propuesta en la factura, total exacto del movimiento de fondos (#38) y fecha de rendición
`PRJ_PLENITUD`. Por decisión del desarrollador, Plenitud recibe un script propio: su versión actual de
`PROC_PROCESAR_PAGOS_YF` más el mismo bloque de reactivación (`docs/despliegues/plenitud/`). DESARROLLO y Plenitud
quedan con versiones distintas de ese SP hasta que se lleve el paquete de la tarea 6768; cuando se lleve, la
reactivación ya viene en la versión de DESARROLLO. Los scripts 03 y 04, y las migraciones #32/#38, no se aplican en
Plenitud. Orden y verificaciones: `docs/despliegues/plenitud/dm-ticket-69531-README.md`.

## Migration Plan

1. DESARROLLO: scripts de `pendientes/` en orden (columna → `PRV_` → consulta → motor), con `jkmate-apply`.
2. Plenitud (al desplegar, fuera de `db-scripts/`): migración por ClienteFlutterMigraciones y
   `UPDATE TIPOS_VENCIMIENTOS SET REACTIVA_AL_DIA = 1 WHERE COD_TIPO_VENCIMIENTO IN (1, 4)`, con el ok del desarrollador.
   Verificar `ESTREACORI` y `ESTREACDES`.
3. Rollback: los `*-rollback.sql` restauran los dos SPs; la columna puede quedar (default 0, sin efecto) o borrarse
   después de restaurar los SPs y borrar `PRV_REACTIVAR_CONFIG_AL_DIA`.
