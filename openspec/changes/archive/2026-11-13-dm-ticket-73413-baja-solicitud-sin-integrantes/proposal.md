**Tarea JKmate:** #6720 -- Plenitud - Dar de baja la solicitud de servicio social cuando se retira su último integrante activo
**Ticket JKmate:** #73413 -- Solicitud de ajuste generación de servicios social

## Why

Plenitud pidió (ticket 73413) que, cuando una solicitud de servicio social con un único protegido titular se queda sin
él, la solicitud pase sola a estado de baja. Hoy, al convertir una llamada de call center en servicio de sepelio,
`PROC_LLAMADA_A_SERVICIO_SEP` da de baja al integrante fallecido pero nunca toca la cabecera `CONFIG_CUOTAS_PERIODICAS`.
En `plenitud-test`, las 425 solicitudes que quedaron sin integrantes después de una conversión se dieron de baja a mano
(estado 5000), casi siempre días después. Además, el botón "Actualizar y convertir" del modal de titular nuevo de
`abm/consulta_llamadas_cc` no funciona: no se puede convertir la llamada cuando el fallecido es el titular.

## What Changes

- **Baja automática de la solicitud** en `PROC_LLAMADA_A_SERVICIO_SEP`: cuando, después de dar de baja al integrante,
  la configuración queda sin integrantes activos (`PROC_GET_TODOS_BAJA_CONFIG` = 1), se actualiza la cabecera con
  `COD_ESTADO_DEUDA` = estado configurado en la macro nueva `SOLEDOBAJA`, `FECHA_BAJA` = la mayor `FECHA_SALIDA` de sus
  integrantes y `COD_USUARIO_BAJA` = usuario que convierte. Si quedan integrantes activos, la cabecera no se toca.
- **Validación previa de la macro**: si la conversión va a dejar la solicitud sin integrantes y `SOLEDOBAJA` no está
  configurada (o apunta a un estado activo), el SP corta **antes de cualquier escritura** con `COD_ERROR = -17` y un
  `MSG_ERROR_OS` entendible. Si la solicitud conserva integrantes, la macro no se exige.
- **Alta de la macro `SOLEDOBAJA`** en `CONFIGURACION_GENERAL` (sin valor; se configura por base; en Plenitud, 5000).
- **Nivelación de DESARROLLO con `plenitud-test`**: el SP principal pasa a la versión de Plenitud (protegidos,
  `COD_CONFIGURACION` en el servicio, precompilador `PRJ_TEPIC`, acciones del servicio), y para que compile se nivelan
  `PROC_ALTA_BASICA_EXTINTO`, `PROC_GRABAR_ORDEN_SERVICIO` y `PROC_INGRESO_ARTS_SERVICIO_SEP` (parámetros nuevos con
  `DEFAULT NULL`) y se agregan 3 columnas a `SERVICIO_SEPELIO_ARTICULOS`. `PROC_CREAR_ACCIONES_X_SERV_SEP` se nivela
  combinando ambas versiones (misma lógica): devuelve `RESULTADO` (Plenitud) y `OUTPUT_PARAM` (DESARROLLO) con el mismo
  valor.
- **Bug del botón "Actualizar y convertir"** (control 100382891): el click lee `#lblCodLla`, que no existe, y llama a
  `logicaConvertir()` sin argumento. `convertirLlamada()` pasa a guardar el código de la llamada en el hidden
  `#lblCodLLamada` al abrir el modal, y el click lo usa en ambas llamadas, con `BSAlert` en vez de `alert()`.
- **Manejo de `COD_ERROR`** en los callbacks de `Insertar_Llamada_a_Ser_Sep` de `abm/consulta_llamadas_cc`: hoy muestran
  "Se generó el servicio ... nro: undefined" ante cualquier error del SP.

## Capabilities

### New Capabilities
- `consulta_llamadas_cc/conversion-llamada-baja-solicitud-ss`: al convertir una llamada en servicio de sepelio, baja
  automática de la solicitud de servicio social que queda sin integrantes activos, validación de la macro de estado y
  conversión desde el modal de titular nuevo.

### Modified Capabilities
_(ninguna)_

## Impact

**Formulario / código**
- `JK3-ADA/Forms/100384984-consulta_llamadas_cc/` (tomado el 2026-11-12; sus eventos vigentes son idénticos a los de
  `plenitud-test`, y esa es la base del cambio).
  - Click del control 100382891 "Actualizar y convertir" (evento `CONTROL_FORM_100382891_CLICK`, versión vigente 353423).
  - `FORM_SCRIPTS` (versión vigente 172791): `insertarLlamadaModal`, `logicaConvertir` y los 7 callbacks de
    `Insertar_Llamada_a_Ser_Sep`.
  - La versión de DESARROLLO del 2026-09-03 (`FORM_SCRIPTS` 166036, nunca desplegada en Plenitud) queda fuera del cambio.

