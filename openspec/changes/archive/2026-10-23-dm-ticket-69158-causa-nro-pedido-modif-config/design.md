## Context

- **Generación SS (111161007)** edita la afiliación en tablas temporales (`CONFIG_CUOTAS_PER_TEMP`, `CONFIG_CUOTA_PER_CLI_TEMP`, …) y la pasa a las definitivas en `GenerarCertificado()` (`FORM_SCRIPTS.js`) vía `PROC_GUARDAR_CUOPER_DE_TEMPO`. La variable global `EDICION` (se pone en `true` en `CargarDtsContrato()` y en `false` en `limpiarFormulario()`) distingue afiliación existente de alta.
- `GenerarCertificado()` se invoca desde: `CONTROL_FORM_111121519` (Generar Certificado), `btnRenovacion` (después de `PROC_RENOVAR_CONFIG_USU`, con `esRenovacion = true`) y `btnAplicarCambios` (`modal_planes`, que solo se abre en el recupero no-Plenitud vía `validarRecupero()`: queda fuera de alcance).
- Al final de `GenerarCertificado()`, si `PROC_GET_TODOS_BAJA_CONFIG` indica que todos quedaron de baja, se llama a `iniciarBaja()`, que abre `#modalBaja`; el usuario confirma con `bDarBaja` → `continuarBaja()` → `PROC_BAJA_CERTIFICADO`. La misma ventana se abre a mano con `dDarBajaContrato`.
- Recupero en Plenitud: `btnRecupero` → `recuperarContratoPlenitud()` → `JKMT_RECUPERAR_CERTIF` (toca tablas temporales) → aviso "Proceda a generar el certificado para finalizar".
- Retiro Venta: `bRegenerarContrato` abre `#modalRegenerarVenta`; `bRealizarRegeneracion` → `continuarRegenerarVenta()` → `PROC_REGENERAR_VENTA_SS`. El webservice existe en DESARROLLO pero el procedure solo en la base de Plenitud. Verificado en `PLENITUD_TEST` (2026-10-19): **solo escribe tablas temporales** (`CONFIG_CUOTA_PER_CLI_TEMP`, `CONFIG_CLIENTE_SERV_ADIC_TEMP`); en el callback de éxito el JS solo llama a `ActualizarRegistroSolicitud()` y `finalizarRegenerarVenta()` (aviso "Por favor confirme revisando la grilla de integrantes"). El cambio se consolida después con Generar Certificado, igual que el recupero.
- **Consulta Mostrador (1000010134)**: la pestaña `CONTROL_FORM_111747183` contiene `FECHA_DESDE_AFI`, `FECHA_HASTA_AFI`, `BTN_OBTENER_AFI` y `GRILLA_AFI`; `BTN_OBTENER_AFI_CLICK` valida afiliación y fechas y llama a `PROC_HIST_COTITULAR_PLAN_XFEC` usando `#TXTCOD_CONFIG` con `WebserviceJKMT.Ejecutar` (**asíncrono**, carga `GRILLA_AFI` en el callback de éxito).
- Generación SS ya usa `CallWebService(nombre, params)` (síncrono, devuelve el array) y `existePrecompilador("PRJ_...")` con `.hide()` en `FORM_ONLOAD.js` para variantes por cliente.

## Goals / Non-Goals

**Goals:**
- Registrar quién, cuándo, por qué y con qué N° de pedido se modificó una afiliación existente, solo en Plenitud.
- Una fila por acción del usuario, sin duplicados entre flujos encadenados.
- Mostrar ese registro en Consulta Mostrador, en Contactos › Titular actual (antes, pestaña Cambios; ver D9).
- Que la Causa sea una categoría de `CAT_MENSAJE` elegida de una lista, no texto libre (D9).
- Cero impacto para otros clientes y cero cambios en SPs existentes.

**Non-Goals:**
- Registrar altas nuevas.
- Registrar qué campos cambiaron (eso sigue en las tablas `HIST_*` y `GRILLA_AFI`).
- Filtrar o administrar qué categorías de `CAT_MENSAJE` se ofrecen como Causa (se muestran todas, como en `ddlCatMensaje`).
- Filtrar por fechas la grilla de modificaciones en Consulta Mostrador (se muestran todas las de la afiliación).
- Tocar `modal_planes`/`btnAplicarCambios` ni el recupero no-Plenitud.
- Modificar `PROC_HIST_COTITULAR_PLAN_XFEC` ni `GRILLA_AFI`.

