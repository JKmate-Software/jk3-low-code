# Tasks

## 1. Prerrequisitos y base de datos

- [x] 1.1 Aplicar en DESARROLLO el script 38 del repositorio de migraciones (`apt-movfondos-total-exacto`,
  modifica `PROC_GRABAR_MOV_FONDOS_JK3`) desde la GUI de ClienteFlutterMigraciones. Verificar: la
  consulta de migraciones pendientes ya no lo lista y `extract_ddl` de `PROC_GRABAR_MOV_FONDOS_JK3`
  muestra la versión del script.
- [x] 1.2 Crear la excepción `EX_DEV_SALDOS_FAVOR`
  (`db-scripts/devolucion_masiva_saldos_favor/pendientes/01-ex_dev_saldos_favor.sql`). Verificar:
  `SELECT` sobre `RDB$EXCEPTIONS` la devuelve.
- [x] 1.3 Crear la tabla `SEMI_DEV_SALDOS_FAVOR` (`pendientes/02-semi_dev_saldos_favor.sql`).
  Verificar: `RDB$RELATION_FIELDS` lista sus 9 columnas y existe `PK_SEMI_DEV_SALDOS_FAVOR`.
- [x] 1.4 Crear los privados `PRV_GET_NRO_TENTATIVO_TAL`, `PRV_GET_CTAS_DEBE_DEV_SALDO`,
  `PRV_GET_PLAN_DEV_SALDOS_FAV` y `PRV_VAL_PARAMS_DEV_SALDOS` (`pendientes/03` a `06`, en orden).
  Verificar con `SELECT`:
  - `PRV_GET_NRO_TENTATIVO_TAL(1073742685)` (manual) devuelve MAX + 1 de `COMPROBANTES` de ese
    talonario, y con un talonario automático (p. ej. 1073741826) `GEN_ID(GENERADOR, 0) + 1` sin
    mover el generador (dos llamadas seguidas devuelven lo mismo).
  - `PRV_GET_CTAS_DEBE_DEV_SALDO` sobre un saldo cuyo pago tiene una cuenta al haber devuelve una
    línea por el saldo; sobre uno con varias cuentas, las líneas suman exactamente el saldo.
- [x] 1.5 Crear los públicos de carga y lote: `PROC_INS_SEMI_DEV_SALDOS_FAV`,
  `PROC_INS_SEMI_DEV_SALDOS_XLS`, `PROC_GET_SEMI_DEV_SALDOS_FAV`, `PROC_SEL_SEMI_DEV_SALDOS_FAV` y
  `PROC_DEL_SEMI_DEV_SALDOS_FAV` (`pendientes/07` a `11`, más la corrección `pendientes/08b`). Verificar con `SELECT` en DESARROLLO:
  - INS por rango de fechas devuelve `FILTRO` y `CANTIDAD` > 0; repetirlo con el mismo `FILTRO` no
    duplica filas; sin fechas, `RESULTADO = 0`.
  - XLS con un BLOB de 3 pares (uno válido, uno inexistente, uno ya devuelto) devuelve 2 filas `O`
    con su `MOTIVO` y la fila `R` con `CANTIDAD = 1`.
  - GET devuelve las filas del lote; SEL con `P_COD_SALDO_A_FAVOR` NULL y 0 deja `CANTIDAD_SEL = 0`;
    DEL con NULL borra el lote.
- [x] 1.6 Crear `PROC_GET_SEMI_DEV_SAL_PREVIEW` y `PROC_UPD_SEMI_DEV_SALDOS_FAV`
  (`pendientes/12` y `13`). Verificar con `SELECT` sobre un lote de prueba de 3 saldos (dos del mismo
  cliente y fecha): la previsualización en modalidad `C` da 2 filas `D` y 1 `T`, en `S` da 3 `D`; sin
  talonario, `RESULTADO = 0`. La generación se prueba en el grupo 5.
- [x] 1.7 Validar que la cuenta haber esté habilitada al haber para el tipo de comprobante
  (`pendientes/14-prv_val_params_dev_saldos.sql`, `CREATE OR ALTER` de `PRV_VAL_PARAMS_DEV_SALDOS`
  con la misma firma; respaldo en `rollback/14-prv_val_params_dev_saldos-rollback.sql`). Verificar:
  la previsualización con una cuenta sin `CUENTAS_TIPOS_COMPROBANTES` al haber para el tipo devuelve
  `RESULTADO = 0` con "La cuenta haber no esta habilitada…".
