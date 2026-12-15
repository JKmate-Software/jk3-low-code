## 1. Base de datos (DESARROLLO, con confirmación explícita del desarrollador)

- [x] 1.1 Aplicar `db-scripts/ModificarCuota/pendientes/01-insert-config-general-catm-modcu.sql` (macro `CATM_MODCU` con `VALOR_ENTERO` NULL). Verificar con `SELECT * FROM CONFIGURACION_GENERAL WHERE MACRO = 'CATM_MODCU'` que hay una sola fila, con `TABLA_REFERENCIA = 'CAT_MENSAJE'`.
- [x] 1.2 Aplicar `db-scripts/ModificarCuota/pendientes/02-create-proc-ins-contacto-mod-cuota.sql`. Verificar en DESARROLLO:
  - con la macro en NULL, `SELECT * FROM PROC_INS_CONTACTO_MOD_CUOTA(<config existente>, <usuario>, 'PRUEBA')` devuelve `RESULTADO = 1` y no agrega filas a `MENSAJES_CLIENTES`;
  - con un `P_COD_CONFIGURACION` inexistente y la macro en NULL, también devuelve `RESULTADO = 1` (la macro corta primero).

## 2. Webservice

- [x] 2.1 Crear y linkear el webservice con `crear_webservice_desde_procedure` (`nombreProcedure: PROC_INS_CONTACTO_MOD_CUOTA`, formulario 1111210252). Verificar con `consultar_parametros_webservice` los nombres exactos de los parámetros (`P_COD_CONFIGURACION`, `P_COD_USUARIO`, `P_DETALLE` tipo `Text`), y que figure en `dependencias/dependencias.json` del formulario.
  _Hecho: webservice 111741976, linkeado (`listar_webservices_del_formulario`) y presente en `dependencias/dependencias.json` del VFS (`H:DESARROLLOJK3-ADAFormsI1210252-ModificarCuota`)._

## 3. Eventos del formulario (abm/ModificarCuota, 1111210252)

- [x] 3.1 Tomar/montar `JK3-ADA/Forms/1111210252-ModificarCuota/` en esta instancia, leer su `AGENTS.md` y guardar una copia del `FORM_SCRIPTS` actual y de `btnGuardarFechaSus` (click) para la comparación en frío. Verificar que coinciden con lo leído de la BD en la exploración (evento de formulario 1030, `COD_MODIFICACION` 19).
  _Hecho: el formulario está montado en el VFS de esta máquina (`H:DESARROLLOJK3-ADAFormsI1210252-ModificarCuota`, no en `D:` ni en `Z:`). Los originales se tomaron de la BD (`PROCESOS_SISTEMAS_EVENTOS` 172669, `SCRIPTS`; `PROCESOS_SIS_CONTROL_EVENTOS` 352568, click) y se guardaron en el scratchpad de la sesión. Coinciden con la exploración: la versión de hoy 13:29 es idéntica a la del 2026-10-14._
- [x] 3.2 En `FORM_SCRIPTS`, agregar el helper `registrarContactoModCuota(codConfiguracion, accion, detalle)` (design D5): llamada sincrónica a `PROC_INS_CONTACTO_MOD_CUOTA` con `WebserviceJKMT.Ejecutar`, `P_COD_USUARIO = _cod_usuario`, y retorno `""` o el texto del aviso. Verificar leyendo el código que valida `res.length > 0` antes de leer `res[0]` y que cubre el callback de error.
- [x] 3.3 Llamar al helper después del éxito de cada acción del `FORM_SCRIPTS` (spec "Un contacto por cada acción exitosa", detalle según design D6), concatenando el aviso al `BSAlert` de éxito existente:
  - `AnularCuota`: rama masiva con `arrayAnulados`, solo si `cantAnulados > 0`; rama de una fila;
  - `EliminarCuotas`;
  - `DividirCuota`, `GenSobreCuota`, `AgregarCuotas`;
  - `Btn_ActVencimiento`, `updateCliente`;
  - `GuardarDescuento`, `GuardarGastos`;
  - `eliminarcuotas` y `eliminargastos`: `BSAlert` solo si hay aviso.

  Verificar que ninguna rama de error o de cancelación llama al helper.
- [x] 3.4 Reescribir `FORM_SCRIPTS` completo: editando `eventos/1111210252-FORM_SCRIPTS.js` (nunca append por shell), o con `crear_evento_formulario` y el código entero. Releerlo en frío contra la copia de 3.1 y confirmar que solo cambiaron el helper y las llamadas de 3.3, sin funciones ni variables perdidas (`Ses_FECHA_CUOTA`, `CargarDdl`, `BuscarCliente`, etc.).
  _Hecho con `crear_evento_formulario` (`SCRIPTS`), nueva versión `COD_MODIFICACION` 20. Relectura desde la BD: largo igual al esperado (36031), acentos correctos, 33 funciones (31 originales + 2), y las únicas líneas originales que cambiaron son los 10 `BSAlert` de éxito. Los saltos de línea quedaron en LF. `eventos/1111210252-FORM_SCRIPTS.js` del VFS es idéntico al código esperado._
