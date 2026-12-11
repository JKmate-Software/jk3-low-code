## 1. Prerrequisitos

- [ ] 1.1 Pedirle a DENCINADEV-PROMED que envíe o libere el frame `abm/DlgBuscarContrado` (1111210199),
  tomado desde el 28/08/2025, y luego solicitarlo y tomarlo con `jkmate-form-checkout`. Verificar con
  `buscar_formulario_vcs` (filtro `DlgBuscarContrado`) que queda tomado por este desarrollador. Si no se
  libera, seguir con los grupos 2, 4 y 5 y dejar el 3 pendiente.
- [ ] 1.2 Tomar `abm/ModificarCuota` (1111210252, hoy SOLICITUD APROBADA) con `jkmate-form-checkout` y leer
  su `AGENTS.md`. Guardar copia del `FORM_SCRIPTS` vigente (`COD_MODIFICACION` 20, con
  `registrarContactoModCuota`) y, si ya se tomó, del `FORM_SCRIPTS` del frame, para la comparación en frío.
  Verificar que el `FORM_SCRIPTS` montado contiene `registrarContactoModCuota` y `concatenarAviso`.

## 2. Base de datos

- [ ] 2.1 Aplicar `db-scripts/ModificarCuota/pendientes/01-create-proc-list-contratos-cuota-per.sql`.
  Verificar en DESARROLLO: `SELECT * FROM PROC_LIST_CONTRATOS_CUOTA_PER(NULL, 'GOMEZ', NULL, NULL, 1)` trae
  titulares y adherentes; por carnet de un contrato sin filas en `CONFIG_CUOTA_PER_CLIENTES` devuelve al
  titular; sin filtros no devuelve filas. Medir el tiempo de la búsqueda por nombre con
  `get-execution-plan`/`analyze-query-performance`: si supera 2 s, partir el SP en ramas por filtro (como
  `CONSULTA_CO_TITULAR_FILTRO_JK3`) y volver a pedir ok antes de reaplicar.
- [ ] 2.2 Aplicar `db-scripts/ModificarCuota/pendientes/02-create-proc-set-monto-cuotas-per.sql`. Verificar
  en DESARROLLO, dentro de una transacción que se deshace, sobre un contrato con cuotas impagas y una pagada:
  cambia `MONTO` y `TOTAL` de las no usadas, devuelve la pagada con `MOTIVO = 'pagada'`, `MONTO_ANTERIOR`
  correcto, y con monto 0 o contrato inexistente devuelve una fila con `RESULTADO = 0`.

## 3. Búsqueda de contratos (frame + browser)

- [ ] 3.1 Crear el browser `BROW_PROC_LIST_CONTRATOS_CUOTA_PER` con `crear_browser` (SSQL
  `SELECT FIRST(100) COD_CLIENTE, COD_CONFIGURACION, NOMBRE, NRO_DOCUMENTO, PARENTESCO, FECHA_BAJA,
  NOMBRE_CONFIGURACION, COD_CLIENTE_CONFIGURACION, ESTADO_DEUDA FROM PROC_LIST_CONTRATOS_CUOTA_PER(
  @COD_CONFIGURACION_ING, @ENTRADA_NOMBRE, @ENTRADA_NRO_DOCUMENTO, @ENTRADA_CLIENTE_CONFIGURACION,
  @SOLO_ACTIVO)`), `agregar_parametro_entrada_browser` por cada parámetro y
  `agregar_columna_salida_browser` por cada columna. Linkearlo con `linkear_browser_formulario` a
  1111210199 y 1111210252. Verificar con `consultar_browser_por_nombre` y en `dependencias/dependencias.json`
  de ambos formularios.
- [ ] 3.2 En el `FORM_SCRIPTS` del frame (`eventos/1111210199-FORM_SCRIPTS.js`), cambiar las **dos**
  definiciones de `BuscaDatos` para que usen `FRAME_BUSCCONTRATO_BROWSER` si está definida y
  `CONSULTA_CO_TITULAR_FILTRO` si no (design D2). Escribir el archivo completo con Edit/Write y releerlo en
  frío contra la copia de 1.2: solo cambian esas dos funciones.
- [ ] 3.3 `compilar_y_previsualizar` de 1111210199, esperar `exitoso: true` y verificar en una lectura fresca
  de su `form.html` que aparece `FRAME_BUSCCONTRATO_BROWSER` en `BuscaDatos`.

## 4. Cambiar monto en ModificarCuota

- [ ] 4.1 Crear y linkear el webservice con `crear_webservice_desde_procedure`
  (`PROC_SET_MONTO_CUOTAS_PER`, formulario 1111210252). Verificar con `consultar_parametros_webservice` los
  nombres y tipos (`P_COD_CONFIGURACION` Integer, `P_CUOTAS` Text, `P_MONTO` Double, `P_COD_USUARIO`
  Integer); si difieren, corregirlos con `modificar_parametro_webservice`.
- [ ] 4.2 Con `crear_control`: botón `BTN_CAMBIAR_MONTO` ("Cambiar Monto", BUTTON 25) en `TAB_CUOTA` junto a
  "Anular Cuota"; modal `MODAL_CAMBIAR_MONTO` ("Cambiar Monto de Cuotas", 33) con `CM_CANT_CUOTAS` (STATIC,
  `jk_Numero`), `MONTO_NUEVO` (INPUT TEXT 1, `jk_Moneda`, requerido) y botones Guardar/Cancelar
  (`BTN_GUARDAR_CAMBIAR_MONTO`, `BTN_CANCELAR_CAMBIAR_MONTO`). Anchos solo con `RESPONSIVE`.
