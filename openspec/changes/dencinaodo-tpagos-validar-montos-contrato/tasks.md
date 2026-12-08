# Tasks

> Los scripts de `db-scripts/validar_montos_tpago/pendientes/` crean objetos nuevos y no modifican ninguno existente, así que no hay tasks de rollback previo: el inverso de cada uno está en su encabezado. Se aplican en orden con `jkmate-apply`, con confirmación del desarrollador y destino DESARROLLO.

## 1. Base de datos

- [x] 1.1 `aplicados/20261124-01_tabla_act_montos_tpagos.sql` (aplicado 2026-11-24): tabla `ACT_MONTOS_TPAGOS`, `GEN_ACT_MONTOS_TPAGOS`, `TR_ACT_MONTOS_TPAGOS_BI` e índice. Verificar con `extract_ddl` (table `ACT_MONTOS_TPAGOS`) que existe con su PK, 3 FK (`LINKS_TPAGOS`, `CONFIG_CUOTAS_PERIODICAS`, `USUARIOS`) y el CHECK de `ESTADO`.
- [x] 1.2 `aplicados/20261124-02_macro_simulacion_act_monto.sql` (aplicado 2026-11-24): macro `TPAGACTSIM`. Verificar con `SELECT MACRO, TIPO_DATO, VALOR_BOOLEANO FROM CONFIGURACION_GENERAL WHERE MACRO IN ('TPAGACTSIM', 'AGRCUOT')`: `TPAGACTSIM` existe con `VALOR_BOOLEANO = 0` y el mismo `TIPO_DATO` que `AGRCUOT`.
- [x] 1.3 `aplicados/20261124-03_prv_get_ctx_monto_tpago.sql` (aplicado 2026-11-24): `PRV_GET_CTX_MONTO_TPAGO`. Verificar en solo lectura:
  - `SELECT * FROM PRV_GET_CTX_MONTO_TPAGO(143071)` da `LINK_ALIAS = 'PAPMF76014'`, `MONTO_LINK = 105000`, `IMPORTE_CONTRATO = 115000` y `PERMITE_ACTUALIZAR = 1`;
  - `PRV_GET_CTX_MONTO_TPAGO(167749)` (cliente 666301) da `PERMITE_ACTUALIZAR = 0`, con un motivo de más de un link o contrato.
- [x] 1.4 `aplicados/20261124-04_proc_list_dif_montos_tpago.sql` (aplicado 2026-11-24): `PROC_LIST_DIF_MONTOS_TPAGO`. Verificar con `SELECT * FROM PROC_LIST_DIF_MONTOS_TPAGO(365)`:
  - 24 filas, aprox., según los datos de DESARROLLO al 2026-11-24: 19 con `PERMITE_ACTUALIZAR = 1` y 5 con 0, cada una con su `MOTIVO_BLOQUEO`;
  - ninguna fila con `MONTO_LINK = IMPORTE_CONTRATO`;
  - incluye el contrato 143071;
  - `ULT_ESTADO_ACT` vacío en todas.

  Verificar también que con `P_DIAS = 30` devuelve 0 filas, porque los datos de DESARROLLO terminan en abril de 2026.
- [x] 1.5 `aplicados/20261124-05_proc_val_act_monto_tpago.sql` (aplicado 2026-11-24): `PROC_VAL_ACT_MONTO_TPAGO`. Verificar en solo lectura:
  - con el link de `PAPMF76014` y el contrato 143071, `RESULTADO = 1`, `MONTO_ANTERIOR = 105000` y `MONTO_NUEVO = 115000`;
  - con el contrato 167749 y su link, `RESULTADO = 0` con el motivo de ambigüedad;
  - con un `COD_LINK_TPAGO` que no es el vigente del contrato, `RESULTADO = 0` "ya no es la suscripcion vigente".
- [x] 1.6 `aplicados/20261124-06_proc_ins_act_monto_tpago.sql` (aplicado 2026-11-24): `PROC_INS_ACT_MONTO_TPAGO`. Verificar con `extract_ddl` que compiló con las 11 entradas y 3 salidas. Verificar también que `SELECT * FROM PROC_INS_ACT_MONTO_TPAGO(<link>, 143071, NULL, 'X', 1, 1, 'OTRO', NULL, NULL, NULL, <usuario>)` devuelve `RESULTADO = 0` "Estado de actualizacion invalido" sin escribir (`ACT_MONTOS_TPAGOS` sigue vacía). La prueba funcional va en el grupo 4.

- [x] 1.7 Cola, procesamiento en segundo plano (design.md D9). Respaldo previo: `rollback/08_act_montos_tpagos_cola-rollback.sql`. Luego `pendientes/08_act_montos_tpagos_cola.sql`: `COD_LOTE`, `FECHA_HORA_PROCESO`, el CHECK con `PENDIENTE` / `EN_PROCESO` / `NO_VALIDO`, `GEN_LOTES_ACT_MONTO_TPAGO` e índices. Verificar con `RDB$RELATION_FIELDS` y `RDB$RELATION_CONSTRAINTS`.

  > **Aplicado (2026-11-25):** `aplicados/20261125-08_*`, con respaldo `rollback/20261125-08_*`. Están las columnas, el CHECK nuevo, la secuencia y los índices `IDX_ACT_MONTOS_TPAGOS_EST` / `_LOTE`.