- [x] 3.5 Reescribir el click de `btnGuardarFechaSus` con el código completo (edición del `.js` del evento o `crear_evento_control`, tipo de evento click ya existente), agregando el helper con la acción `SUSPENDIDO HASTA` después de `RESULTADO` distinto de 0. Releerlo en frío contra la copia de 3.1.
  _Hecho con `crear_evento_control` (control 111747177, click), `COD_MODIFICACION` 2. Relectura: 853 caracteres, igual al esperado; `eventos/1111210252-111747177-btnGuardarFechaSus_CLICK.js` del VFS es idéntico._
- [x] 3.6 `compilar_y_previsualizar` del formulario 1111210252, esperar `exitoso: true`. Verificar con una lectura fresca de `form.html` que contiene `registrarContactoModCuota` y que el click de `btnGuardarFechaSus` incluye la llamada.
  _Compilación `exitoso: true`. `form.html` de este formulario solo trae el markup: tampoco contiene las funciones que ya existían (`BuscarDts`, `AnularCuota`). El JS de eventos se compila en `PROCESOS_SISTEMAS.JAVASCRIPT`, y ahí se verificó: contiene `registrarContactoModCuota`, `concatenarAviso`, `PROC_INS_CONTACTO_MOD_CUOTA`, las 12 acciones y `SUSPENDIDO HASTA`._

## 4. Pruebas en plenitud-test

- [x] 4.1 Antes del pase, comparar el `FORM_SCRIPTS` (1030) y el click de `btnGuardarFechaSus` de plenitud-test con los originales de DESARROLLO (copia de 3.1), consultando `firebird-clientes` con `base: "plenitud-test"` en modo lectura. Si difieren, resolverlo con el desarrollador antes de pasar.
- [x] 4.2 El desarrollador pasa a plenitud-test el SP, la fila `CATM_MODCU` (con `VALOR_ENTERO = 2057`), el webservice y el formulario. Confirmar con un `SELECT` en plenitud-test que existen el SP, la macro con 2057 y el webservice.
- [x] 4.3 Verificar en plenitud-test que cada acción exitosa del spec deja un contacto en `MENSAJES_CLIENTES` (categoría 2057, usuario, `COD_CONFIGURACION`, mensaje `CUOTA MODIFICADA DESDE MODIFICAR CUOTAS PERIODICAS - <acción> - <detalle>`) y que se ve en Consulta Mostrador > Contactos > "Titular actual". Incluye:
  - anulación masiva parcial: un solo contacto, solo con las anuladas;
  - una acción con error: sin contacto;
  - una cancelación en `BSConfirm`: sin contacto.

  Requiere confirmación del desarrollador, con captura o descripción de lo visto.
  _Hecho en plenitud-test (2026-11-04) con la afiliación 689627 (cliente 6681583), usuario 246, con confirmación del desarrollador en cada paso. Contactos 6016828-6016835, todos con categoría 2057 y COD_CONFIGURACION 689627:_
  - _partir cuota 13 (6016828) y sobre cuota 12 (6016829);_
  - _anulación masiva 6/10/11: un solo contacto con 11 y 10, sin la 6 rendida (6016830);_
  - _anulación de la 9 sola (6016831);_
  - _suspendido hasta 31/12/2026 (6016833; `wsSetSuspendidoHasta` graba además su propio contacto con categoría 0, y se decidió mantener los dos);_
  - _alta y baja de descuento (6016834, 6016835)._
  _La cancelación de Eliminar Cuotas y el error de validación de Partir Cuota no grabaron contacto._

- [x] 4.4 Verificar el aviso de falla: con `CATM_MODCU` apuntando a una categoría inexistente, una acción exitosa muestra su mensaje más el aviso con el `MENSAJE_ERROR` del SP, y la acción queda hecha. Al terminar, volver la macro a 2057. Requiere confirmación del desarrollador.
  _Confirmado por el desarrollador (2026-11-04): vio el aviso con la categoría inválida. En la BD: no se grabó ningún contacto después del 6016835 y `CATM_MODCU` volvió a 2057. No se identificó en la base qué acción se usó (en la afiliación 689627 no hay cambios visibles)._

## 5. Testing automatizado (Playwright)

- [x] 5.1 `ModificarCuota` ya está en `playwright/formularios.json`, así que lo cubre el ritual smoke genérico (`_smoke.spec.js`) y no hace falta un spec nuevo. Correr `npm test -- -g "ModificarCuota"` (toolchain externo, ver `playwright/README.md`) y verificar que pasa (exit code 78 = entorno inalcanzable, no falla).