- [ ] 4.3 Con `crear_evento_control` (click, tipo de evento confirmado en `relaciones_controles` de
  `skills/esquema-eventos.json` para BUTTON): `BTN_CAMBIAR_MONTO` → `abrirCambiarMonto()`,
  `BTN_GUARDAR_CAMBIAR_MONTO` → `guardarCambiarMonto()`, `BTN_CANCELAR_CAMBIAR_MONTO` → cerrar el modal.
- [ ] 4.4 En `FORM_SCRIPTS` de ModificarCuota (`eventos/1111210252-FORM_SCRIPTS.js`): agregar al inicio
  `var FRAME_BUSCCONTRATO_BROWSER = "BROW_PROC_LIST_CONTRATOS_CUOTA_PER";` y las funciones
  `abrirCambiarMonto()` y `guardarCambiarMonto()` (design D5): una sola llamada a
  `WebserviceJKMT.Ejecutar("PROC_SET_MONTO_CUOTAS_PER", ...)` con `P_CUOTAS` armado desde
  `FuncionesGrillas.seleccionado("GRID_CUOTAS")`, callback de error con `BSAlert`, chequeo de respuesta
  vacía y de `RESULTADO`, mensaje con cambiadas y salteadas (motivo), contacto con
  `registrarContactoModCuota(cod, "CAMBIO DE MONTO", "CUOTA n PAGO p: anterior -> nuevo, ...")` solo si
  hubo cambiadas, `concatenarAviso`, cierre del modal y `BuscarDts()`. Escribir el archivo completo y
  releerlo en frío contra la copia de 1.2: no se pierden funciones ni variables (`Ses_FECHA_CUOTA`,
  `registrarContactoModCuota`, `AnularCuota`, `BuscarCliente`, `updateCliente`...).
- [ ] 4.5 `compilar_y_previsualizar` de 1111210252, esperar `exitoso: true` y verificar en una lectura fresca
  de `form.json`/`form.html` los IDs `BTN_CAMBIAR_MONTO`, `MODAL_CAMBIAR_MONTO`, `MONTO_NUEVO` (con
  `jk_Moneda`), y en `form.html` `FRAME_BUSCCONTRATO_BROWSER` y `guardarCambiarMonto`. Confirmar que
  `dependencias/dependencias.json` declara `PROC_SET_MONTO_CUOTAS_PER` y el browser.

## 5. Verificación funcional en DESARROLLO

- [ ] 5.1 Búsqueda (requiere grupo 3): las cuatro búsquedas desde ModificarCuota devuelven contratos con y
  sin grupo familiar, y al elegir uno se llena `GRID_CUOTAS` (spec "Búsqueda de contratos sin grupo
  familiar"). Desde `abm/AutorizarVenta` e `abm/InformeCarnet` la búsqueda sigue abriendo
  `CONSULTA_CO_TITULAR_FILTRO` (spec "Los demás formularios del frame no cambian").
- [ ] 5.2 Cambio de monto con un contrato real de DESARROLLO: sin selección, monto inválido, selección mixta
  (una pagada), todas no modificables y cambio exitoso con descuento fijo porcentual; comparar `MONTO`,
  `DESCUENTO` y `TOTAL` por `SELECT` antes y después, y que las cuotas no seleccionadas mantienen su
  `MONTO`. Revertir los datos de prueba con un nuevo cambio de monto o confirmando con el desarrollador.
- [ ] 5.3 Con `CATM_MODCU` configurada, verificar el contacto "CAMBIO DE MONTO" en `MENSAJES_CLIENTES` con
  monto anterior y nuevo por cuota, y que no se registra contacto cuando todas fueron salteadas.

## 6. Cierre y pase

- [ ] 6.1 Enviar ambos formularios a la central con `jkmate-form-checkout` (sube dependencias tomadas y
  libera). Verificar con `buscar_formulario_vcs` que quedan libres.
- [ ] 6.2 Pase a oasis-test (lo hace el desarrollador): los dos SPs, webservice, browser, los dos
  formularios, y del change de dm `PROC_INS_CONTACTO_MOD_CUOTA`, su webservice y la macro `CATM_MODCU`.
  Confirmar por `SELECT` en oasis-test con `firebird-clientes` que existen, y repetir 5.1 (GALLEGO,
  documento 7626066, carnet 42174) y 5.2 sobre un contrato de prueba acordado con el cliente.

## 7. Testing automatizado (Playwright)

- [ ] 7.1 ModificarCuota ya está en `playwright/formularios.json`: lo cubre el smoke genérico
  (`_smoke.spec.js`), sin spec nuevo. Correr `npm test -- -g "ModificarCuota"` (toolchain externo, ver
  `playwright/README.md`; exit code 78 = entorno inalcanzable, no falla) y verificar que pasa. El smoke no
  cubre el modal ni el cambio de monto: eso queda en 5.2.

## 8. Testing con Claude in Chrome

- [ ] 8.1 Ejercitar en la instancia DESARROLLO el flujo completo: buscar por carnet, seleccionar varias
  cuotas, abrir `MODAL_CAMBIAR_MONTO`, guardar y revisar el mensaje de cambiadas/salteadas y la grilla
  recargada. Dejar captura del resultado para el desarrollador.
