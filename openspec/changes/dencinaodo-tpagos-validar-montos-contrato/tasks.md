# Tasks

> Los scripts de `db-scripts/validar_montos_tpago/pendientes/` crean objetos nuevos y no modifican ninguno existente, así que no hay tasks de rollback previo: el inverso de cada uno está en su encabezado. Se aplican en orden con `jkmate-apply`, con confirmación del desarrollador y destino DESARROLLO.

## 1. Base de datos

- [ ] 1.1 `pendientes/01_tabla_act_montos_tpagos.sql`: tabla `ACT_MONTOS_TPAGOS`, `GEN_ACT_MONTOS_TPAGOS`, `TR_ACT_MONTOS_TPAGOS_BI` e índice. Verificar con `extract_ddl` (table `ACT_MONTOS_TPAGOS`) que existe con su PK, 3 FK (`LINKS_TPAGOS`, `CONFIG_CUOTAS_PERIODICAS`, `USUARIOS`) y el CHECK de `ESTADO`.
- [ ] 1.2 `pendientes/02_macro_simulacion_act_monto.sql`: macro `TPAGACTSIM`. Verificar con `SELECT MACRO, TIPO_DATO, VALOR_BOOLEANO FROM CONFIGURACION_GENERAL WHERE MACRO IN ('TPAGACTSIM', 'AGRCUOT')`: `TPAGACTSIM` existe con `VALOR_BOOLEANO = 0` y el mismo `TIPO_DATO` que `AGRCUOT`.
- [ ] 1.3 `pendientes/03_prv_get_ctx_monto_tpago.sql`: `PRV_GET_CTX_MONTO_TPAGO`. Verificar en solo lectura:
  - `SELECT * FROM PRV_GET_CTX_MONTO_TPAGO(143071)` da `LINK_ALIAS = 'PAPMF76014'`, `MONTO_LINK = 105000`, `IMPORTE_CONTRATO = 115000` y `PERMITE_ACTUALIZAR = 1`;
  - `PRV_GET_CTX_MONTO_TPAGO(167749)` (cliente 666301) da `PERMITE_ACTUALIZAR = 0`, con un motivo de más de un link o contrato.
- [ ] 1.4 `pendientes/04_proc_list_dif_montos_tpago.sql`: `PROC_LIST_DIF_MONTOS_TPAGO`. Verificar con `SELECT * FROM PROC_LIST_DIF_MONTOS_TPAGO(365)`:
  - 24 filas, aprox., según los datos de DESARROLLO al 2026-11-24: 19 con `PERMITE_ACTUALIZAR = 1` y 5 con 0, cada una con su `MOTIVO_BLOQUEO`;
  - ninguna fila con `MONTO_LINK = IMPORTE_CONTRATO`;
  - incluye el contrato 143071;
  - `ULT_ESTADO_ACT` vacío en todas.

  Verificar también que con `P_DIAS = 30` devuelve 0 filas, porque los datos de DESARROLLO terminan en abril de 2026.
- [ ] 1.5 `pendientes/05_proc_val_act_monto_tpago.sql`: `PROC_VAL_ACT_MONTO_TPAGO`. Verificar en solo lectura:
  - con el link de `PAPMF76014` y el contrato 143071, `RESULTADO = 1`, `MONTO_ANTERIOR = 105000` y `MONTO_NUEVO = 115000`;
  - con el contrato 167749 y su link, `RESULTADO = 0` con el motivo de ambigüedad;
  - con un `COD_LINK_TPAGO` que no es el vigente del contrato, `RESULTADO = 0` "ya no es la suscripcion vigente".
- [ ] 1.6 `pendientes/06_proc_ins_act_monto_tpago.sql`: `PROC_INS_ACT_MONTO_TPAGO`. Verificar con `extract_ddl` que compiló con las 11 entradas y 3 salidas. Verificar también que `SELECT * FROM PROC_INS_ACT_MONTO_TPAGO(<link>, 143071, NULL, 'X', 1, 1, 'OTRO', NULL, NULL, NULL, <usuario>)` devuelve `RESULTADO = 0` "Estado de actualizacion invalido" sin escribir (`ACT_MONTOS_TPAGOS` sigue vacía). La prueba funcional va en el grupo 4.

## 2. Función externa `LINKS_TPAGOS`: acción `ACTUALIZAR_MONTO`

