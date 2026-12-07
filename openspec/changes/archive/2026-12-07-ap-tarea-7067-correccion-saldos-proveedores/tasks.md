# Tasks

## 1. Base de datos (DESARROLLO)

Todos los objetos son nuevos: sin rollback. Se aplican en orden con el ok del programador
(`jkmate-apply`).

- [x] 1.1 Tabla `CORRECCIONES_SALDOS_PROV` y generador `GEN_CORRECCIONES_SALDOS_PROV`:
  `db-scripts/correccion_saldos_proveedores/pendientes/01-tabla-correcciones-saldos-prov.sql`.
  Verificar con `SELECT * FROM CORRECCIONES_SALDOS_PROV` (vacía) y que el generador existe.
- [x] 1.2 `PRV_GET_INCONS_SALDOS_PROV`: `pendientes/02-PRV_GET_INCONS_SALDOS_PROV.sql`. Verificar con
  `SELECT * FROM PRV_GET_INCONS_SALDOS_PROV(NULL, NULL, NULL)` que devuelve los 15 créditos de tipo 3
  de DESARROLLO (1, 1072, 1362, 2393, 2480, 36182 por redondeo; 19055 y 24456 pagados con pendiente
  sobrante; 18088, 18205, 21131 y 23499 con pagado mayor que el monto; 8659 sin pendiente; 16917 y
  36216 de varias cuotas), corregibles 1362, 8659, 19055 y 24456, y que un crédito consistente no
  aparece.
- [x] 1.3 `PRV_CORR_SALDO_FAVOR_PROV`: `pendientes/03-PRV_CORR_SALDO_FAVOR_PROV.sql`. Verificar que
  compila.
- [x] 1.4 `PRV_REARMAR_CUOTA_PROV`: `pendientes/04-PRV_REARMAR_CUOTA_PROV.sql`. Verificar que compila.
- [x] 1.5 `PROC_LIST_INCONS_SALDOS_PROV`: `pendientes/05-PROC_LIST_INCONS_SALDOS_PROV.sql`. Verificar
  que con `P_COD_PROVEEDOR` NULL devuelve las mismas filas que 1.2, con `RESULTADO` 1.
- [x] 1.6 `PROC_UPD_INCONS_SALDOS_PROV`: `pendientes/06-PROC_UPD_INCONS_SALDOS_PROV.sql`. Verificar
  que con `P_ITEMS` vacío devuelve `RESULTADO` 0 "No hay filas seleccionadas para corregir." y que con
  `'9;1'` devuelve `RESULTADO` 0 sin modificar nada.

## 2. Formulario y webservices