- [x] 1.8 Validar terceros y centros de costo de cada devolución antes de grabarla
  (`pendientes/15-proc_upd_semi_dev_saldos_fav.sql`, `CREATE OR ALTER` de
  `PROC_UPD_SEMI_DEV_SALDOS_FAV` con la misma firma: llama a `PROC_VAL_CC_3RO_MOV_FONDO` antes de
  `PROC_GRABAR_MOV_FONDOS_JK3`; respaldo en `rollback/15-proc_upd_semi_dev_saldos_fav-rollback.sql`).
  El masivo no imputa centros de costo: con `PRJ_PLENITUD`, si una cuenta los exige se rechaza el lote
  con el mensaje del individual (decisión del desarrollador, 2026-12-09). Verificar: en DESARROLLO
  (`PRJ_PLENITUD`) generar con la cuenta 1073742196 (`ASIGNA_CENTRO_COSTO = 1`) devuelve
  `EX_DEV_SALDOS_FAVOR` "…no tienen CC…" y no graba nada.

## 2. Formulario y estructura

- [x] 2.1 Crear el formulario común `abm/devolucion_masiva_saldos_favor` ("Devolución masiva de saldos
  a favor") con `jkmate-form-catalogo` (`crear_formulario`, sin `nombreTabla`; módulos y categoría a
  confirmar en el ok del skill). Verificar: carpeta `JK3-ADA/Forms/<cod>-devolucion_masiva_saldos_favor/`
  montada y su `AGENTS.md` leído antes de seguir.
- [x] 2.2 Crear los controles de filtros con `crear_control`: `FECHA_DESDE` y `FECHA_HASTA`
  (`INPUT DATE2`), `COD_CLIENTE` (mismo tipo de control y dataset de búsqueda de cliente que usa
  `100841290-devolucion_saldos_favor`, a confirmar en su `form.json`), `ESTADO_CLIENTE` (`SELECT`
  fijo: Todos / ACTIVO / INACTIVO / Sin solicitudes), `CONCEPTO_FILTRO` (`INPUT`), botones
  `BTN_BUSCAR`, `BTN_IMPORTAR_EXCEL` (con `INPUT` file `ARCHIVO_EXCEL`) y `BTN_LIMPIAR`; anchos solo
  por `RESPONSIVE`.
- [x] 2.3 Crear `GRILLA_SALDOS` (`SELGRID`) con `crear_control` y sus columnas con
  `agregar_columna_grilla` (`POSICION` explícita en cada una): `SELECCION`, `FECHA`,
  `NRO_COMPROBANTE`, `COD_MOVIMIENTO_FONDO`, `CLIENTE`, `NRO_DOCUMENTO`, `ESTADO_CLIENTE`,
  `CONCEPTO`, `MONTO` y `SALDO` (`jk_Numero`), `COD_SALDO_A_FAVOR` oculta. Totales `CANTIDAD_SEL` y
  `TOTAL_SEL` (`jk_Moneda`, solo lectura).
- [x] 2.4 Crear los parámetros con `crear_control`: `MODALIDAD` (`SELECT`: Una por saldo `S` / Una
  por cliente `C`), `FECHA_DEV` (`INPUT DATE2`), `COD_TIPO_COMPROBANTE` (`SELECT AJAX`,
  `PROC_GET_TIPO_COMP_X_TCUSUMOD`), `COD_TALONARIO` (`SELECT AJAX`, `PROC_GET_TALONARIOS_ACT_X_TC`),
  `COD_CUENTA_HABER` (`SELECT AJAX`, `PROC_BUSCAR_CUENTAS_FONDOS_JK3`), `CONCEPTO` (`INPUT`, opcional)
  y botones `BTN_PREVISUALIZAR` y `BTN_GENERAR`.
- [x] 2.5 Crear `GRILLA_PREVIEW` y `GRILLA_RESULTADO` (`SELGRID`) con `crear_control` +
  `agregar_columna_grilla`: preview con `TIPO_FILA`, `FECHA`, `CLIENTE`, `CANT_DEVOLUCIONES`,
  `CANT_SALDOS`, `IMPORTE`; resultado con `FECHA`, `CLIENTE`, `CANT_SALDOS`, `IMPORTE`,
  `NRO_COMPROBANTE`, `COD_MOVIMIENTO_FONDO`. Más `GRILLA_OMITIDOS` (`FILA`, `COD_MOVIMIENTO_FONDO`,
  `COD_CLIENTE`, `MOTIVO`) para las filas del Excel no cargadas.
