## 1. Base de datos (DESARROLLO)

- [ ] 1.1 Crear `PROC_SET_DESAC_ALERT_MEN_CLI` en DESARROLLO con `db-scripts/ConsultaMostradorServiciosSociales/pendientes/PROC_SET_DESAC_ALERT_MEN_CLI.sql` (SP nuevo en DESARROLLO, copiado sin cambios de `omsasersoc-test`; no requiere rollback). Verificar con `SELECT RDB$PROCEDURE_NAME FROM RDB$PROCEDURES WHERE RDB$PROCEDURE_NAME = 'PROC_SET_DESAC_ALERT_MEN_CLI'` que el SP existe y que sus parámetros (`PCOD_CATEGORIA_MENSAJE`, `PLEIDO`, `PCOD_USUARIO_CANCELO_ALARMA`, `RESULTADO`) coinciden con el `SSQL` del webservice 11185170.

## 2. Preparación del formulario

- [ ] 2.1 Tomar el formulario `1000010134` (`abm/ConsultaMostradorServiciosSociales`, estado SOLICITUD APROBADA) con `jkmate-form-checkout`. Verificar que quede montado en `JK3-ADA/Forms/1000010134-ConsultaMostradorServiciosSociales/` y leer su `AGENTS.md`.
- [ ] 2.2 Confirmar que `eventos/` del formulario montado trae `FORM_SCRIPTS` en la versión vigente (evento 173613 o posterior), con `BuscaDatos`, `validarSaldoFavorCliente` y `CargarMensaje`.
- [ ] 2.3 Revisar `dependencias/dependencias.json` y, mostrando la tabla y con confirmación explícita, linkear con `linkear_webservice_formulario` `ObtenerAlertaMensaje` (11185147) y `PROC_SET_DESAC_ALERT_MEN_CLI` (11185170). Verificar que los dos aparezcan en `listar_webservices_del_formulario`.

## 3. Control

- [ ] 3.1 Crear el botón con `crear_control`: `COD_TIPO_CONTROL` 25, `ID` `btnDesactivarAlerta`, `TITULO` "Desactivar alerta", `RESPONSIVE` `col-md-2`, padre `TAB_CONTACTOS_ACTUAL` (1117412344). Ubicarlo después de "Cargar" (`CONTROL_FORM_100801125`) y antes del HTMLBOX `CONTROL_FORM_10079298` con `mover_control`, pasando `nuevoContenedorPadreId`. Verificar en `form.json` el padre y el orden.
- [ ] 3.2 Crear con `crear_evento_control` el evento `click` (tipo 2) de `btnDesactivarAlerta`; el cuerpo solo llama a `desactivarAlertaContacto();`. Antes, confirmar en `skills/esquema-eventos.json` que el tipo 2 está en `relaciones_controles` para el tipo 25. Verificar que el `.js` aparezca en `eventos/`.

## 4. JavaScript (`FORM_SCRIPTS`)

- [ ] 4.1 Agregar en `FORM_SCRIPTS` la variable `codMensajeAlertaVigente` y la función `consultarAlertaContacto(codCliente, mostrarAviso)`:
  - invoca de forma asincrónica `WebserviceJKMT.Ejecutar("ObtenerAlertaMensaje", { COD_CLIENTE: codCliente }, ...)`;
  - valida `resultados.length` antes de indexar;
  - guarda `COD_MENSAJE_CLIENTE`;
  - muestra u oculta `$("#btnDesactivarAlerta").parent()`;
  - si `mostrarAviso` es verdadero, muestra "Debe revisar las observaciones: " + `MENSAJE` con `BSAlert` (Bootstrap 4) o `BSNotify(..., "info")`, según `detectarBootstrapVersion()`;
  - los errores van por `BSAlert`.

  Escribir el evento completo y releerlo en frío contra el original: no se debe perder código.
- [ ] 4.2 Agregar `desactivarAlertaContacto()`:
  - sin `codMensajeAlertaVigente`, no hace nada;
  - si no, invoca `PROC_SET_DESAC_ALERT_MEN_CLI` con `{ PCOD_CATEGORIA_MENSAJE: codMensajeAlertaVigente, PLEIDO: 1, PCOD_USUARIO_CANCELO_ALARMA: User_Data.COD_USUARIO }` (con un comentario que aclare que el parámetro recibe el código del mensaje);
  - con `RESULTADO == 1` informa "La alerta fue desactivada" y llama a `consultarAlertaContacto($("#txtcodclie").val(), false)`;
  - en cualquier otro caso muestra el error con `BSAlert`.
- [ ] 4.3 En `BuscaDatos`:
  - al inicio, limpiar `codMensajeAlertaVigente` y ocultar `$("#btnDesactivarAlerta").parent()`;
  - en el callback del browser `CONSULTA_CO_TITULAR_FILTRO_JK3`, inmediatamente después de `validarSaldoFavorCliente(fila.COD_CLIENTE)`, llamar a `consultarAlertaContacto(fila.COD_CLIENTE, true)`.

  Verificar releyendo el `.js` que no se tocó otra lógica del callback (protegido, `COD_PROTEGIDO`).
- [ ] 4.4 En `CargarMensaje()`, después de grabar con `PROC_GRABAR_MENSAJE_EVENTO` y recargar la grilla, llamar a `consultarAlertaContacto($("#txtcodclie").val(), false)`.
- [ ] 4.5 En el `onLoad` del formulario (o donde se inicializan los controles), ocultar `$("#btnDesactivarAlerta").parent()`. Verificar en el navegador que al abrir el formulario el botón no se ve.

## 5. Compilación y verificación

- [ ] 5.1 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true` y releer en frío `form.json`/`form.html`:
  - buscar `btnDesactivarAlerta` y confirmar tipo, padre, `RESPONSIVE` y orden;
  - confirmar que el evento `click` quedó asociado.

## 6. Testing

- [ ] 6.1 Testing automatizado (Playwright): el formulario ya está en `playwright/formularios.json` (`1000010134`, `ConsultaMostradorServiciosSociales`), así que el smoke genérico lo cubre. Correr `npm test -- -g "ConsultaMostradorServiciosSociales"` y verificar que pase. No hay spec nuevo que escribir.
- [ ] 6.2 Testing con Claude in Chrome contra DESARROLLO. Preparar datos de prueba descartables, si no hay un cliente con alerta, en `db-scripts/ConsultaMostradorServiciosSociales/datos-prueba/`. Ejercitar:
  - **(a)** cliente con mensaje vigente en una categoría con `INFORMA_ALERTA = 1`: aparece el aviso y el botón se ve;
  - **(b)** "Desactivar alerta": el mensaje queda con `LEIDO = 1`, `COD_USUARIO_CANCELO_ALARMA` y `FECHA_CANCELO_ALARMA` en `MENSAJES_CLIENTES`, y al volver a buscar no hay aviso;
  - **(c)** cliente con dos alertas: tras desactivar una, el botón sigue visible;
  - **(d)** cliente sin alertas: sin aviso ni botón y sin errores en consola;
  - **(e)** cargar un contacto en categoría con alerta: el botón aparece sin aviso emergente;
  - **(f)** búsqueda por código externo: aparece el aviso.
- [ ] 6.3 Verificación manual (requiere confirmación del desarrollador, preferentemente con captura): con un cliente que tenga saldo a favor y alerta vigente en Bootstrap 4, los dos avisos se ven y uno no tapa al otro. Si se superponen, aplicar la mitigación de design.md (Riesgos) y repetir.