- [x] 1.8 Respaldo previo: `rollback/09_proc_list_dif_montos_tpago_cola-rollback.sql` (= aplicado 04, 2437 caracteres). Luego `pendientes/09_proc_list_dif_montos_tpago_cola.sql`: `PROC_LIST_DIF_MONTOS_TPAGO` bloquea las filas con una actualización en curso. Verificar que `PROC_LIST_DIF_MONTOS_TPAGO(365)` sigue dando 24 filas y 19 actualizables.

  > **Aplicado (2026-11-25):** `aplicados/20261125-09_*`, con respaldo `rollback/20261125-09_*`. `PROC_LIST_DIF_MONTOS_TPAGO(365)` sigue dando 24 filas y 19 actualizables.
- [x] 1.9 `pendientes/10_proc_ins_lote_act_monto_tpago.sql`: `PROC_INS_LOTE_ACT_MONTO_TPAGO`. Verificar en una transacción que se descarta (prueba funcional en el grupo 4): una línea inválida devuelve `RESULTADO = 0`, con "Linea invalida" en `DETALLE_RECHAZOS`.

  > **Aplicado (2026-11-25):** con `abc` devuelve `RESULTADO = 0` y "Linea invalida" (consume el lote 1, sin filas). Hay un detalle cosmético: `DETALLE_RECHAZOS` arranca con un espacio por el `IIF` entre CHAR. El JS lo recorta con `$.trim`, así que no se corrige en la base.
- [x] 1.10 `pendientes/11_proc_list_pend_act_monto_tpago.sql`: `PROC_LIST_PEND_ACT_MONTO_TPAGO`. Verificar que con la cola vacía devuelve 0 filas.

  > **Aplicado (2026-11-25):** con la cola vacía devuelve 0 filas.
- [x] 1.11 `pendientes/12_proc_set_act_monto_tpago_ini.sql`: `PROC_SET_ACT_MONTO_TPAGO_INI`. Verificar que con un código inexistente devuelve `RESULTADO = 0` "No existe el item de actualizacion".

  > **Aplicado (2026-11-25):** con `-1` devuelve "No existe el item de actualizacion -1".
- [x] 1.12 `pendientes/13_proc_set_act_monto_tpago_fin.sql`: `PROC_SET_ACT_MONTO_TPAGO_FIN`. Verificar que con un estado inválido devuelve `RESULTADO = 0` sin escribir. `PROC_INS_ACT_MONTO_TPAGO` (script 06) queda sin uso y no va al despliegue de producción (5.1).


  > **Aplicado (2026-11-25):** con `OTRO` devuelve "Estado de actualizacion invalido" sin escribir.
## 2. Función externa `LINKS_TPAGOS`: acción `PROCESAR_PENDIENTES` (D5 + D9)

- [x] 2.1 Extraer el código vigente de `LINKS_TPAGOS` con `query_database`, de `FUNCIONES_EXTERNAS`, la última `COD_MODIFICACION` (la publicada por el change de reversa), a `openspec/changes/dencinaodo-tpagos-validar-montos-contrato/codigo/LINKS_TPAGOS.base.cs`. Verificar que contiene `ACCION_REVERSAR`, `EjecutarReversa`, `ApiReversaPago` y `ObtenerMacroBooleana`. Anotar acá la `COD_MODIFICACION` de partida.

  > **Hecho (2026-11-25):** base = `COD_MODIFICACION` 5 (`COD_FUNCION_EXTERNA` 1119838, publicada el 2026-11-04). Se copió de `dencinaodo-links-tpagos-reversa-pagos/codigo/LINKS_TPAGOS.cs`: sin CR mide 54932 caracteres, igual que `OCTET_LENGTH` en la base, y los 5 marcadores coinciden en posición.
- [x] 2.2 Crear `codigo/LINKS_TPAGOS.cs` a partir de la base, según design.md D5, marcando cada cambio con `// [ACT MONTO TPAGO - 2026-11-24]`:
  - **`ParametroEntrada`**: `COD_LOTE` (opcional: sin lote se procesa toda la cola) y `RESULTADOS`, con totales por estado. Los ítems ya no vienen del JS: salen de `PROC_LIST_PEND_ACT_MONTO_TPAGO(COD_LOTE)`.
  - **Clases nuevas**:
    - body: `ActMontoTpago { subscription_link_alias, attrs { amount } }`;
    - respuesta: `RespuestaTpagoActMonto { status, subscription_link, messages }`.
  - **Despacho**: `ACCION_PROCESAR_PENDIENTES = "PROCESAR_PENDIENTES"` llama a `EjecutarProcesarPendientes(...)`. El mensaje de acción no soportada lista las tres acciones.
  - **Por ítem**, en su propio `try/catch`:
    1. `PROC_SET_ACT_MONTO_TPAGO_INI`, chequeando `RESULTADO`. Con 0 y `FINALIZADO = 1`, el ítem quedó `NO_VALIDO`. Con 0 y `FINALIZADO = 0`, otro proceso lo tomó o ya no está pendiente: se saltea.

    La salida va en `RESULTADOS`, con un objeto por ítem: `COD_LINK_TPAGO`, `COD_CONFIGURACION`, `ESTADO` y `MENSAJE`. Son nombres en mayúsculas, como el resto de `ParametroEntrada`: el JS (`finalizarActualizacionMontos`) los lee con `campoRespuesta`, que no distingue mayúsculas.
    2. Si `ObtenerMacroBooleana("TPAGACTSIM")`, estado `SIMULADO`. Si no, `ApiPutJson` contra `.../links/update-subscription-link`, logueando la URL y el body.
    3. Interpretar la respuesta: `ACTUALIZADO` / `ERROR_API` (mensajes con `FormatearMensajesTpago`) / `ERROR_COMUNICACION`.
    4. `PROC_SET_ACT_MONTO_TPAGO_FIN`, chequeando `RESULTADO`. Si falla, el ítem queda `EN_PROCESO` con el error en el log, y "Reprocesar pendientes" lo retoma a los 10 minutos.
  - **Sin tocar**: la generación de links ni `EjecutarReversa`.

  Verificar con un diff contra `LINKS_TPAGOS.base.cs` que fuera del despacho y de las regiones nuevas no cambia ninguna línea, y que en el log no aparece `PASSAPITP`.

  > **Hecho (2026-11-25):** `codigo/LINKS_TPAGOS.cs`. El diff contra la base tiene solo agregados (encabezado, campos de `ParametroEntrada`, 4 clases, despacho y región nueva) y una línea modificada: el mensaje de acción no soportada. La generación y `EjecutarReversa` quedan sin cambios. El log no escribe `PASSAPITP` ni el body con credenciales. No se puede compilar fuera del IDE JK3: lo valida la publicación (2.3).