## Decisions

### D1. Tabla de log propia (cabecera), no columnas en `HIST_*`
Causa y N° Pedido describen la modificación completa; las `HIST_*` guardan una fila por integrante/adicional cambiado (o ninguna si cambió un dato de cabecera). Se crea `LOG_MODIF_CONFIGS`:

| Columna | Tipo | Regla |
|---|---|---|
| `COD_LOG_MODIF_CONFIG` | `INTEGER NOT NULL` | PK `PK_LOG_MODIF_CONFIGS`, autonumerada por trigger `LOG_MODIF_CONFIGS_BI` con `GEN_LOG_MODIF_CONFIGS` |
| `COD_CONFIGURACION` | `INTEGER NOT NULL` | FK `FK_LOG_MODIF_CONFIGS_CFG` → `CONFIG_CUOTAS_PERIODICAS` |
| `FECHA_HORA` | `TIMESTAMP DEFAULT CURRENT_TIMESTAMP NOT NULL` | hora del servidor |
| `COD_USUARIO` | `INTEGER NOT NULL` | FK `FK_LOG_MODIF_CONFIGS_USUARIO` → `USUARIOS` |
| `COD_CATEGORIA_MENSAJE` | `INTEGER NOT NULL` | FK `FK_LOG_MODIF_CONFIGS_CAT_MSJ` → `CAT_MENSAJE` (reemplaza a `CAUSA VARCHAR(200)` + CHECK `CHK_LOG_MODIF_CONFIGS_CAUSA`, ver D9) |
| `NRO_PEDIDO` | `VARCHAR(20) NOT NULL` | CHECK `CHK_LOG_MODIF_CONFIGS_PEDIDO`: `SIMILAR TO '[A-Z0-9\-]+' ESCAPE '\'` (letras, dígitos y guion, en mayúsculas; antes `'[0-9]+'`, ver D11). Texto para conservar ceros a la izquierda |

Índice `IDX_LOG_MODIF_CONFIGS_CFG_FEC` (`COD_CONFIGURACION`, `FECHA_HORA`). Sin columna de operación (decisión del desarrollador).

### D2. Grabación por llamada aparte desde JS, sin tocar SPs existentes
`PROC_INS_LOG_MODIF_CONFIG(P_COD_CONFIGURACION, P_COD_USUARIO, P_COD_CATEGORIA_MENSAJE, P_NRO_PEDIDO)` (antes `P_CAUSA`, ver D9) → `RESULTADO`, `MENSAJE_ERROR`; valida todo y hace el INSERT. Se invoca después de que la operación terminó bien.
- Alternativa descartada: agregar parámetros a `PROC_GUARDAR_CUOPER_DE_TEMPO`/`PROC_BAJA_CERTIFICADO` (misma transacción, pero modifica SPs compartidos con otros clientes y obliga a analizar consumidores).
- Trade-off: no es atómico (ver Riesgos).

### D3. Funciones nuevas en `FORM_SCRIPTS.js`
- `esModifRegistrable()`: `existePrecompilador("PRJ_PLENITUD") && EDICION`.
- `validarDatosModificacion()`: si `!esModifRegistrable()` devuelve `true`; si no, exige una opción elegida en `#ddlCausaModif` (`$("#ddlCausaModif").val()` con valor; antes `$.trim(#txtCausaModif)`) y `#txtNroPedidoModif` no vacío; si falta, `BSAlert("Complete Causa y N° de Pedido de la modificación antes de continuar.")` y devuelve `false`.
- `registrarModificacion(codConfiguracion)`: si `!esModifRegistrable()` no hace nada; si no, `CallWebService("PROC_INS_LOG_MODIF_CONFIG", {...})` con `P_COD_CATEGORIA_MENSAJE: $("#ddlCausaModif").val()` y ante `RESULTADO != 1` o respuesta vacía, `BSAlert` con "La operación se realizó, pero no se pudo registrar la modificación: …".
- `mostrarPanelModificacion()` / `limpiarDatosModificacion()`: muestran/ocultan `PANEL_DATOS_MODIF` y vacían los campos.

