## 0. Validación del cliente

- [ ] 0.1 El desarrollador envía al cliente (ticket #74734) el borrador `docs/tickets/74734-mensaje-cliente-eliminacion-contratos.md`, que explica qué pide, qué valida, qué hace al confirmar y qué cambia respecto del escritorio. Verificar: el cliente confirma por el ticket antes de pasar a producción

## 1. Base de datos (DESARROLLO)

- [ ] 1.1 Crear `CONTRATOS_ELIMINADOS`, `GEN_CONTRATOS_ELIMINADOS` e índices con `db-scripts/baja_contratos/pendientes/01-create-contratos-eliminados.sql`. Verificar: `search_objects` encuentra la tabla y `SELECT COUNT(*) FROM CONTRATOS_ELIMINADOS` devuelve 0
- [ ] 1.2 Crear `PROC_DEL_CONTRATO_HONDURAS` con `db-scripts/baja_contratos/pendientes/02-proc-del-contrato-honduras.sql`. Verificar: `extract_ddl` del SP devuelve los 6 parámetros `P_*` y la salida `RESULTADO`/`MENSAJE_ERROR`
- [ ] 1.3 Probar el SP en DESARROLLO con parámetros incompletos (sin observación, estado de parcela no permitido, contrato inexistente) y verificar `RESULTADO = 0` con el mensaje esperado y sin filas nuevas en `CONTRATOS_ELIMINADOS` (solo `SELECT ... FROM PROC_DEL_CONTRATO_HONDURAS(...)` con casos que no borran)

## 2. Webservice y dependencias

- [ ] 2.1 `crear_webservice_desde_procedure` con `PROC_DEL_CONTRATO_HONDURAS`, linkeado al formulario 100384986. Verificar en `PARAMS_METODOS_WEBSERV` (o `consultar_parametros_webservice`) los nombres exactos de los parámetros registrados y que `dependencias/dependencias.json` lo lista

## 3. Controles nuevos

- [ ] 3.1 `crear_control` STATIC (`COD_TIPO_CONTROL` 6) `stEstadoPropuesta`, título "Estado Propuesta", `RESPONSIVE` `col-md-3`, nivel raíz junto a `DESCRIPCION`. Verificar en `form.json` tras compilar
- [ ] 3.2 `crear_control` STATIC (6) `stTipoPropuesta`, título "Tipo Propuesta", `RESPONSIVE` `col-md-3`, junto a `stEstadoPropuesta`. Verificar en `form.json` tras compilar
- [ ] 3.3 `compilar_y_previsualizar` (esperar `exitoso: true`) y releer en frío `form.json`/`form.html` buscando `stEstadoPropuesta` y `stTipoPropuesta`

## 4. Eventos JS (edición de eventos existentes en `eventos/`, código completo y relectura en frío)

- [ ] 4.1 `100384986-FORM_ONLOAD.js`: ocultar `stEstadoPropuesta`/`stTipoPropuesta` por defecto y agregar la rama `if (existePrecompilador("PRJ_HONDURAS"))` que los muestra y oculta los controles listados en la spec ("Controles visibles en la rama Honduras"). Verificar: diff contra el original sin pérdida de las ramas `PRJ_DURAN`/`PRJ_TEPIC`/`PRJ_FUTURO`
- [ ] 4.2 `100384986-10038766-CONTROL_FORM_10038766_CLICK.js`: en el callback de `buscarContratosTitular`, llenar `stEstadoPropuesta` con `ESTADO_PROPUESTA` y `stTipoPropuesta` con `TIPO_CONTRATO`. Verificar con relectura en frío
- [ ] 4.3 `100384986-10038768-CONTROL_FORM_10038768_CLICK.js`: en el callback de `PROC_GET_CONTRATO_X_PROPUESTA`, llenar los mismos controles con `resultados[0].ESTADO_PROPUESTA` y `resultados[0].TIPO_CONTRATO`. Verificar con relectura en frío
- [ ] 4.4 `100384986-FORM_SCRIPTS.js`: `validarCamposHonduras()` (contrato, `ddlEstLug`, `ddlEstPar`, `txtObs` no vacío, `BSAlert` por cada faltante) llamada al inicio de `validarBajaContrato()` con `PRJ_HONDURAS`; en `continuarBaja()`, rama `PRJ_HONDURAS` que llama a `eliminarContratoHonduras()`: `BSConfirm` "¿Confirma eliminar el contrato Nro X?" y `WebserviceJKMT.Ejecutar("PROC_DEL_CONTRATO_HONDURAS", ...)` con objeto propio, nulos como `undefined`, `BSAlert` en error de invocación, `RESULTADO != 1` y respuesta vacía; con éxito "Contrato eliminado correctamente." y `limpiarForm()`. `limpiarForm()` vacía `stEstadoPropuesta`/`stTipoPropuesta`. Verificar: relectura en frío contra el original (ramas Tepic y genérica intactas)
- [ ] 4.5 `compilar_y_previsualizar` (`exitoso: true`) y releer en frío `form.html` buscando `PRJ_HONDURAS` y `PROC_DEL_CONTRATO_HONDURAS`

## 5. Prueba funcional en DESARROLLO

- [ ] 5.0 Activar `PRJ_HONDURAS` en DESARROLLO solo para la prueba con `db-scripts/baja_contratos/datos-prueba/prj-honduras-temporal.sql` (DESARROLLO hoy no lo tiene) y, al terminar 5.2, correr la limpieza de su encabezado. Verificar: `SELECT * FROM TABLA_PRECOMPILADORES` antes y después
- [ ] 5.1 Con un contrato real de DESARROLLO sin inhumaciones, títulos ni cuotas pagadas, eliminar desde el formulario y verificar: contrato borrado, lugares y parcela en los estados elegidos, fila en `HIST_ESTADOS_PARCELAS` con "Baja de contrato Nro X - Propuesta Y" y fila completa en `CONTRATOS_ELIMINADOS`
- [ ] 5.2 Con un contrato con inhumaciones y otro con cuotas pagadas, verificar que el formulario muestra el mensaje del SP y nada cambia
- [ ] 5.3 Sin `PRJ_HONDURAS`, abrir el formulario y verificar que se ve igual que antes y que la baja genérica sigue llamando a `wsBajaContratosJK3`

## 6. Testing automatizado (Playwright)

- [ ] 6.1 El formulario `baja_contratos` (100384986) ya está en `playwright/formularios.json`: correr `npm test -- -g "baja_contratos"` y verificar que el smoke genérico pasa (no hace falta spec propio)

## 7. Pase a Honduras

- [ ] 7.1 El desarrollador corre a mano en la base de Honduras `01-create-contratos-eliminados.sql` y `02-proc-del-contrato-honduras.sql` (desde `aplicados/`) y confirma; luego se sincroniza el formulario y el webservice
- [ ] 7.2 Probar en `honduras-test` la eliminación de un contrato sin impedimentos y verificar la fila en `CONTRATOS_ELIMINADOS`