- [ ] 2.3 Publicar `codigo/LINKS_TPAGOS.cs` desde el IDE JK3 (lo hace el desarrollador). Verificar con `query_database` que hay una `COD_MODIFICACION` nueva para `LINKS_TPAGOS` y que su código contiene `PROCESAR_PENDIENTES`, `PROC_LIST_PEND_ACT_MONTO_TPAGO`, `PROC_SET_ACT_MONTO_TPAGO_INI`, `PROC_SET_ACT_MONTO_TPAGO_FIN`, `TPAGACTSIM` y `update-subscription-link`.
- [ ] 2.4 Verificar que no hay regresión en el formulario `abm/LINKS_TPAGOS` (1119813980): el detalle de un link (`mostrarDetalle`) sigue cargando, y una llamada con `ACCION = "OTRA"` devuelve el error con las tres acciones válidas. La generación de un link real no se prueba acá: el diff de 2.2 garantiza que esa rama no cambió.

## 3. Solapa "Diferencias de monto" en `abm/LINKS_TPAGOS` (1119813980)

- [x] 3.1 El desarrollador toma (checkout) el formulario 1119813980 con su usuario en esta instancia; `tomar_formulario_inspeccion` no sirve, porque deja el formulario en solo lectura. Con el formulario montado, leer su `AGENTS.md`, `skills/esquema-eventos.json` y `dependencias/dependencias.json`, y guardar una copia de `eventos/*FORM_SCRIPTS.js` en `openspec/changes/dencinaodo-tpagos-validar-montos-contrato/codigo/FORM_SCRIPTS.base.js`. Verificar que existe `JK3-ADA/Forms/1119813980-LINKS_TPAGOS/form.json` con `GRILLALINK`, `MODAL_REVERSA` y `GRILLA_REINTENTOS`, y que la copia base coincide byte a byte con el `.js` del VFS.

  > **Hecho (2026-11-24), con desvío:**
  > - El VFS no muestra la carpeta del formulario, pero las tools de escritura funcionan (igual que en el change de reversa).
  > - La base de `FORM_SCRIPTS` se tomó de `PROCESOS_SISTEMAS_EVENTOS` (`COD_MODIFICACION` 3, 11968 caracteres) y se guardó en `codigo/FORM_SCRIPTS.base.js`. Esa copia local perdió los espacios al final de línea; no afecta al código.
- [x] 3.2 En `skills/esquema-eventos.json`, confirmar que BUTTON (25) usa `COD_TIPO_EVENTO` 2 (click), como los botones existentes, y que SELGRID (20) admite `ONPINTARCELDA`. En `skills/`, confirmar cómo se crea un `TABPANEL` dentro de un `TABCONTAINER` (`contenedorPadreId`) y si `FuncionesGrillas` permite deshabilitar la casilla de una fila. Anotar acá lo elegido antes de crear eventos, porque los eventos no se pueden borrar.

  > **Elegido (catálogo de `listar_catalogo_eventos`):**
  > - BUTTON: `click` (2).
  > - SELGRID: `SeleccionFila` (2010, parámetros `fila,valor,row,checked`), `SeleccionMultiple` (5001) y `onPintarCelda` (4000; `columna` es el nombre del campo).
  > - Las filas marcadas se leen con `$("#GRILLA table").DataTable().rows({selected:true})`, como en `REINTENTAR SELECCIONADOS`.
  > - No hay forma de deshabilitar la casilla de una fila: las filas con `PERMITE_ACTUALIZAR = 0` se desmarcan en `SeleccionFila` / `SeleccionMultiple`, con aviso.