### D4. Dónde se valida (antes de ejecutar nada)
| Acción | Evento | Por qué ahí |
|---|---|---|
| Generar Certificado | `CONTROL_FORM_111121519_CLICK` | botón directo |
| ~~Renovación~~ | ~~`BTNRENOVACION_CLICK`~~ | No se valida desde el ajuste del cliente del 2026-10-21 (D10) |
| Recupero | `BTNRECUPERO_CLICK` (rama Plenitud) | antes del `BSConfirm` |
| Retiro Venta | `BREGENERARCONTRATO_CLICK` (abre `#modalRegenerarVenta`) | el modal tapa el panel; mismo criterio que el desarrollador eligió para "Aplicar": validar al abrir |
| Baja manual | `DDARBAJACONTRATO_CLICK` (abre `#modalBaja`) | ídem |

La baja automática no se valida: viene de un `GenerarCertificado()` que ya validó.

### D5. Dónde se graba (una fila por acción)
- **`GenerarCertificado()`**: después de `PROC_GUARDAR_CUOPER_DE_TEMPO` OK y del resto del guardado, y **antes** de `PROC_GET_TODOS_BAJA_CONFIG` → `registrarModificacion(codConfiguacion)`. Solo si `!esRenovacion` (D10). Cubre Generar Certificado y el cierre del Recupero y del Retiro Venta en Plenitud; la Renovación (`GenerarCertificado(true)`) no graba. No se registra en `recuperarContratoPlenitud()` ni en `continuarRegenerarVenta()`: `JKMT_RECUPERAR_CERTIF` y `PROC_REGENERAR_VENTA_SS` solo escriben tablas temporales (verificado en `PLENITUD_TEST`), así que grabar ahí duplicaría la fila del guardado. La validación al abrir la regeneración (D4) se mantiene, para avisar antes de empezar.
- **`continuarBaja()`**: en el callback de éxito de `PROC_BAJA_CERTIFICADO`, **solo si la baja es manual**. Variable global nueva `BAJA_AUTOMATICA` (false por defecto): `GenerarCertificado()` la pone en `true` justo antes de `iniciarBaja()`; `DDARBAJACONTRATO_CLICK` la pone en `false`; `continuarBaja()` graba solo si es `false`. Se resetea en `limpiarFormulario()`.
- Como `finalizarBaja()` y `GenerarCertificado()` llaman a `limpiarFormulario()`, los campos se vacían después de cada operación completa. La regeneración no limpia el formulario ni los campos: Causa y N° Pedido quedan cargados para el Generar Certificado que la consolida.

### D6. Visibilidad solo Plenitud sin parpadeo
Panel contenedor `PANEL_DATOS_MODIF` (DIV, `col-md-6 ml-auto ms-auto`: mitad derecha del contenedor. `ml-auto` (BS4) y `ms-auto` (BS5) aplican `margin-left: auto !important`, que gana sobre el `style="margin: 0px"` inline que el motor pone en el wrapper de DIV/PANEL; cada versión ignora la clase que no conoce. Se descartó `offset-md-6`: sin `!important`, el estilo inline lo anula y el panel queda a la izquierda) creado como primer hijo de `CP1_CONTROL_FORM_11258234` con `VISIBLE` desactivado; adentro `ddlCausaModif` (SELECTDATASET, `col-md-8`, título "Causa *", dataset de `CAT_MENSAJE`; reemplaza al TEXT `txtCausaModif`, ver D9) y `txtNroPedidoModif` (TEXT, `col-md-4`, longitud 20, título "N° Pedido *"), anchos relativos al panel. `CargarDtsContrato()` llama a `mostrarPanelModificacion()` (que solo muestra si Plenitud) y `limpiarFormulario()` a `limpiarDatosModificacion()` + ocultar. El filtro de caracteres (solo dígitos; desde D11, letras, dígitos y guion en mayúsculas) va en un evento `keyup`/`input` de `txtNroPedidoModif` (confirmar el tipo en `esquema-eventos.json`).
- Fallback si `VISIBLE` desactivado renderiza el control como `input type="hidden"` o no permite mostrarlo después: crear el panel visible y ocultarlo en `FORM_ONLOAD.js` para todo cliente que no sea Plenitud (patrón ya usado con `PRJ_AREVALO`), aceptando un parpadeo mínimo.
- Resultado de la implementación: `VISIBLE` no está implementada en el motor (`esquema-propiedades.json`), así que se aplicó el fallback: los controles se crean sin `VISIBLE` y se ocultan por JS.
- En Consulta Mostrador, el título y la grilla van en un PANEL `PANEL_MODIF_AFI` (tipo 11, título "Modificaciones registradas", `col-md-12`) con `GRILLA_MODIF_AFI` adentro: el PANEL se renderiza como `card` con el título en `card-header`. Se descartó un STATIC (`LBL_MODIF_AFI`, tipo 6), usado en la primera implementación, porque el motor lo renderiza como `<label>` + `<input readonly>` vacío. En no-Plenitud el onLoad oculta solo el wrapper de `PANEL_MODIF_AFI`. Desde D9, `PANEL_MODIF_AFI` vive en `TAB_CONTACTOS_ACTUAL`, no en `CONTROL_FORM_111747183`; el ocultamiento no cambia.