- [x] 2.6 Alta y linkeo de webservices con `crear_webservice_desde_procedure` (linkea en la misma
  llamada) para los 7 públicos del grupo 1, y `linkear_webservice_formulario` para
  `PROC_GET_TIPO_COMP_X_TCUSUMOD`, `PROC_GET_TALONARIOS_ACT_X_TC`, `PROC_BUSCAR_CUENTAS_FONDOS_JK3` y
  `PROC_GET_FORMATO_COMPROBANTE`. Verificar con `consultar_parametros_webservice` que cada parámetro
  coincide con la firma del SP (`P_PARES` como `Text`) y que `dependencias/dependencias.json` los lista.
  (Hecho: 111742014 a 111742020 creados; linkeados 111741979, 10084677 y 111741472. No hay webservice de
  `PROC_BUSCAR_CUENTAS_FONDOS_JK3`: el combo `COD_CUENTA_HABER` lo usa como `DATASET` y no hace falta.)
- [x] 2.7 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificación en frío: buscar en
  `form.json`/`form.html` recién leídos cada ID de los controles y columnas de 2.2 a 2.5.
- [x] 2.8 Habilitar el formulario también en el módulo Fondos (`MODULO_FONDOS = 1`, además de Ventas,
  como el individual 100841290): el tipo "Devolución saldo a favor" se habilita por módulo y en
  DESARROLLO solo está en `MOD_FONDOS`. Verificar en `form.json` y en el menú del módulo Fondos.

## 3. Eventos: carga, Excel y selección

- [x] 3.1 `SCRIPT` del formulario (`crear_evento_formulario`) con las funciones `buscarSaldos`,
  `importarExcel`, `cargarGrillaSaldos`, `seleccionarSaldo`, `limpiarLote` y la variable del
  `FILTRO` del lote; `onLoad` setea `FECHA_DEV` en hoy y `MODALIDAD` en `S`. Todo fallo de
  webservice o `RESULTADO <> 1` con `BSAlert`.
- [x] 3.2 `BTN_BUSCAR` (`crear_evento_control`, `click`): `PROC_INS_SEMI_DEV_SALDOS_FAV` con fechas
  por `moment(...).format('YYYY-MM-DD')`, guarda el `FILTRO` y refresca `GRILLA_SALDOS` con
  `PROC_GET_SEMI_DEV_SALDOS_FAV` y los totales. Verificar en la vista previa: buscar dos veces el
  mismo rango no duplica filas; sin fechas muestra el `MENSAJE_ERROR`.
- [x] 3.3 `BTN_IMPORTAR_EXCEL`: lee el archivo con `FileReader` + `XLSX.read`, arma
  `COD_MOVIMIENTO_FONDO;COD_CLIENTE` por línea y llama una sola vez a `PROC_INS_SEMI_DEV_SALDOS_XLS`;
  las filas `O` van a `GRILLA_OMITIDOS`. Verificar con `DEVOLUCIONES.xlsx` de `workspace/D-7130`
  (o una copia con un par inválido agregado): carga los válidos y lista el inválido con su motivo.
- [x] 3.4 Selección: evento de selección de fila de `GRILLA_SALDOS` (tipo de evento confirmado en
  `relaciones_controles` de `skills/esquema-eventos.json` para `SELGRID` antes de crearlo) y
  "seleccionar todos" llaman a `PROC_SEL_SEMI_DEV_SALDOS_FAV` y actualizan `CANTIDAD_SEL`/`TOTAL_SEL`;
  `BTN_LIMPIAR` llama a `PROC_DEL_SEMI_DEV_SALDOS_FAV` y vacía las grillas. Verificar: deseleccionar
  un saldo baja cantidad y total; Limpiar deja 0 filas del `FILTRO` en `SEMI_DEV_SALDOS_FAVOR`.
- [x] 3.5 `compilar_y_previsualizar` y relectura en frío de cada `eventos/*.js` creado contra el
  código enviado.

## 4. Eventos: parámetros, previsualización y generación