**Tools MCP**: `tomar_formulario_inspeccion`; edición de eventos existentes (`.js` o `crear_evento_*` con código
completo); `compilar_y_previsualizar`. Sin cambios de estructura (controles/columnas).

**Base de datos** (scripts en `db-scripts/consulta_llamadas_cc/pendientes/`, destino DESARROLLO)
- `ALTER TABLE SERVICIO_SEPELIO_ARTICULOS ADD COD_CONFIGURACION, COD_CLIENTE_SS, ORDEN_SS` (`T_CLAVE_UNICA`).
- `CREATE OR ALTER` de `PROC_ALTA_BASICA_EXTINTO`, `PROC_GRABAR_ORDEN_SERVICIO`, `PROC_INGRESO_ARTS_SERVICIO_SEP`,
  `PROC_CREAR_ACCIONES_X_SERV_SEP`, `PROC_LLAMADA_A_SERVICIO_SEP` (con rollback previo de cada uno).
- `INSERT` de la macro `SOLEDOBAJA` en `CONFIGURACION_GENERAL`.

**Consumidores (`JKMT_DONDE_SE_USA`)**
- `PROC_LLAMADA_A_SERVICIO_SEP` → `Insertar_Llamada_a_Ser_Sep`:
  - `abm/consulta_llamadas_cc` (riesgo MEDIO): misma firma; nuevo `COD_ERROR -17`, manejado en este change.
  - `abm/llamada_art` (riesgo MEDIO): misma firma; hereda la baja automática y puede recibir `-17`. Hay que revisar si su
    callback muestra `MSG_ERROR_OS` (task 6).
  - `abm/llamada_cob_paq` (riesgo MEDIO): ídem `abm/llamada_art`.
- `PROC_INGRESO_ARTS_SERVICIO_SEP` → `Insertar_Art_Ind` → `abm/funeraria_art` (riesgo BAJO): se agregan 6 parámetros de
  entrada **con `DEFAULT NULL`**, así que las llamadas actuales con 15 argumentos siguen funcionando. Sin los defaults
  sería riesgo ALTO. Cambia el cálculo de `ORDEN` solo si llega `ORDEN_ARTICULO`.
- `PROC_ALTA_BASICA_EXTINTO` y `PROC_GRABAR_ORDEN_SERVICIO`: único consumidor, `PROC_LLAMADA_A_SERVICIO_SEP`.
  `PROC_GRABAR_ORDEN_SERVICIO` cambia comportamiento al nivelarse (graba `FECHA`/`FECHA_HORA_INGRESO`, numera el código
  por prefijo `CODIGO STARTING WITH` y no por `COD_SUCURSAL`, con `COALESCE` si no hay servicios previos).
- `PROC_CREAR_ACCIONES_X_SERV_SEP` → `Insertar_Acc_Ser_Sep` (`abm/retiro_finado`) e `Insertar_Accion_Ser_Sep`
  (`abm/funeraria_reg_civ`) (riesgo BAJO): se agrega el campo de salida `RESULTADO` y se conserva `OUTPUT_PARAM`. Ninguno
  de los dos formularios lee la salida (solo `console.log`). La hora de la acción pasa a calcularse una vez con
  `PROC_GET_HORA_A_ENTERO`, igual que en Plenitud.

**Dependencias nuevas a declarar**: ninguna (los webservices usados ya están linkeados al formulario).

**Fuera de alcance**: retiro de integrantes por `abm/generacion_servicios_sociales` (`PROC_GUARDAR_CUOPER_DE_TEMPO`) u
otros caminos; corrección de solicitudes que hoy ya están sin integrantes; anulación de cuotas emitidas posteriores a la
baja (`PROC_BAJA_CERTIFICADO`); nivelación de `PROC_CAMBIO_TIT_CONFIG`; recálculo de
cuota cuando quedan integrantes.

**Fuera de alcance, decidido al aplicar (2026-11-13)**:
- Grabar `ES_TITULAR_SS` en el alta del preservicio y devolverlo (junto con `COD_CONFIGURACION_SS`) en
  `Get_Llamadas_Estado`: sin eso, el modal de titular nuevo no se abre desde la pantalla y el SP no cambia el titular de
  la cabecera. Falla previa, anotada en la tarea #6720.
- Manejo de `COD_ERROR`/`MSG_ERROR_OS` en `abm/llamada_art` y `abm/llamada_cob_paq` (task 5.1).
- Pruebas de regresión en DESARROLLO de la nivelación (tasks 4.5 a 4.8): no afectan el objetivo en Plenitud. Si la
  migración se sube para otros clientes, convertir antes la llamada 7 de DESARROLLO.