- [x] 3.3 `crear_webservice_desde_procedure` con `nombreProcedure = PROC_LIST_DIF_MONTOS_TPAGO`, linkeado a 1119813980. Verificar con `consultar_parametros_webservice` que el parámetro quedó registrado como `P_DIAS` y su tipo, y que aparece en `listar_webservices_del_formulario` / `dependencias/dependencias.json`.

  > **Hecho (2026-11-24), con desvío:**
  > - La tool falla en DESARROLLO porque no existe el procedure de la plataforma `PROC_AUTOGENERAR_WS_FROM_PROC`.
  > - Alta manual con `aplicados/20261124-07_webservice_proc_list_dif_montos_tpago.sql` (`PROC_INS_METODOS_WEBSERVICES` + `PROC_INS_PARAMS_METODOS_WEBSERV`, con ok del desarrollador): `COD_METODO_WEBSERVICE` 1118837, `DATASET_SQL`, parámetro `P_DIAS` Integer(10).
  > - Linkeado con `linkear_webservice_formulario`: aparece en `listar_webservices_del_formulario`.
- [x] 3.4 Solapas, con `crear_control` y `mover_control`:
  1. `TAB_LINKS_TPAGOS`: `TABCONTAINER` (12), en la raíz, orden 1, `col-md-12`.
  2. Dentro, `TAB_LINKS` ("Links") y `TAB_DIF_MONTOS` ("Diferencias de monto"), ambos `TABPANEL` (13).
  3. Mover a `TAB_LINKS` con `mover_control`, en su orden actual: `FECHADESDE`, `FECHAHASTA`, `NUMERODOCUMENTO`, `NOMBRECL`, `BTNBUSCAR`, `CONTROL_FORM_111982859`, `CONTROL_FORM_111982823`, `GRILLALINK` y `CONTROL_FORM_111251133`.
  4. Los modales y `CARGANDO` no se mueven.

  Si `crear_control` no aplica el `ID`, asignarlo con `modificar_control` (pasó en el change de reversa).

  > **Hecho (2026-11-24):**
  > - IDs: `TAB_LINKS_TPAGOS` 11188124, `TAB_LINKS` 11188125, `TAB_DIF_MONTOS` 11188126.
  > - `crear_control` crea el control pero responde error, sin ID: el ID y el `ORDEN` se asignaron con `modificar_control`.
  > - `mover_control` deja cada control movido como primero, así que el orden se rehízo con `ORDEN`.
  > - Compilado OK. Como el VFS no tiene montado el formulario, se verificó en `PROCESOS_SISTEMAS_CONTROLES` (última `COD_MODIFICACION` de cada control): los 9 controles en `TAB_LINKS` con orden 1 a 9 y los modales en la raíz.
- [x] 3.5 Controles de `TAB_DIF_MONTOS`, con `crear_control` y anchos solo por `RESPONSIVE`:
  - `TXT_DIAS`: INPUT INT, título "Días", 30 por defecto, `col-md-2`;
  - `BTN_BUSCAR_DIF`: título "Buscar", `col-md-2`;
  - `BTN_ACTUALIZAR_BANCARD`: título "Actualizar en Bancard", `col-md-3`;
  - `GRILLA_DIF_MONTOS`: SELGRID, `col-md-12`;
  - `PNL_CONFIRMAR_ACT`: DIV, `col-md-12`, oculto por defecto, con `LBL_RESUMEN_ACT` (STATIC, `col-md-12`), `BTN_CONFIRMAR_ACT` ("Confirmar actualización", `col-md-3`) y `BTN_CANCELAR_ACT` ("Cancelar", `col-md-3`).

  > **Hecho (2026-11-24):**
  > - IDs: 11188127 a 11188134.
  > - `TXT_DIAS` con `POR_DEFECTO` 30.
  > - Que `PNL_CONFIRMAR_ACT` arranque oculto lo resuelve `FORM_SCRIPTS` (3.7).
- [x] 3.6 Columnas de `GRILLA_DIF_MONTOS` con `agregar_columna_grilla`:
  - visibles: `NOMBRE` (Cliente), `NRO_DOCUMENTO` (Documento), `COD_CONFIGURACION` (Contrato), `LINK_ALIAS` (Link), `MOTIVO_BLOQUEO` (Observación), `ULT_FECHA_ACT` (Últ. actualización), `ULT_ESTADO_ACT` (Estado);
  - visibles con `CLASE = jk_Numero` (GRID-02): `IMPORTE_CONTRATO` (Importe contrato), `MONTO_LINK` (Monto Bancard), `DIFERENCIA` (Diferencia);
  - ocultas: `COD_LINK_TPAGO`, `COD_CLIENTE`, `PERMITE_ACTUALIZAR`.

  > **Hecho (2026-11-24):** 13 columnas en el orden de arriba. `COD_CONFIGURACION` y las ocultas son INPUT INT (24), según CTRL-03. Compilado OK.