- [x] 4.1 Combos: `COD_TIPO_COMPROBANTE` con `PTIPO_COMPROBANTE` 'Devolución saldo a favor',
  `_usuario` y `_modulo`; al cambiar, recarga `COD_TALONARIO`; `COD_CUENTA_HABER` precarga la cuenta
  de código 28109501 si existe. Verificar en la vista previa de DESARROLLO: aparece el tipo
  1073742272 y su talonario 1073742685.
- [x] 4.2 `BTN_PREVISUALIZAR`: `PROC_GET_SEMI_DEV_SAL_PREVIEW` y carga de `GRILLA_PREVIEW`.
  Verificar: sin talonario muestra el `MENSAJE_ERROR`; con el lote de 3.2 muestra devoluciones y
  totales por fecha, y `SEMI_COMPROBANTES`/`MOVIMIENTOS_FONDOS` no cambian.
- [x] 4.3 `BTN_GENERAR`: confirmación con la cantidad e importe de la previsualización,
  `PROC_UPD_SEMI_DEV_SALDOS_FAV` con `_usuario.COD_USUARIO_CAJA`, `_usuario.COD_USUARIO` y `_modulo`;
  con éxito carga `GRILLA_RESULTADO`, muestra "Se generaron N devoluciones por un total de X", llama a
  `PROC_DEL_SEMI_DEV_SALDOS_FAV` y vacía `GRILLA_SALDOS`. Con `RESULTADO = 0` o excepción, `BSAlert`
  y no limpia el lote.
- [x] 4.4 Impresión de una devolución desde `GRILLA_RESULTADO` con `PROC_GET_FORMATO_COMPROBANTE`,
  como el individual. Verificar: abre el comprobante generado.
- [x] 4.5 `compilar_y_previsualizar` y relectura en frío de los eventos de este grupo.

Notas de la verificación (2026-12-09, Claude in Chrome sobre DESARROLLO, módulo Fondos):
- Correcciones que salieron de la prueba (compiladas y verificadas en `form.json`/BD):
  - Combos `COD_TIPO_COMPROBANTE`/`COD_TALONARIO`/`COD_CUENTA_HABER` sin `CAMPO_FILTRO`: el buscador
    ignoraba los `filtros` y devolvía vacío. Se cargó `CAMPO_FILTRO` (`TIPO_COMPROBANTE;COD_USUARIO;MODULO`
    y `COD_TIPO_COMPROBANTE`) reenviando `DATASET`/`CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET` en la misma
    llamada (`modificar_control` con solo `CAMPO_FILTRO` los borra).
  - El servidor rechaza enteros en `null` ("Input string was not in a correct format"): todas las
    llamadas pasan por `ejecutarWs`, que omite los parámetros sin valor.
  - El `jkselect.js` servido no tiene `searchConRes`: `preseleccionarItem` llama al buscador con
    `WebapiJKMT.llamada` sobre `ajaxurl` + `filtros`.
- 4.1: tipo 1073742272 y talonario 1073742685 se precargan solos. La cuenta 28109501 no existe en
  DESARROLLO y el tipo 1073742272 no tiene cuentas en `CUENTAS_TIPOS_COMPROBANTES` (combo de cuenta
  vacío): la precarga de la cuenta no se pudo ver funcionando.
- 4.2: probado eligiendo a mano la cuenta 1073742196 (no habilitada para el tipo; el SP no lo valida).
- Lotes de prueba 2795681 y 2795682 borrados con `PROC_DEL_SEMI_DEV_SALDOS_FAV`.

## 5. Pruebas funcionales en DESARROLLO

- [x] 5.1 Talonario manual (1073742685), modalidad por saldo, 3 saldos: se generan 3 movimientos y
  comprobantes con números consecutivos, `SALDOS_A_FAVOR.SALDO = 0` y `COD_MOVIMIENTO_FONDO_DEV`
  cargado, `NUMEROS_EMITIR` en el siguiente y ninguna fila residual en `SEMI_COMPROBANTES`/
  `SEMI_MOVIMIENTOS_FONDOS`. Verificar con `SELECT`.
- [x] 5.2 Talonario automático: asociar un talonario automático al tipo 1073742272 con un script de
  `db-scripts/devolucion_masiva_saldos_favor/datos-prueba/` y generar 2 devoluciones. Verificar que
  el número de cada comprobante es el del generador sin huecos y que las `SEMI_*` se borraron.