- [ ] 2.1 Extraer el código vigente de `LINKS_TPAGOS` con `query_database`, de `FUNCIONES_EXTERNAS`, la última `COD_MODIFICACION` (la publicada por el change de reversa), a `openspec/changes/dencinaodo-tpagos-validar-montos-contrato/codigo/LINKS_TPAGOS.base.cs`. Verificar que contiene `ACCION_REVERSAR`, `EjecutarReversa`, `ApiReversaPago` y `ObtenerMacroBooleana`. Anotar acá la `COD_MODIFICACION` de partida.
- [ ] 2.2 Crear `codigo/LINKS_TPAGOS.cs` a partir de la base, según design.md D5, marcando cada cambio con `// [ACT MONTO TPAGO - 2026-11-24]`:
  - **`ParametroEntrada`**: `ITEMS` (lista de `{COD_LINK_TPAGO, COD_CONFIGURACION}`) y `RESULTADOS`, con totales por estado.
  - **Clases nuevas**:
    - body: `ActMontoTpago { subscription_link_alias, attrs { amount } }`;
    - respuesta: `RespuestaTpagoActMonto { status, subscription_link, messages }`.
  - **Despacho**: `ACCION_ACTUALIZAR_MONTO = "ACTUALIZAR_MONTO"` llama a `EjecutarActualizacionMontos(...)`. El mensaje de acción no soportada lista las tres acciones.
  - **Tope del lote**: más de 50 ítems rechaza el lote.
  - **Por ítem**, en su propio `try/catch`:
    1. `PROC_VAL_ACT_MONTO_TPAGO`, chequeando `RESULTADO`. Con 0, el ítem queda `NO_VALIDO` y no se registra.
    2. Si `ObtenerMacroBooleana("TPAGACTSIM")`, estado `SIMULADO`. Si no, `ApiPutJson` contra `.../links/update-subscription-link`, logueando la URL y el body.
    3. Interpretar la respuesta: `ACTUALIZADO` / `ERROR_API` (mensajes con `FormatearMensajesTpago`) / `ERROR_COMUNICACION`.
    4. `PROC_INS_ACT_MONTO_TPAGO`, chequeando `RESULTADO`. Si falla con `ACTUALIZADO`, el estado pasa a `ACTUALIZADO_SIN_REGISTRO`, con el error en el log.
  - **Sin tocar**: la generación de links ni `EjecutarReversa`.

  Verificar con un diff contra `LINKS_TPAGOS.base.cs` que fuera del despacho y de las regiones nuevas no cambia ninguna línea, y que en el log no aparece `PASSAPITP`.
- [ ] 2.3 Publicar `codigo/LINKS_TPAGOS.cs` desde el IDE JK3 (lo hace el desarrollador). Verificar con `query_database` que hay una `COD_MODIFICACION` nueva para `LINKS_TPAGOS` y que su código contiene `ACTUALIZAR_MONTO`, `PROC_VAL_ACT_MONTO_TPAGO`, `PROC_INS_ACT_MONTO_TPAGO`, `TPAGACTSIM` y `update-subscription-link`.
- [ ] 2.4 Verificar que no hay regresión en el formulario `abm/LINKS_TPAGOS` (1119813980): el detalle de un link (`mostrarDetalle`) sigue cargando, y una llamada con `ACCION = "OTRA"` devuelve el error con las tres acciones válidas. La generación de un link real no se prueba acá: el diff de 2.2 garantiza que esa rama no cambió.

## 3. Formulario nuevo `validar_montos_tpago`

- [ ] 3.1 Con `listar_categorias_proceso` / `listar_subcategorias_proceso`, ubicar la categoría de `abm/LINKS_TPAGOS` y crear el formulario `validar_montos_tpago` (sin tabla, no ABM) con `crear_formulario`. Verificar el `codProceso` que devuelve y anotarlo acá.
- [ ] 3.2 El desarrollador toma (checkout) el formulario nuevo con su usuario en esta instancia; `tomar_formulario_inspeccion` no sirve, porque deja el formulario en solo lectura. Con el formulario montado, leer su `AGENTS.md`, `skills/esquema-eventos.json` y `dependencias/dependencias.json`. Verificar que existe `JK3-ADA/Forms/<codProceso>-validar_montos_tpago/form.json`.
- [ ] 3.3 En `skills/esquema-eventos.json`, confirmar el evento de click de BUTTON y que SELGRID (20) admite `ONPINTARCELDA`. Confirmar en el catálogo de `FuncionesGrillas` del formulario si existe una forma de deshabilitar la casilla de selección de una fila. Anotar acá lo elegido antes de crear eventos, porque los eventos no se pueden borrar.
- [ ] 3.4 `crear_webservice_desde_procedure` con `nombreProcedure = PROC_LIST_DIF_MONTOS_TPAGO`, linkeado al formulario. Verificar con `consultar_parametros_webservice` que el parámetro quedó registrado como `P_DIAS` y su tipo, y que aparece en `dependencias/dependencias.json`.
- [ ] 3.5 Crear con `crear_control` los controles del formulario, con anchos solo por `RESPONSIVE`:
  - `TXT_DIAS`: INPUT INT, título "Días", 30 por defecto, `col-md-2`;
  - `BTN_BUSCAR`: título "Buscar";
  - `GRILLA_DIF_MONTOS`: SELGRID;
  - `BTN_ACTUALIZAR_BANCARD`: título "Actualizar en Bancard";
  - `MODAL_CONFIRMAR_ACT`, con `LBL_RESUMEN_ACT` (STATIC), `BTN_CONFIRMAR_ACT` y `BTN_CANCELAR_ACT`.

  Si `crear_control` no aplica el `ID`, asignarlo con `modificar_control` (pasó en el change de reversa). Verificar los IDs en `form.json` después de 3.8.
