# Tasks

## 1. Base de datos (DESARROLLO)

Todos los objetos son nuevos: sin rollback. Se aplican en orden con el ok del programador
(`jkmate-apply`).

- [ ] 1.1 Tabla `CORRECCIONES_SALDOS_PROV` y generador `GEN_CORRECCIONES_SALDOS_PROV`:
  `db-scripts/correccion_saldos_proveedores/pendientes/01-tabla-correcciones-saldos-prov.sql`.
  Verificar con `SELECT * FROM CORRECCIONES_SALDOS_PROV` (vacía) y que el generador existe.
- [ ] 1.2 `PRV_GET_INCONS_SALDOS_PROV`: `pendientes/02-PRV_GET_INCONS_SALDOS_PROV.sql`. Verificar con
  `SELECT * FROM PRV_GET_INCONS_SALDOS_PROV(NULL, NULL, NULL)` que devuelve los 10 créditos
  inconsistentes de DESARROLLO (tipo 3) y que un crédito consistente no aparece.
- [ ] 1.3 `PRV_CORR_SALDO_FAVOR_PROV`: `pendientes/03-PRV_CORR_SALDO_FAVOR_PROV.sql`. Verificar que
  compila.
- [ ] 1.4 `PRV_REARMAR_CUOTA_PROV`: `pendientes/04-PRV_REARMAR_CUOTA_PROV.sql`. Verificar que compila.
- [ ] 1.5 `PROC_LIST_INCONS_SALDOS_PROV`: `pendientes/05-PROC_LIST_INCONS_SALDOS_PROV.sql`. Verificar
  que con `P_COD_PROVEEDOR` NULL devuelve las mismas filas que 1.2, con `RESULTADO` 1.
- [ ] 1.6 `PROC_UPD_INCONS_SALDOS_PROV`: `pendientes/06-PROC_UPD_INCONS_SALDOS_PROV.sql`. Verificar
  que con `P_ITEMS` vacío devuelve `RESULTADO` 0 "No hay filas seleccionadas para corregir." y que con
  `'9;1'` devuelve `RESULTADO` 0 sin modificar nada.

## 2. Formulario y webservices

- [ ] 2.1 Crear el formulario común `correccion_saldos_proveedores` ("Corrección de saldos de
  proveedores", módulo de compras/proveedores a confirmar al crearlo) con `jkmate-form-catalogo`
  (`crear_formulario`, con ok). Verificar que la carpeta
  `JK3-ADA/Forms/<cod>-correccion_saldos_proveedores/` queda montada y leer su `AGENTS.md`.
- [ ] 2.2 Webservices con `crear_webservice_desde_procedure` (linkeados al formulario):
  `PROC_LIST_INCONS_SALDOS_PROV` y `PROC_UPD_INCONS_SALDOS_PROV`; y `linkear_webservice_formulario` de
  `PROC_GET_PROVEEDOR_X_FILTRO` (existente). Verificar los parámetros registrados contra
  `PARAMS_METODOS_WEBSERV` (`P_COD_PROVEEDOR`, `P_ITEMS` tipo texto, `P_COD_USUARIO`) y que los tres
  figuran en `dependencias/dependencias.json`.
- [ ] 2.3 Controles con `crear_control` (anchos con `RESPONSIVE`): `ddlProveedor` SELECT AJAX
  (`COD_TIPO_CONTROL` 17, dataset `PROC_GET_PROVEEDOR_X_FILTRO(@FILTRO)`), `btnBuscar`, `btnCorregir`
  y la grilla `grdInconsistencias`.
- [ ] 2.4 Columnas de `grdInconsistencias` con `agregar_columna_grilla` (pasando `POSICION`
  explícito): `DESCRIPCION_TIPO`, `RAZON_SOCIAL`, `NRO_COMPROBANTE`, `COD_CREDITO_PROVEEDOR`, `PAGO`,
  `COD_SALDO_FAVOR`, `COD_MOVIMIENTO_FONDO`, `COD_MOVIMIENTO_REVERSION`, `FECHA`, y como INPUT TEXT con
  `jk_Numero`: `MONTO`, `PAGADO`, `PENDIENTE_ACTUAL`, `PENDIENTE_CORRECTO`, `DIFERENCIA`; `MOTIVO`;
  ocultas `TIPO_INCONSISTENCIA`, `COD_PROVEEDOR`, `CUOTA`, `CORREGIBLE`.
- [ ] 2.5 Eventos (`crear_evento_formulario` / `crear_evento_control`, verificando el tipo de evento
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
- [ ] 2.6 `compilar_y_previsualizar` (`exitoso: true`) y releer en frío `form.json`/`form.html`
  buscando cada control y columna por su `ID`.

## 3. Verificación funcional en DESARROLLO

- [ ] 3.1 Listado: sin proveedor, verificar que aparecen los 10 créditos de tipo 3 de DESARROLLO con
  pendiente actual y correcto; con un proveedor, solo los suyos.
- [ ] 3.2 Rearmado de un crédito pagado completo con pendiente inflado (escenario del crédito 4042):
  corregirlo y verificar por SQL `MONTO_CUOTA` de cada pago, que `PROC_PAGOS_PROVEEDORES` ya no lo
  trae y la fila en `CORRECCIONES_SALDOS_PROV` con `DETALLE_ANTERIOR`/`DETALLE_NUEVO`.
- [ ] 3.3 Rearmado de un crédito sin pagos con pendiente inflado (escenario 3969): el pago queda con
  `MONTO_CUOTA = MONTO`.
- [ ] 3.4 Pago revertido y saldo a favor de pago revertido: si DESARROLLO no tiene casos, armarlos con
  un fixture en `db-scripts/correccion_saldos_proveedores/datos-prueba/` (pagar una cuota parcial y
  revertir el movimiento con una versión que no limpie, o forzar los datos), y verificar los
  escenarios de los créditos 3993 y del saldo a favor 137 de la spec (incluido el pago nuevo al final
  cuando el último quedó cancelado).
- [ ] 3.5 No corregibles y revalidación: un crédito con pagado mayor que el monto sale con
  `CORREGIBLE = 0`, se excluye al corregir con aviso; corregir dos veces la misma fila informa "ya no
  es inconsistente".
- [ ] 3.6 Sin regresión en la ficha `1111210176-pagoaproveedores`: para un proveedor corregido, la
  grilla y "Pendiente de imputar" muestran lo esperado; y los informes de cuenta corriente
  (`CTA_CTE_PROVEEDOR_SALDO`, `CTA_CTE_PROVEEDOR_FECHA`) no muestran los pagos en 0.

## 4. Testing automatizado (Playwright)

- [ ] 4.1 Agregar `correccion_saldos_proveedores` a `playwright/formularios.json` (ritual smoke
  genérico, sin spec puntual) y correr `npm test -- -g "correccion_saldos_proveedores"`. Verificar que
  pasa (smoke: abre y los controles responden; el circuito se cubre en el grupo 3).

## Workflow follow-up

- Despliegue en Oasis, fuera de este change: migración por ClienteFlutterMigraciones y envío del
  formulario por el VCS (`jkmate-form-checkout`). En Oasis, listar primero y revisar los casos con el
  cliente antes de corregir (39 créditos corregibles, 2 no corregibles y el saldo a favor 137 en la
  copia del 17/09/2026).
- Archivar con `jkmate-archive`.