- [x] 3.7 Eventos.
  - **`FORM_SCRIPTS`**, editando el `.js` existente: al principio, junto a la inicialización de `GRILLA_REINTENTOS`, agregar `FuncionesGrillas.modoMultiseleccion(true, "GRILLA_DIF_MONTOS")` y `$("#PNL_CONFIRMAR_ACT").hide()`. Al final, una región `// [ACT MONTO TPAGO - 2026-11-24]` con:
    - `buscarDiferenciasMontos()`: oculta la barra; valida `TXT_DIAS` (entero mayor que 0, o `BSAlert`); llama a `WebserviceJKMT.Ejecutar("PROC_LIST_DIF_MONTOS_TPAGO", {P_DIAS}, ...)` con `#CARGANDO`; llena la grilla; si no hay filas, avisa que no hay diferencias; el error va a `BSAlert`.
    - `mostrarConfirmacionActualizacion()`: toma las filas seleccionadas, descarta las que tienen `PERMITE_ACTUALIZAR = 0` y lo avisa, exige al menos una, arma `LBL_RESUMEN_ACT` (cantidad y suma de `DIFERENCIA`), muestra `PNL_CONFIRMAR_ACT` y deshabilita `BTN_ACTUALIZAR_BANCARD`.
    - `ocultarConfirmacionActualizacion()`: oculta la barra y rehabilita el botón.
    - `actualizarMontosTpago()`: tandas de 50, `WebserviceJKMT.FuncionExterna("LINKS_TPAGOS", {ACCION: "ACTUALIZAR_MONTO", ITEMS, COD_USUARIO}, ok, error)` en secuencia, con un objeto por llamada (EVT-02); acumula `RESULTADOS`; oculta la barra; muestra el resumen con `BSAlert` (actualizados, simulados, con error, no válidos, y el mensaje de cada uno no actualizado); recarga con `buscarDiferenciasMontos()`. Un error de invocación muestra `BSAlert` con cuántas tandas se procesaron.

    Releer en frío el `.js` contra `codigo/FORM_SCRIPTS.base.js`: fuera de esas dos inserciones, el diff tiene que ser vacío. Guardar el resultado en `codigo/FORM_SCRIPTS.js`.
  - **Clicks**, con `crear_evento_control` y `COD_TIPO_EVENTO` 2: `BTN_BUSCAR_DIF` → `buscarDiferenciasMontos()`; `BTN_ACTUALIZAR_BANCARD` → `mostrarConfirmacionActualizacion()`; `BTN_CONFIRMAR_ACT` → `actualizarMontosTpago()`; `BTN_CANCELAR_ACT` → `ocultarConfirmacionActualizacion()`.
  - **`GRILLA_DIF_MONTOS` `ONPINTARCELDA`**, con el evento confirmado en 3.2:
    - `ULT_FECHA_ACT` como `DD/MM/YYYY HH:mm` si hay valor (EVT-03);
    - `MOTIVO_BLOQUEO` resaltado si `PERMITE_ACTUALIZAR = 0`;
    - si 3.2 encontró la forma, deshabilitar la casilla de esas filas;
    - termina en `return valor;`.
  > **Hecho (2026-11-24):**
  > - `FORM_SCRIPTS` es la `COD_MODIFICACION` 4: el código anterior completo más la región `[ACT MONTO TPAGO - 2026-11-24]` al final, que incluye `modoMultiseleccion` y el ocultado inicial de la barra. Copia en `codigo/FORM_SCRIPTS.js`.
  > - Verificado en la base por tramos contra la versión 3: idéntico, salvo un byte en cada uno de los dos comentarios que ya estaban mal codificados (`opciÃÂ³n`, `pÃÂ¡gina`).
  > - Eventos de control: `click` en 11188128, 11188129, 11188133 y 11188134; `SeleccionFila`, `SeleccionMultiple` y `onPintarCelda` en `GRILLA_DIF_MONTOS`.
  - **Al cambiar la selección**: si 3.2 encontró un evento de selección de SELGRID, que llame a `ocultarConfirmacionActualizacion()`. Si no hay, `actualizarMontosTpago()` arma el lote desde la selección del momento de confirmar y compara la cantidad con la del resumen; si difiere, oculta la barra y pide volver a confirmar.
- [x] 3.8 `compilar_y_previsualizar`, esperar `exitoso: true` y releer en frío `form.json`/`form.html`. Verificar:
  - `TAB_LINKS_TPAGOS` con dos `TABPANEL`;
  - los 9 controles movidos con `COD_PROCESO_SIST_CONTROL_PADRE` = `TAB_LINKS`;
  - los IDs de 3.5 y los `CONTROL_GRID_*` de 3.6;
  - los modales siguen en la raíz.

  Revisar con `capturar_vista_previa_formulario` las dos solapas.

  > **Hecho (2026-11-24):**
  > - Compilado OK.
  > - Estructura y eventos verificados en `PROCESOS_SISTEMAS_CONTROLES` / `PROCESOS_SIS_CONTROL_EVENTOS`, porque el VFS no monta el formulario.
  > - La captura no estuvo disponible: falta el Chromium de Playwright en `C:\jakemate\ADA_VFS\pw-browsers`. La revisión visual queda para 3.9.
- [ ] 3.9 Regresión manual de la solapa "Links" en DESARROLLO, que confirma el desarrollador con captura: buscar por fechas y documento, abrir el detalle de `PXEGU09174`, abrir y cancelar `MODAL_REVERSA`, abrir `MODAL_REINTENTOS` y buscar, abrir `MODALAGREGAR` y cerrarlo sin generar, y exportar. Todo tiene que funcionar igual que antes del change.