- [ ] 3.6 Columnas de `GRILLA_DIF_MONTOS` con `agregar_columna_grilla`:
  - visibles: `NOMBRE` (Cliente), `NRO_DOCUMENTO` (Documento), `COD_CONFIGURACION` (Contrato), `LINK_ALIAS` (Link), `MOTIVO_BLOQUEO` (Observación), `ULT_FECHA_ACT` (Últ. actualización), `ULT_ESTADO_ACT` (Estado);
  - visibles con `CLASE = jk_Numero` (GRID-02): `IMPORTE_CONTRATO` (Importe contrato), `MONTO_LINK` (Monto Bancard), `DIFERENCIA` (Diferencia);
  - ocultas: `COD_LINK_TPAGO`, `COD_CLIENTE`, `PERMITE_ACTUALIZAR`.

  Verificar los `CONTROL_GRID_*` en `form.json` después de 3.8.
- [ ] 3.7 Eventos, con el código completo en la misma llamada.
  - **`FORM_SCRIPTS`**: con `crear_evento_formulario`, o editando el `.js` si el formulario lo trae creado. Funciones:
    - `buscarDiferenciasMontos()`: valida `TXT_DIAS` (entero mayor que 0, o `BSAlert`); llama a `WebserviceJKMT.Ejecutar("PROC_LIST_DIF_MONTOS_TPAGO", {P_DIAS}, ...)`; llena la grilla con `FuncionesGrillas.llenarGrilla`; si no hay filas, avisa que no hay diferencias; el error va a `BSAlert`.
    - `abrirConfirmacionActualizacion()`: toma las filas seleccionadas, descarta las que tienen `PERMITE_ACTUALIZAR = 0` y lo avisa, exige al menos una, y arma `LBL_RESUMEN_ACT` con la cantidad y la suma de `DIFERENCIA`.
    - `actualizarMontosTpago()`: tandas de 50, `WebserviceJKMT.FuncionExterna("LINKS_TPAGOS", {ACCION: "ACTUALIZAR_MONTO", ITEMS, COD_USUARIO}, ok, error)` en secuencia, con un objeto de parámetros por llamada (EVT-02); acumula `RESULTADOS`; muestra el resumen con `BSAlert` (actualizados, simulados, con error, no válidos, y el mensaje de cada uno no actualizado); recarga con `buscarDiferenciasMontos()`. Un error de invocación muestra `BSAlert` con cuántas tandas se procesaron.
    - `cerrarConfirmacionActualizacion()`.
  - **Al cargar**: `FuncionesGrillas.modoMultiseleccion(true, "GRILLA_DIF_MONTOS")`.
  - **Clicks**, con `crear_evento_control` y el evento confirmado en 3.3: `BTN_BUSCAR` → `buscarDiferenciasMontos()`; `BTN_ACTUALIZAR_BANCARD` → `abrirConfirmacionActualizacion()`; `BTN_CONFIRMAR_ACT` → `actualizarMontosTpago()`; `BTN_CANCELAR_ACT` → `cerrarConfirmacionActualizacion()`.
  - **`GRILLA_DIF_MONTOS` `ONPINTARCELDA`**:
    - `ULT_FECHA_ACT` como `DD/MM/YYYY HH:mm` si hay valor (EVT-03);
    - `MOTIVO_BLOQUEO` resaltado si `PERMITE_ACTUALIZAR = 0`;
    - si 3.3 encontró la forma, deshabilitar la casilla de esas filas;
    - termina en `return valor;`.

  Releer en frío cada `.js` escrito.