- [x] 2.1 Crear el formulario común `correccion_saldos_proveedores` ("Corrección de saldos de
  proveedores", módulo de compras/proveedores a confirmar al crearlo) con `jkmate-form-catalogo`
  (`crear_formulario`, con ok). Verificar que la carpeta
  `JK3-ADA/Forms/<cod>-correccion_saldos_proveedores/` queda montada y leer su `AGENTS.md`.
- [x] 2.2 Webservices con `crear_webservice_desde_procedure` (linkeados al formulario):
  `PROC_LIST_INCONS_SALDOS_PROV` y `PROC_UPD_INCONS_SALDOS_PROV`; y `linkear_webservice_formulario` de
  `PROC_GET_PROVEEDOR_X_FILTRO` (existente). Verificar los parámetros registrados contra
  `PARAMS_METODOS_WEBSERV` (`P_COD_PROVEEDOR`, `P_ITEMS` tipo texto, `P_COD_USUARIO`) y que los tres
  figuran en `dependencias/dependencias.json`.
  - Al implementar: `PROC_GET_PROVEEDOR_X_FILTRO` no es un webservice (no existe en
    `METODOS_WEBSERVICES`); el SELECT AJAX lo usa como `DATASET` del control, igual que `txtProveedores`
    en `1111210176-pagoaproveedores`, sin dependencia. Quedan dos webservices (111742008 y 111742009).
- [x] 2.3 Controles con `crear_control` (anchos con `RESPONSIVE`): `ddlProveedor` SELECT AJAX
  (`COD_TIPO_CONTROL` 17, dataset `PROC_GET_PROVEEDOR_X_FILTRO(@FILTRO)`), `btnBuscar`, `btnCorregir`
  y la grilla `grdInconsistencias`.
- [x] 2.4 Columnas de `grdInconsistencias` con `agregar_columna_grilla` (pasando `POSICION`
  explícito): `DESCRIPCION_TIPO`, `RAZON_SOCIAL`, `NRO_COMPROBANTE`, `COD_CREDITO_PROVEEDOR`, `PAGO`,
  `COD_SALDO_FAVOR`, `COD_MOVIMIENTO_FONDO`, `COD_MOVIMIENTO_REVERSION`, `FECHA`, y como INPUT TEXT con
  `jk_Numero`: `MONTO`, `PAGADO`, `PENDIENTE_ACTUAL`, `PENDIENTE_CORRECTO`, `DIFERENCIA`; `MOTIVO`;
  ocultas `TIPO_INCONSISTENCIA`, `COD_PROVEEDOR`, `CUOTA`, `CORREGIBLE`.
- [x] 2.5 Eventos (`crear_evento_formulario` / `crear_evento_control`, verificando el tipo de evento
  en `skills/esquema-eventos.json`): `FORM_SCRIPTS` con `buscarInconsistencias()` y
  `corregirSeleccionadas()`; `FORM_ONLOAD` con la grilla en multiselección; `onSelectItem` no hace
  falta; `click` de `btnBuscar` y `btnCorregir` que solo llaman a las funciones.
  - `buscarInconsistencias()`: `PROC_LIST_INCONS_SALDOS_PROV` con `P_COD_PROVEEDOR` del selector
    (omitido si está vacío) → `FuncionesGrillas.llenarGrilla`; sin filas = aviso "No hay
    inconsistencias"; error con `BSAlert`.
  - `corregirSeleccionadas()`: sin selección → aviso sin llamar; filtra `CORREGIBLE = 1` y avisa las
    excluidas; arma `P_ITEMS` (`TIPO;CLAVE` por línea, clave `COD_SALDO_FAVOR` o
    `COD_CREDITO_PROVEEDOR`); una sola llamada a `PROC_UPD_INCONS_SALDOS_PROV` con
    `P_COD_USUARIO` del usuario logueado; `RESULTADO` ≠ 1 → `BSAlert(MENSAJE_ERROR)`; éxito → informa
    corregidas, no corregidas y `MENSAJE_NO_CORREGIDAS`, y recarga.
  - Sin formateo de números por código (EVT-01) y un objeto de parámetros por llamada (EVT-02).
- [x] 2.6 `compilar_y_previsualizar` (`exitoso: true`) y releer en frío `form.json`/`form.html`
  buscando cada control y columna por su `ID`.

## 3. Verificación funcional en DESARROLLO

- [x] 3.1 Listado: sin proveedor, verificar que aparecen los 15 créditos de 1.2 con pendiente actual y
  correcto; con un proveedor, solo los suyos.
  - Verificado por SQL sobre `PROC_LIST_INCONS_SALDOS_PROV` (2026-12-03): 15 filas, corregibles 1362,
    8659, 19055 y 24456; con 1073743898 solo 16917, 18205 y 24456. Pantalla: pendiente de confirmar.
- [x] 3.2 Rearmado de un crédito pagado completo con pendiente inflado (escenario del crédito 4042, en
  DESARROLLO con los créditos 19055 o 24456): corregirlo y verificar por SQL `MONTO_CUOTA` de cada pago, que `PROC_PAGOS_PROVEEDORES` ya no lo
  trae y la fila en `CORRECCIONES_SALDOS_PROV` con `DETALLE_ANTERIOR`/`DETALLE_NUEVO`.
  - Corregido el 24456 por SQL: pagos 1 y 2 con `MONTO_CUOTA` 6.690.000 y 4.460.000, pago 3 en 0; sin
    pagos pendientes con `MONTO_CUOTA > 0` (filtro de `PROC_PAGOS_PROVEEDORES`); corrección 1.
- [x] 3.3 Rearmado de un crédito sin pagos con pendiente inflado (escenario 3969), con un fixture en
  `db-scripts/correccion_saldos_proveedores/datos-prueba/` porque DESARROLLO no tiene un crédito así
  corregible: el pago queda con `MONTO_CUOTA = MONTO`. Además, corregir el crédito 8659 (escenario
  "Crédito al que le falta el pendiente": pago 2 con `MONTO_CUOTA` 413.600 y pago 3 agregado por
  206.800) y el 1362 (redondeo: queda un pago pendiente de 0,01).
  - Fixture `datos-prueba/fixture-3.3-3.4-escenarios.sql` (UPDATE sobre 36190, 35189, 36102 y el saldo
    a favor 4974; estado previo en el archivo). 36190 quedó con 132.456; 8659 con pago 2 413.600 y pago
    3 206.800; 1362 con pago 3 de 0,01. Correcciones 2, 3 y 4.
- [x] 3.4 Pago revertido y saldo a favor de pago revertido: si DESARROLLO no tiene casos, armarlos con
  un fixture en `db-scripts/correccion_saldos_proveedores/datos-prueba/` (pagar una cuota parcial y
  revertir el movimiento con una versión que no limpie, o forzar los datos), y verificar los
  escenarios de los créditos 3993 y del saldo a favor 137 de la spec (incluido el pago nuevo al final
  cuando el último quedó cancelado).
  - Correcciones OK con el fixture: 35189 (escenario 3993: pago 1 sin pagar y en 0, pago 2 con
    7.110.000, una sola fila tipo 2 aunque se envió 2 y 3), 36102 (pago 3 nuevo de 45.660 con el
    vencimiento del pago 1) y saldo a favor 4974 borrado con todos sus campos en `DETALLE_ANTERIOR`.
  - La fila de tipo 2 no mostraba el importe pagado con el movimiento revertido (la spec pide "el
    importe 299.467,13"). Corregido con `aplicados/20261203-07-PRV_GET_INCONS_SALDOS_PROV-importe-tipo2.sql`
    (respaldo en `rollback/20261203-07-...-rollback.sql`): en tipo 2, `PAGADO` = `MONTO_PAGADO` del pago
    inválido; en tipo 3 sigue siendo lo pagado válido. Verificado forzando de nuevo el pago 1 del 36102
    (fila tipo 2 con `PAGADO` 45.660) y restaurándolo; el 19055 (tipo 3) sigue con `PAGADO` 3.552.802.
- [x] 3.5 No corregibles y revalidación: un crédito con pagado mayor que el monto sale con
  `CORREGIBLE = 0`, se excluye al corregir con aviso; corregir dos veces la misma fila informa "ya no
  es inconsistente"; corregir solo una parte de las filas corregibles deja las demás sin tocar.
  - Por SQL: `'3;24456\n3;18088'` → 0 corregidas, "Credito 24456: ya no es inconsistente." y el motivo
    de pagado mayor que el monto del 18088; el 19055 sigue listado. El filtro `CORREGIBLE = 1` del JS
    (`corregirSeleccionadas`) queda para la prueba en pantalla.
- [x] 3.6 Sin regresión en la ficha `1111210176-pagoaproveedores`: para un proveedor corregido, la
  grilla y "Pendiente de imputar" muestran lo esperado; y los informes de cuenta corriente
  (`CTA_CTE_PROVEEDOR_SALDO`, `CTA_CTE_PROVEEDOR_FECHA`) no muestran los pagos en 0.
  - Por SQL: `CTA_CTE_PROVEEDOR_SALDO` no lee `CUOTAS_PROVEEDORES`; `CTA_CTE_PROVEEDOR_FECHA` solo suma
    pagos con `FECHA_PAGO`, así que los pagos en 0 sin fecha no aparecen.
  - Ficha en pantalla confirmada por el desarrollador (2026-12-07), proveedor 1073743898 (crédito 24456).

## 4. Testing automatizado (Playwright)

- [x] 4.1 Agregar `correccion_saldos_proveedores` a `playwright/formularios.json` (ritual smoke
  genérico, sin spec puntual) y correr `npm test -- -g "correccion_saldos_proveedores"`. Verificar que
  pasa (smoke: abre y los controles responden; el circuito se cubre en el grupo 3).
  - Agregado al manifiesto. Corrida 2026-12-03: exit 78, DESARROLLO inalcanzable (test omitido, no
    fallido). Corrida 2026-12-07 `--project=DESARROLLO`: 1 passed, exit 0
    (`111741734-correccion_saldos_proveedores`).

## Workflow follow-up

- Despliegue en Oasis, fuera de este change: migración por ClienteFlutterMigraciones y envío del
  formulario por el VCS (`jkmate-form-checkout`). En Oasis, listar primero y revisar los casos con el
  cliente antes de corregir (39 créditos corregibles, 2 no corregibles y el saldo a favor 137 en la
  copia del 17/09/2026).
- Archivar con `jkmate-archive`.