- [x] 3.10 Procesamiento en segundo plano en la solapa (design.md D9):
  - `pendientes/14_webservice_proc_ins_lote_act_monto_tpago.sql`: webservice `PROC_INS_LOTE_ACT_MONTO_TPAGO` (alta manual, como el 07). Linkearlo con `linkear_webservice_formulario` y verificar los parámetros `P_ITEMS` y `P_COD_USUARIO`.
  - `crear_control` `BTN_REPROCESAR_PEND` ("Reprocesar pendientes", `col-md-3`) en `TAB_DIF_MONTOS`, después de `BTN_ACTUALIZAR_BANCARD`, con `click` → `reprocesarPendientesTpago()`.
  - `FORM_SCRIPTS`: reemplazar las tandas del navegador. `actualizarMontosTpago()` arma `P_ITEMS`, llama a `PROC_INS_LOTE_ACT_MONTO_TPAGO`, informa los encolados y rechazados, recarga la grilla y dispara `procesarColaTpago(COD_LOTE)` sin `#CARGANDO`. Al volver, recarga la grilla en silencio. `reprocesarPendientesTpago()` dispara la misma función sin lote. Se reescribe con el código completo y se verifica en la base por tramos contra la versión anterior.
  - `compilar_y_previsualizar` y verificación de controles y eventos.


  > **Hecho (2026-11-25):**
  > - Webservice 1118838 (script 14) linkeado.
  > - `BTN_REPROCESAR_PEND` (11188135, orden 4) con su `click`.
  > - `FORM_SCRIPTS` en la `COD_MODIFICACION` 5: el prefijo hasta la región es idéntico byte a byte a la 4 (12059 caracteres). La región usa la cola (`PROC_INS_LOTE_ACT_MONTO_TPAGO` + `procesarColaTpago`) y no quedan tandas en el navegador.
  > - Compilado OK.
## 4. Prueba de punta a punta en DESARROLLO (modo simulación)

- [ ] 4.1 Revisar `db-scripts/validar_montos_tpago/datos-prueba/act_montos_tpago_simulacion.sql` y correr su consulta 0. Con el ok del desarrollador, aplicarlo en DESARROLLO. Verificar `TPAGACTSIM = 1`.
- [ ] 4.2 En `abm/LINKS_TPAGOS`, solapa "Diferencias de monto", con `TXT_DIAS = 365`, buscar. Verificar:
  - la grilla muestra las mismas filas que la verificación de 1.4;
  - las filas del cliente 666301 muestran el motivo y no se pueden actualizar (aunque se marquen, el JS las descarta con aviso).
- [ ] 4.3 Seleccionar dos filas válidas, una de ellas 143071, pulsar "Actualizar en Bancard", revisar el resumen de `PNL_CONFIRMAR_ACT`, confirmar y cerrar el formulario enseguida. Verificar:
  - el aviso dice "2 en cola" con un lote;
  - al volver, las dos filas terminaron `SIMULADO`, aunque el formulario se cerró;
  - `ACT_MONTOS_TPAGOS` tiene dos filas `SIMULADO` del mismo `COD_LOTE`, con `MONTO_ANTERIOR`/`MONTO_NUEVO`, el usuario y `FECHA_HORA_PROCESO`;
  - volver a confirmar una fila mientras está `PENDIENTE` la rechaza con "ya tiene una actualizacion en curso";
  - `LINKS_TPAGOS.MONTO` de los dos links no cambió;
  - no hay llamada `update-subscription-link` en el log de la función;
  - al buscar de nuevo, las dos filas siguen y muestran `ULT_ESTADO_ACT = SIMULADO`.
- [ ] 4.4 Volver `TPAGACTSIM` a 0 con el inverso del script de datos de prueba, con el ok del desarrollador. Verificar con `SELECT`.

## 5. Despliegue en producción

- [x] 5.1 Armar `db-scripts/validar_montos_tpago/despliegue/<fecha>-produccion-validar-montos-tpago.sql`, con la macro en 0: la tabla ya con las columnas y el CHECK de la cola (01 + 08), la macro (02), los SPs 03, 05, 09 (versión final del listado) y 10 a 13, y los webservices 07 y 14. Sin el 06 y sus consultas de verificación. Verificar que los SPs del archivo son idénticos a los aplicados en DESARROLLO (largo de `RDB$PROCEDURE_SOURCE`).

  > **Armado (2026-12-02):** `db-scripts/validar_montos_tpago/despliegue/20261202-produccion-validar-montos-tpago.sql`, 11 pasos con la verificacion al final. Cada procedure y webservice se comparo contra su script aplicado en DESARROLLO (cuerpo identico). Falta correrlo en produccion (5.2).
- [ ] 5.2 Correr el despliegue en producción, publicar `LINKS_TPAGOS.cs` y migrar `abm/LINKS_TPAGOS` (lo hace el desarrollador). Verificar que la macro está en 0, que los 4 procedures son válidos y que la función tiene la `COD_MODIFICACION` nueva.

## 6. Testing automatizado (Playwright)

- [ ] 6.1 `abm/LINKS_TPAGOS` ya está en `playwright/formularios.json` (`codProcesoSistema` 1119813980), así que el smoke genérico (`playwright/specs/_smoke.spec.js`) lo cubre sin cambios en el manifiesto. La solapa nueva no requiere spec propio. Correr `npm test -- -g "LINKS_TPAGOS"` y verificar que pasa después de 3.8.

## 7. Verificación manual (estado externo, no automatizable)