- [ ] 3.8 `compilar_y_previsualizar`, esperar `exitoso: true` y releer en frío `form.json`/`form.html`, buscando los IDs de 3.5 y 3.6. Verificar con `capturar_vista_previa_formulario` que el formulario abre con el filtro, la grilla y los botones.
- [ ] 3.9 Agregar el formulario a `playwright/formularios.json` (`codProcesoSistema` de 3.1). Verificar que el JSON sigue siendo válido y que la entrada sigue el formato de las demás.

## 4. Prueba de punta a punta en DESARROLLO (modo simulación)

- [ ] 4.1 Revisar `db-scripts/validar_montos_tpago/datos-prueba/act_montos_tpago_simulacion.sql` y correr su consulta 0. Con el ok del desarrollador, aplicarlo en DESARROLLO. Verificar `TPAGACTSIM = 1`.
- [ ] 4.2 En el formulario, con `TXT_DIAS = 365`, buscar. Verificar:
  - la grilla muestra las mismas filas que la verificación de 1.4;
  - las filas del cliente 666301 muestran el motivo y no se pueden actualizar (aunque se marquen, el JS las descarta con aviso).
- [ ] 4.3 Seleccionar dos filas válidas, una de ellas 143071, y confirmar. Verificar:
  - el resumen dice "2 simuladas";
  - `ACT_MONTOS_TPAGOS` tiene dos filas `SIMULADO`, con `MONTO_ANTERIOR`/`MONTO_NUEVO` correctos y el usuario;
  - `LINKS_TPAGOS.MONTO` de los dos links no cambió;
  - no hay llamada `update-subscription-link` en el log de la función;
  - al buscar de nuevo, las dos filas siguen y muestran `ULT_ESTADO_ACT = SIMULADO`.
- [ ] 4.4 Volver `TPAGACTSIM` a 0 con el inverso del script de datos de prueba, con el ok del desarrollador. Verificar con `SELECT`.

## 5. Despliegue en producción

- [ ] 5.1 Armar `db-scripts/validar_montos_tpago/despliegue/<fecha>-produccion-validar-montos-tpago.sql` con los scripts 01 a 06 (la macro en 0) y sus consultas de verificación. Verificar que los SPs del archivo son idénticos a los aplicados en DESARROLLO (largo de `RDB$PROCEDURE_SOURCE`).
- [ ] 5.2 Correr el despliegue en producción, publicar `LINKS_TPAGOS.cs` y migrar el formulario (lo hace el desarrollador). Verificar que la macro está en 0, que los 4 procedures son válidos y que la función tiene la `COD_MODIFICACION` nueva.

## 6. Testing automatizado (Playwright)

- [ ] 6.1 El formulario `validar_montos_tpago` queda cubierto por el smoke genérico (`playwright/specs/_smoke.spec.js`) al estar en `playwright/formularios.json` (3.9). No hace falta un spec propio, porque abre sin pasos previos. Correr `npm test -- -g "validar_montos_tpago"` y verificar que pasa después de 3.8.

## 7. Verificación manual (estado externo, no automatizable)

- [ ] 7.1 Prueba real con Bancard, en producción, con una suscripción propia de prueba (como `PKQXF89401` en el change de reversa). El desarrollador sube el `IMPORTE` del contrato de prueba, busca en el formulario, actualiza esa fila y confirma con captura:
  - el resumen "1 actualizada";
  - `ACT_MONTOS_TPAGOS` con `ACTUALIZADO` y la respuesta `success` con el `amount` nuevo;
  - `LINKS_TPAGOS.MONTO` actualizado, y la fila ya no aparece al buscar de nuevo;
  - en el portal de Bancard, el link con el monto nuevo.
- [ ] 7.2 Con el próximo débito de esa suscripción, confirmar que el cobro llega con el monto nuevo y que `TPAGO_EVENTO` lo imputa a la cuota del contrato (`HIST_TPAGO.TABLA = 'CONFIG_CUOTAS_PERIODICAS'`, sin `SALDOS_A_FAVOR`). Anotar acá si Bancard aplicó el monto nuevo al débito del mes en curso (Open Question de design.md).

## Workflow follow-up

- Dar de baja en Bancard la suscripción de prueba de 7.1 si no se va a reutilizar.
- Archivar el change con `jkmate-archive` cuando estén aplicados los scripts, publicada la función externa y confirmada la prueba de 7.1.