### D7. Consulta: SP propio y grilla aparte
`PROC_GET_LOG_MODIF_CONFIG(P_COD_CONFIGURACION, P_FECHA_DESDE DATE, P_FECHA_HASTA DATE)` → `FECHA_HORA`, `COD_USUARIO`, `USUARIO` (`USUARIOS.NOMBRE`), `CAUSA`, `NRO_PEDIDO`, orden `FECHA_HORA DESC`. El SP compara `FECHA_HORA >= P_FECHA_DESDE AND FECHA_HORA < DATEADD(1 DAY TO P_FECHA_HASTA)` para incluir el día completo (convención: lo resuelve el SP, no el JS). No devuelve `RESULTADO`/`MENSAJE_ERROR`: es una consulta de grilla, como el resto de los `PROC_GET_*` del formulario.
`BTN_OBTENER_AFI_CLICK`: dentro del callback de éxito de `PROC_HIST_COTITULAR_PLAN_XFEC` (la llamada es asíncrona; así solo se consulta si pasaron las validaciones y cargó `GRILLA_AFI`), si `existePrecompilador("PRJ_PLENITUD")`, invoca `PROC_GET_LOG_MODIF_CONFIG` con los mismos parámetros, formatea `FECHA_HORA` a `DD/MM/YYYY HH:mm` con `moment` y `FuncionesGrillas.llenarGrilla("GRILLA_MODIF_AFI", …)`. Columnas: `FECHA_HORA` "Fecha-Hora", `USUARIO` "Usuario", `CAUSA` "Causa", `NRO_PEDIDO` "N° Pedido".
- Alternativa descartada: extender `PROC_HIST_COTITULAR_PLAN_XFEC` (compartido, mezcla filas de detalle con cabecera, vinculación por timestamp frágil).
- **Reemplazado por D9 (2026-10-20):** el SP queda con solo `P_COD_CONFIGURACION`, `CAUSA` sale de `CAT_MENSAJE.CATEGORIA`, y la carga deja de estar en `BTN_OBTENER_AFI_CLICK` y pasa a la pestaña Contactos. El párrafo anterior describe la primera implementación.

### D8. Scripts y webservices
Scripts en `db-scripts/generacion_servicios_sociales/pendientes/` (decisión del desarrollador): `01-tabla-log-modif-configs.sql`, `02-sp-ins-log-modif-config.sql`, `03-sp-get-log-modif-config.sql`. Webservices con el mismo nombre del SP vía `crear_webservice_desde_procedure`; verificar en `PARAMS_METODOS_WEBSERV` los nombres reales de los parámetros (`P_*`) antes de invocarlos.

### D9. Cambios pedidos por el cliente (2026-10-20), sobre lo ya implementado
**Causa como lista de `CAT_MENSAJE`.**
- En 111161007 se elimina `txtCausaModif` (TEXT, no tiene eventos) y se crea `ddlCausaModif` (SELECTDATASET, `COD_TIPO_CONTROL` 17) como primer hijo de `PANEL_DATOS_MODIF`, `col-md-8`, título "Causa *". Dataset `SELECT COD_CATEGORIA_MENSAJE, CATEGORIA FROM PROC_GET_CAT_MENSAJE ORDER BY CATEGORIA`, con `CAMPO_CLAVE_DATASET` `COD_CATEGORIA_MENSAJE` y `CAMPO_DESC_DATASET` `CATEGORIA`. Muestra las mismas opciones que `ddlCatMensaje` de Consulta Mostrador, sin filtro (decisión del desarrollador), pero a través del SP existente `PROC_GET_CAT_MENSAJE` y no de la tabla, como pide CTRL-01 de `docs/convenciones/preferencias-formularios.md`. Se usa un ID nuevo para que no quede código apuntando al TEXT.
- `limpiarDatosModificacion()` vacía el combo (`.val("")` o el reset equivalente del SELECTDATASET).
- Se guarda el código, no el texto: `LOG_MODIF_CONFIGS.COD_CATEGORIA_MENSAJE INTEGER NOT NULL` con FK `FK_LOG_MODIF_CONFIGS_CAT_MSJ` → `CAT_MENSAJE(COD_CATEGORIA_MENSAJE)`, y salen `CAUSA` y `CHK_LOG_MODIF_CONFIGS_CAUSA`. Descartado guardar el texto: se pierde la integridad referencial y un cambio de nombre en el catálogo desalinearía el log.