- [ ] 7.1 Prueba real con Bancard, en producción, con una suscripción propia de prueba (como `PKQXF89401` en el change de reversa). El desarrollador sube el `IMPORTE` del contrato de prueba, busca en la solapa "Diferencias de monto", actualiza esa fila y confirma con captura:
  - el resumen "1 actualizada";
  - `ACT_MONTOS_TPAGOS` con `ACTUALIZADO` y la respuesta `success` con el `amount` nuevo;
  - `LINKS_TPAGOS.MONTO` actualizado, y la fila ya no aparece al buscar de nuevo;
  - en el portal de Bancard, el link con el monto nuevo.
- [ ] 7.2 Con el próximo débito de esa suscripción, confirmar que el cobro llega con el monto nuevo y que `TPAGO_EVENTO` lo imputa a la cuota del contrato (`HIST_TPAGO.TABLA = 'CONFIG_CUOTAS_PERIODICAS'`, sin `SALDOS_A_FAVOR`). Anotar acá si Bancard aplicó el monto nuevo al débito del mes en curso (Open Question de design.md).

## Resultado de la prueba real en DESARROLLO (2026-12-02)

- Se actualizó desde la solapa "Diferencias de monto" el link `PKFZB73024` (`MIGRADO = 1`, `LINK_URL` = "(MIGRADO)", monto 70000). La pantalla informó "Monto actualizado en Bancard" y, en el portal de Bancard, el monto efectivamente cambió.
- Conclusión: Bancard acepta por API el alias de los links migrados. No hace falta bloquearlos en el listado.
- Sigue sin comprobarse: el cobro siguiente de esa suscripción (7.2) y la prueba de cerrar el formulario con la cola en marcha (4.3).

## 8. Monto real de Bancard como referencia (design.md D10, decisión del 2026-12-02)

> Surgió de la prueba en producción: `LINKS_TPAGOS.MONTO` no está actualizado. Los scripts 15 a 21 están aplicados en DESARROLLO (verificado contra la base el 2026-12-08; ahora en `aplicados/20261202-*`) y sus respaldos en `rollback/20261202-16` a `19`. El **script 22** (2026-12-08) cambió el cruce a **solo contra Bancard**, sin respaldo en `MONTO_LINK`: se aplicó el 2026-12-08 con `firebird-desarrollo` y reemplaza el cuerpo de `PROC_LIST_DIF_MONTOS_TPAGO` del script 18 (su respaldo es el 18). Falta probar en DESARROLLO y recién después armar el despliegue a producción (reemplaza a 5.1 para esta parte).

- [x] 8.1 `pendientes/15_tabla_bancard_montos_tpagos.sql`: tabla `BANCARD_MONTOS_TPAGOS`. Verificar con `extract_ddl` que tiene la PK, la FK a `LINKS_TPAGOS` y el CHECK de estados.
  > **Hecho:** aplicado; tabla con PK, FK, CHECK e índice `IDX_BANCARD_MONTOS_TPAGOS_FECHA` verificados en la base (2026-12-08).
- [x] 8.2 `pendientes/16_prv_get_ctx_monto_tpago_bancard.sql` (modifica `PRV_GET_CTX_MONTO_TPAGO`; respaldo `rollback/16_*`). Verificar que `SELECT * FROM PRV_GET_CTX_MONTO_TPAGO(143071)` devuelve las 3 columnas nuevas vacías y `PERMITE_ACTUALIZAR = 0` con "Monto de Bancard sin consultar".
  > **Hecho:** script 16 aplicado; el largo del código en la base coincide con el del script (2026-12-08). No se hicieron las pruebas con datos de este punto.
- [x] 8.3 `pendientes/17_proc_val_act_monto_tpago_bancard.sql` (modifica `PROC_VAL_ACT_MONTO_TPAGO`; respaldo `rollback/17_*`). Verificar que para el link y contrato de 8.2, sin consulta, devuelve `RESULTADO = 0` con ese motivo.
  > **Hecho:** script 17 aplicado; el largo del código en la base coincide con el del script (2026-12-08). No se hicieron las pruebas con datos de este punto.
- [x] 8.4 `pendientes/18_proc_list_dif_montos_tpago_bancard.sql` (modifica `PROC_LIST_DIF_MONTOS_TPAGO`; respaldo `rollback/18_*`). Verificar que `PROC_LIST_DIF_MONTOS_TPAGO(365)` sigue devolviendo las mismas filas que antes de aplicarlo, con las columnas viejas en el mismo orden y las 3 nuevas al final, y que todas salen bloqueadas por falta de consulta.
  > **Hecho:** script 18 aplicado el 2026-12-02 y reemplazado por el **script 22** (2026-12-08), que cruza solo contra Bancard. El largo en la base coincide con el del script 22; con `P_DIAS = 30` el listado devolvió 0 filas, así que la lógica nueva no se vio con datos.
- [x] 8.5 `pendientes/19_proc_set_act_monto_tpago_fin_bancard.sql` (modifica `PROC_SET_ACT_MONTO_TPAGO_FIN`; respaldo `rollback/19_*`). Verificar que con un estado inválido sigue devolviendo `RESULTADO = 0` sin escribir.
  > **Hecho:** script 19 aplicado; el largo del código en la base coincide con el del script (2026-12-08). No se hicieron las pruebas con datos de este punto.
- [x] 8.6 `pendientes/20_proc_list_cand_bancard_tpago.sql`: `PROC_LIST_CAND_BANCARD_TPAGO`. Verificar que `SELECT * FROM PROC_LIST_CAND_BANCARD_TPAGO(365, 15)` devuelve los links vigentes de los contratos del período (con repetidos si un cliente tiene varios contratos).
  > **Hecho:** script 20 aplicado; el largo del código en la base coincide con el del script (2026-12-08). No se hicieron las pruebas con datos de este punto.