- [x] 5.3 (Parcial; el resto se delega al usuario, decisión del desarrollador 2026-12-09: la agrupación
  por cliente se generó en DESARROLLO; la devolución aparte para el saldo posterior a `FECHA_DEV`
  solo se verificó en la previsualización. Las observaciones se resuelven en un change nuevo.) Modalidad por cliente con un cliente de 2 saldos en fechas distintas (una posterior a
  `FECHA_DEV`): 2 devoluciones, la posterior con su propia fecha.
- [x] 5.4 Prorrateo: un saldo cuyo pago tiene varias cuentas al haber; el movimiento tiene una línea
  al debe por cuenta, redondeadas a 2 decimales, y debe = haber.
- [x] 5.5 Comparación con el individual: devolver un saldo con `100841290` y otro con el formulario
  nuevo; `COMPROBANTES`, `DET_COMPROBANTES`, `MOVIMIENTOS_FONDOS` y `DET_MOVIMIENTOS_FONDOS` coinciden
  salvo número, fecha de carga, concepto y leyenda. Dejar la comparación en
  `docs/explorations/7131-comparacion-individual.md`.
- [x] 5.6 Atomicidad y concurrencia: con un lote cargado, devolver uno de sus saldos por el
  individual y luego Generar; devuelve `RESULTADO = 0` con ese saldo y no graba ninguna devolución
  (conteo de `MOVIMIENTOS_FONDOS` sin cambios).
- [x] 5.7 (Delegada al usuario, decisión del desarrollador 2026-12-09: en DESARROLLO hay solo 80 saldos
  utilizables. Las observaciones del usuario se resuelven en un change nuevo.) Volumen: lote de ~1300 saldos en modalidad por saldo; medir tiempo de previsualización y
  generación y confirmar que no supera el timeout del webservice (si lo supera, volver a diseño:
  partir por fecha, ver Risks).
- [x] 5.8 Repetir el proceso sobre el mismo rango: los saldos devueltos ya no aparecen.

Notas de las pruebas funcionales (2026-12-09, módulo Fondos, usuario 370):
- Datos de prueba insertados directo en DESARROLLO
  (`db-scripts/devolucion_masiva_saldos_favor/datos-prueba/7131-cuenta-y-talonario-automatico.sql`, con el
  inverso en el encabezado): cuenta 1073742196 al haber para el tipo 1073742272 y talonario automático
  463 asociado al tipo. `PROCESOS_SISTEMAS.MODULO_FONDOS = 1` para 111741735 (task 2.8).
- 1.7: con la cuenta 1073742158 (no habilitada) la previsualización muestra "La cuenta haber no esta
  habilitada al haber para el tipo de comprobante."; con 1073742196 previsualiza.
- 4.3 / 5.1: saldos 27401-27403 (talonario manual 1073742685, por saldo) → D-0001-00000001..3, mov.
  1075051964-66, `NUMEROS_EMITIR` = 4, `SEMI_*` y lote en 0. 4.3 camino de error: ver 5.3.
- 4.4: la fila de `GRILLA_RESULTADO` abre `CR_ComprobanteFondo` de D-0001-00000001.
- 5.2 / 5.4: Excel con saldos 27413, 27414 y 15117 (talonario 463) → P-0001-00800010..12, generador
  800009 → 800012 sin huecos. 15117 (3 cuentas al haber en el pago) quedó con 3 líneas al debe
  (249349704,40 + 29123538,35 + 21767092,25 = 300240335 = haber).
- 5.3: previsualización OK (cliente 392718, `FECHA_DEV` 01/12/2019: una devolución al 01/12 y la del
  saldo del 10/12/2019 con su fecha). La generación falló por período cerrado (hasta 2022-01-13):
  `EX_DEV_SALDOS_FAVOR` "No se pudo grabar la devolucion 1 ... periodo cerrado", sin grabar nada,
  generador intacto y lote conservado (sirve de prueba de atomicidad). Falta generarla con datos en
  período abierto: en DESARROLLO no queda ningún cliente con 2 saldos pendientes posteriores al cierre.