**Migración (orden obligado: Firebird no permite borrar una columna que usa un SP).** Los scripts van en `db-scripts/generacion_servicios_sociales/pendientes/`:
1. `04-alter-log-modif-configs-agregar-cat-mensaje.sql`: `DELETE FROM LOG_MODIF_CONFIGS` (6 filas de prueba en DESARROLLO). Después, `ADD COD_CATEGORIA_MENSAJE INTEGER NOT NULL`, que se puede agregar porque la tabla queda vacía, y `ADD CONSTRAINT FK_LOG_MODIF_CONFIGS_CAT_MSJ`.
2. `05-sp-ins-log-modif-config.sql`: `CREATE OR ALTER` con `P_COD_CATEGORIA_MENSAJE INTEGER` en lugar de `P_CAUSA`. Valida que no sea NULL y que exista en `CAT_MENSAJE` ('Debe seleccionar la causa de la modificación.' / 'La causa seleccionada no existe.'). Salen las validaciones de texto vacío y de 200 caracteres.
3. `06-sp-get-log-modif-config.sql`: `CREATE OR ALTER` con solo `P_COD_CONFIGURACION` y salidas `FECHA_HORA`, `COD_USUARIO`, `USUARIO`, `COD_CATEGORIA_MENSAJE` y `CAUSA` (`CAT_MENSAJE.CATEGORIA`, `VARCHAR(50)`, por `LEFT JOIN`), más `NRO_PEDIDO`, ordenado por `FECHA_HORA DESC`. El nombre de salida `CAUSA` se mantiene para no tocar la columna de `GRILLA_MODIF_AFI`. Si el motor no deja cambiar la firma con `CREATE OR ALTER`, se hace `DROP` + `CREATE` en el mismo script.
4. `07-alter-log-modif-configs-quitar-causa.sql`: `DROP CONSTRAINT CHK_LOG_MODIF_CONFIGS_CAUSA` y `DROP CAUSA`.

Antes de aplicar se guarda en `db-scripts/generacion_servicios_sociales/rollback/` el DDL actual (`extract_ddl`) de `LOG_MODIF_CONFIGS` y de los dos SPs. Webservices: en `PROC_INS_LOG_MODIF_CONFIG` se elimina `P_CAUSA` y se agrega `P_COD_CATEGORIA_MENSAJE`; en `PROC_GET_LOG_MODIF_CONFIG` se eliminan `P_FECHA_DESDE` y `P_FECHA_HASTA`. Se verifica con `consultar_parametros_webservice`.

**Grilla en Contactos › Titular actual.**
- `PANEL_MODIF_AFI` (con `GRILLA_MODIF_AFI` y sus 4 columnas) se mueve con `mover_control` a `TAB_CONTACTOS_ACTUAL`, como último hijo: `ORDEN` 7, después de `grillamensajes` (6). Ojo con `mover_control`: `nuevoControlAnteriorId` deja el control **antes** del indicado.
- Carga: nueva función `cargarModificacionesAfiliacion(codConfiguracion)` en `FORM_SCRIPTS.js`. Hace lo mismo que el bloque que hoy está en `BTN_OBTENER_AFI_CLICK`: `WebserviceJKMT.Ejecutar` asíncrono, `moment` a `DD/MM/YYYY HH:mm`, `ocultarSeleccion` + `llenarGrilla`, y `BSAlert` ante error. Se llama desde `$("#TAB_TAB_CONTACTOS").click`, que primero hace `limpiarGrilla("GRILLA_MODIF_AFI")` y solo después la llama, si `existePrecompilador("PRJ_PLENITUD") && $('#txtcodclie').val() && $('#TXTCOD_CONFIG').val()`. Es el mismo criterio de "solicitud efectivamente cargada" que usa `TAB_TAB_CONTACTOS_HISTORIAL`.
- La grilla también se limpia donde hoy se limpian `grillamensajes`/`grillaMensajesHistorial` al limpiar el formulario.
- Se carga al entrar a Contactos, no al seleccionar la afiliación: así funcionan las demás pestañas de este formulario y no se suma una llamada a cada búsqueda.
- `BTN_OBTENER_AFI_CLICK` vuelve a su versión anterior al change: se quita el bloque Plenitud y la pestaña Cambios queda como estaba. Se reescribe completo y se relee en frío.