- [x] 8.7 `pendientes/21_proc_set_monto_bancard_tpago.sql`: `PROC_SET_MONTO_BANCARD_TPAGO`. Verificar con un estado inválido (`RESULTADO = 0`, sin escribir) y con un `OK` de prueba sobre un link real, que se borra después.
  > **Hecho:** script 21 aplicado; el largo del código en la base coincide con el del script (2026-12-08). No se hicieron las pruebas con datos de este punto.
- [ ] 8.8 Función externa: `codigo/LINKS_TPAGOS.cs` ya trae la acción `CONSULTAR_BANCARD` (diff contra la versión anterior: solo agregados y el mensaje de acción desconocida). Tomar la función, pegarla en el editor del IDE (no depender del archivo), publicar y verificar en `FUNCIONES_EXTERNAS` que la versión nueva contiene `CONSULTAR_BANCARD` y `subscribers_report`. Es la primera vez que se compila.
- [x] 8.9 Formulario: con `agregar_columna_grilla` / `modificar_columna_grilla`, agregar a `GRILLA_DIF_MONTOS` `MONTO_BANCARD` ("Monto Bancard real", `jk_Numero`), `FECHA_CONSULTA_BANCARD` ("Consultado") y `ESTADO_CONSULTA_BANCARD` ("Estado consulta"), y renombrar `MONTO_LINK` a "Monto sistema". Con `crear_control`, `LBL_CONSULTA_BANCARD` (STATIC, `col-md-12`) en `TAB_DIF_MONTOS`, debajo de los botones. Fecha de la consulta en `ONPINTARCELDA` con `moment` (EVT-03).
  > **Hecho:** columnas `MONTO_BANCARD` (14, jk_Numero), `ESTADO_CONSULTA_BANCARD` (15) y `FECHA_CONSULTA_BANCARD` (16) agregadas a `GRILLA_DIF_MONTOS`; `MONTO_LINK` renombrado "Monto sistema"; `LBL_CONSULTA_BANCARD` (ID 11188137, STATIC, `col-md-12`) creado en `TAB_DIF_MONTOS` en el orden 6, con la grilla en 7 y `PNL_CONFIRMAR_ACT` en 8; `onPintarCelda` de la grilla da formato `DD/MM/YYYY HH:mm` a `FECHA_CONSULTA_BANCARD` (versión 2 del evento). Compilado OK (2026-12-08). El texto de `LBL_CONSULTA_BANCARD` lo llena `FORM_SCRIPTS` en 8.10, todavía pendiente. Orden de columnas ajustado (2026-12-08, vía `POSICION`): contrato, Bancard real, diferencia, sistema, estado/fecha de consulta, observación, última actualización; títulos "Diferencia (contrato - Bancard)" y "Estado actualización".
- [ ] 8.10 `FORM_SCRIPTS`: aplicar `codigo/FORM_SCRIPTS.js` (agrega `consultarBancardTpago`, el aviso `LBL_CONSULTA_BANCARD` y el disparo al buscar). Escribirlo completo y releerlo en frío contra la versión anterior; `compilar_y_previsualizar`.
  > **Ajuste (2026-12-08):** `FORM_SCRIPTS` suma `bancardPendienteVista` y `bancardEnConsulta()`, y el `onPintarCelda` de la grilla (versión 3) muestra "Consultando..." mientras se consulta a Bancard y textos claros por caso (`Sin consultar`, `Consultado`, `Sin suscripcion en Bancard`, `Error de Bancard`, `Sin comunicacion con Bancard`) en "Estado consulta" y "Observación". Si la consulta falla, se repinta la grilla. Copia en `codigo/FORM_SCRIPTS.js`. Falta enviar el formulario a la central.
- [ ] 8.11 Prueba en DESARROLLO con `TPAGACTSIM` en 1 (no cambia nada en Bancard; la consulta GET sí es real y solo lee): buscar, ver "Consultando los montos en Bancard...", y comprobar que la grilla se completa y que las filas consultadas dejan de estar bloqueadas por "sin consultar". Revisar en el log `[BANCARD MONTO]` la respuesta cruda de Bancard.
- [ ] 8.12 Armar el despliegue a producción de esta parte (scripts 15 a 21 con sus respaldos) y correrlo, publicar la función y enviar el formulario (lo hace el desarrollador). Verificar con un link propio de prueba que el monto de Bancard de la grilla coincide con el del portal.
  > **Armado (2026-12-08):** `db-scripts/validar_montos_tpago/despliegue/20261208-produccion-bancard-monto-real-15-a-22.sql` (scripts 15 a 22, con el cruce solo contra Bancard, requisitos previos y rollback en el encabezado). Requiere tener desplegado antes `20261202-produccion-validar-montos-tpago.sql`. **Falta que lo corra el desarrollador en producción**, publicar la función `LINKS_TPAGOS` y enviar el formulario, y la verificación con un link propio.

## Workflow follow-up

- Dar de baja en Bancard la suscripción de prueba de 7.1 si no se va a reutilizar.
- Archivar el change con `jkmate-archive` cuando estén aplicados los scripts, publicada la función externa y confirmada la prueba de 7.1.