- 5.5 bloqueada: con `PRJ_PLENITUD` el ABM de movimientos de fondos del individual valida
  `PROC_VAL_CC_3RO_MOV_FONDO` ("Las siguientes cuentas no tienen CC: ANTICIPOS IRACIS, PRESTAMOS
  OTORGADOS AL PERSONAL") y no graba sin imputar centros de costo. El masivo no carga
  `IMPUTACIONES_DET_FONDOS` (mov. 1075051964 y 1075051970 sin imputaciones en cuentas con
  `ASIGNA_CENTRO_COSTO = 1`; el pago origen del saldo 27401 sí tenía). Pendiente de decisión de diseño.
- 1.8 (script 15 aplicado): lote 2795686 (saldo 27404, cuenta 1073742196) → `EX_DEV_SALDOS_FAVOR`
  "Devolucion 1 (cliente 470589): Las siguientes cuentas no tienen CC: ANTICIPOS IRACIS, PRESTAMOS
  OTORGADOS AL PERSONAL. No se grabo ninguna devolucion."; `MOVIMIENTOS_FONDOS`, generador 463 y saldo
  sin cambios. Desde aquí, en DESARROLLO solo se pueden generar devoluciones cuyas cuentas (debe y
  haber) no exijan CC: 5.3, 5.5, 5.6 y 5.7 necesitan datos así.
- Repetición después de los scripts 14 y 15 (cuenta haber de prueba 1073742338 BANCO ATLAS, sin CC,
  `POR_DEFECTO = 1` para el tipo; en DESARROLLO hay 80 saldos pendientes sin cuentas con CC, 2012-2017):
  - 5.6: lote 2795687 (saldos 11438 y 11439); 11439 devuelto por el individual (mov. 1075051981);
    Generar → `RESULTADO = 0` "1 saldo(s) cambiaron … Saldos: 11439", sin grabar nada.
    Nota: la confirmación previa mostraba "2 devoluciones por 62200" (el importe ya sale del saldo
    actual): queda inconsistente con la cantidad, pero el SP lo frena.
  - 5.5: 11438 por el masivo (mov. 1075051982, P-0001-00800013) contra 11439 por el individual.
    Comparación en `docs/explorations/7131-comparacion-individual.md`. Coinciden cuentas, ítems,
    leyendas y comprobante. Difieren el concepto (esperado), el número (en DESARROLLO el ABM no usa
    el generador del talonario 463) y `COMPROBANTES.COD_MOVIMIENTO_FONDO`, que el individual vincula
    en DESARROLLO (se mantiene sin vincular, decisión del desarrollador 2026-12-09).
  - 5.3 (parcial): cliente 311380, saldos 8175 y 8176, modalidad `C` → 1 devolución con los 2 saldos
    (mov. 1075051983, P-0001-00800014, debe = haber, concepto "Devolucion saldos a favor"). El caso
    del saldo posterior a `FECHA_DEV` solo se vio en la previsualización: los saldos sin CC son de
    2012-2017 y una `FECHA_DEV` anterior a ellos cae en el período cerrado.
  - 5.7 sin datos: hay 80 saldos utilizables, no ~1300.
- Residuo: el ABM individual cancelado dejó 1 `SEMI_MOVIMIENTOS_FONDOS`, 2 `SEMI_DET_MOVIMIENTOS_FONDOS`
  y 1 `SEMI_COMPROBANTES` (no son del SP del change).

## 6. Testing automatizado (Playwright)

- [x] 6.1 Agregar el formulario a `playwright/formularios.json` (`codProcesoSistema` nuevo,
  `proceso` `devolucion_masiva_saldos_favor`, módulos) y correr
  `npm test -- -g "devolucion_masiva_saldos_favor"` con el toolchain de `playwright/README.md` (sin
  `npm install` en `playwright/`). Cubre el smoke: el formulario abre y sus controles responden; no
  hace falta spec puntual.

## 7. Verificación manual

- [x] 7.1 Layout de filtros, grillas y parámetros en la vista previa (`capturar_vista_previa_formulario`),
  confirmado por el desarrollador con captura.

## Workflow follow-up

- Archivar con `jkmate-archive`: migración de los scripts aplicados a ClienteFlutterMigraciones y
  envío del formulario a la central con `jkmate-form-checkout` (`enviar_formulario_vcs`).
- Liberar la inspección de `100841290-devolucion_saldos_favor` (`liberar_inspeccion_formulario`) si
  ya no se usa como referencia.