### D10. Ajuste del cliente (2026-10-21): la Renovación no valida ni registra
> **Reemplazado por D11 (2026-10-22):** la renovación sigue sin exigir los datos, pero si el usuario los carga, se registra. Lo que sigue describe la implementación del 2026-10-21.

- `BTNRENOVACION_CLICK.js`: se quita `if (!validarDatosModificacion()) return;`, así que la renovación sigue su flujo aunque Causa y N° Pedido estén vacíos.
- `GenerarCertificado(esRenovacion)`: `registrarModificacion(codConfiguacion)` se llama solo si `!esRenovacion`, usando el parámetro que ya existe. No hace falta agregar nada a `registrarModificacion()`.
- No se graba "con lo que haya cargado": `COD_CATEGORIA_MENSAJE` y `NRO_PEDIDO` son `NOT NULL`, y el cliente pidió que la renovación no envíe esos datos.
- Si después de la renovación se abre la baja automática, tampoco se graba nada, porque `BAJA_AUTOMATICA = true` ya lo impide en `continuarBaja()` (D5).
- El panel "Datos de la modificación" sigue visible con una afiliación existente: sirve para los demás botones. Durante la renovación sus valores se ignoran, y `limpiarFormulario()` los vacía al terminar.
- La base no cambia: ni la tabla, ni los SPs, ni los webservices, ni el script consolidado. Consulta Mostrador tampoco.

### D11. Ajuste del cliente (2026-10-22): N° Pedido alfanumérico y registro opcional en la Renovación
**N° Pedido alfanumérico** (letras, dígitos y guion; en mayúsculas; máx. 20, la columna sigue `VARCHAR(20)`).
- `eventos/111161007-1117412406-txtNroPedidoModif_KEYUP.js` se reescribe completo (no hay tool para borrar eventos): `val().toUpperCase().replace(/[^A-Z0-9-]/g, "")`, y solo reasigna si el valor cambió.
- `PROC_INS_LOG_MODIF_CONFIG` (script `09`, `CREATE OR ALTER`, misma firma): `V_NRO_PEDIDO = UPPER(TRIM(COALESCE(:P_NRO_PEDIDO, '')))`; valida `NOT SIMILAR TO '[A-Z0-9\-]+' ESCAPE '\'` con el mensaje 'El N° de pedido solo puede contener letras, dígitos y guiones.' y el largo con 'El N° de pedido no puede superar los 20 caracteres.'.
- `CHK_LOG_MODIF_CONFIGS_PEDIDO` (script `08`): `DROP CONSTRAINT` y `ADD CONSTRAINT ... CHECK (NRO_PEDIDO SIMILAR TO '[A-Z0-9\-]+' ESCAPE '\')`. La tabla tiene 0 filas en DESARROLLO.
- En `SIMILAR TO` el `-` es carácter especial, por eso va escapado. Probar al aplicar: `AB-12` y `000123` pasan; `AB 12`, `AB/12` y `ab-12` (en el CHECK, sin pasar por el SP) se rechazan.
- Un valor formado solo por guiones (`---`) se acepta; no se agrega regla para eso.
- Se actualiza el consolidado con el CHECK y el SP nuevos, y una nota en la cabecera: donde ya se corrió la versión anterior, correr `08` y `09`.
- No cambian `PROC_GET_LOG_MODIF_CONFIG`, los webservices (`P_NRO_PEDIDO` ya es `VARCHAR(100)`), `GRILLA_MODIF_AFI` ni `validarDatosModificacion()`.

**Renovación con registro opcional** (reemplaza D10).
- `FORM_SCRIPTS.js`, funciones nuevas en la región "Datos de la modificación":
  - `hayDatosModificacion()`: `true` si hay Causa seleccionada y N° Pedido con valor.
  - `validarDatosModificacionOpcional()`: si `!esModifRegistrable()` devuelve `true`; si hay uno solo de los dos cargado, `BSAlert("Para registrar la modificación complete Causa y N° de Pedido, o deje ambos vacíos.")` y devuelve `false`; si no, `true`.
- `BTNRENOVACION_CLICK.js`: `if (!validarDatosModificacionOpcional()) return;` después del control de `#txtCodConfiguracion` y antes del spinner y de `PROC_RENOVAR_CONFIG_USU`. Tiene que ir ahí: cuando se llega a `GenerarCertificado(true)` la renovación ya está hecha.
- `GenerarCertificado(esRenovacion)`: `if (!esRenovacion)` pasa a `if (!esRenovacion || hayDatosModificacion())`. La renovación conserva el mismo `COD_CONFIGURACION`, así que la fila queda en la misma afiliación.
- El formato del N° Pedido lo garantizan el keyup y el SP; en la renovación no se agrega otra validación de formato.
- La baja automática posterior sigue sin grabar una segunda fila (`BAJA_AUTOMATICA`, D5).
- Una fila de renovación no se distingue de una de modificación (sin columna de operación, D1); si hace falta, el usuario lo indica con la Causa.
- La base no cambia por este punto.

## Risks / Trade-offs

- **No atomicidad (D2)** → si la operación sale bien y falla el INSERT del log, queda sin registro. Mitigación: validaciones previas en JS iguales a los CHECK, y aviso explícito al usuario.
- **`PROC_REGENERAR_VENTA_SS` no existe en DESARROLLO** → verificado en `PLENITUD_TEST` (solo temporales, ver Context y D5); la regeneración no se podrá probar en DESARROLLO.
- **Diferencias DESARROLLO vs Plenitud** → verificado 2026-10-19 contra `PLENITUD_TEST`: `JKMT_RECUPERAR_CERTIF`, `PROC_BAJA_CERTIFICADO` y `PROC_GET_TODOS_BAJA_CONFIG` son **idénticos** (sin diferencias de lógica; en Plenitud solo se pudo comparar la cantidad de parámetros, que coincide). `JKMT_RECUPERAR_CERTIF` solo actualiza `*_TEMP`; `PROC_BAJA_CERTIFICADO` escribe directo en definitivas (`CONFIG_CUOTAS_PERIODICAS`, `CONFIG_CUOTA_PER_CLIENTES`, servicios adicionales, `MENSAJES_CLIENTES`); `PROC_GET_TODOS_BAJA_CONFIG` es de solo lectura y devuelve 1 si la afiliación no está de baja y no le quedan integrantes activos. Sin impacto en los puntos de grabación de D5.
- **`BTN_OBTENER_AFI_CLICK` editado el 2026-10-13 por el desarrollador 111748** → formulario ya montado; el desarrollador confirmó (2026-10-19) que no hay trabajo en curso sobre ese evento. Igual se reescribe completo partiendo de la versión actual y se relee en frío.
- **`VISIBLE` desactivado** puede no comportarse como se espera → fallback documentado en D6.
- **DELETE de las filas del log (D9, script `04`)** → supone que `LOG_MODIF_CONFIGS` no tiene datos reales. Hoy son 6 filas de prueba en DESARROLLO. Antes de llevarlo a Plenitud, confirmar que allá la tabla no existe o está vacía; si tiene datos, migrarlos en vez de borrarlos.
- **Combo sin filtro (D9)** → el usuario puede elegir categorías que no tienen que ver con modificaciones ("SISTEMA", "Prueba"…). Lo aceptó el desarrollador; si el cliente pide acotarlas, se resuelve con un filtro en el dataset.
- **Renovación sin prueba en pantalla en DESARROLLO (D11)** → `PROC_RENOVAR_CONFIG_USU` falla porque falta la categoría 201 de `CAT_MENSAJE` (ver 10.4). Para probar el registro opcional hay que resolver eso antes; si no, queda verificado por revisión de código.
- **`SIMILAR TO` con guion (D11)** → si el escape no se comporta como se espera, el CHECK rechazaría valores válidos. Se prueba con los valores de D11 al aplicar `08`/`09`.
- **Baja automática cancelada** (`bDejarActivo`) → igual queda la fila de `GenerarCertificado()`, que es correcta porque ese guardado sí ocurrió.
