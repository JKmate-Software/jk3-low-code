# registro-modificaciones-afiliacion Specification

## Purpose

Registrar, para el cliente Plenitud, cada modificación sobre una afiliación de servicios sociales existente con su causa, número de pedido, usuario y fecha-hora, para poder clasificarlas y auditarlas después.

## Requirements

### Requirement: Campos de modificación solo para Plenitud con afiliación existente
El formulario Generación de Servicios Sociales (111161007) SHALL mostrar el panel "Datos de la modificación" (`PANEL_DATOS_MODIF`) con los campos **Causa** (`ddlCausaModif`, lista de selección con las categorías de `CAT_MENSAJE`, sin opción preseleccionada) y **N° Pedido** (`txtNroPedidoModif`, letras, dígitos y guion, en mayúsculas, máximo 20 caracteres) únicamente cuando el precompilador `PRJ_PLENITUD` está activo y hay una afiliación existente cargada o una solicitud nueva ya creada con "Nueva Solicitud" (`CONTROL_FORM_111121514`, `PROC_NUEVA_SOLICITUD`). En cualquier otro caso el panel MUST NOT ser visible.

#### Scenario: Cliente distinto de Plenitud
- **WHEN** el formulario se abre en una instalación sin `PRJ_PLENITUD`
- **THEN** el panel "Datos de la modificación" no se muestra en ningún momento y el formulario se comporta igual que antes del cambio

#### Scenario: Plenitud con alta nueva
- **WHEN** en Plenitud el usuario presiona "Nueva Solicitud" (`CONTROL_FORM_111121514`) sin una afiliación existente cargada y `PROC_NUEVA_SOLICITUD` crea la solicitud
- **THEN** se muestra `PANEL_DATOS_MODIF` con Causa sin seleccionar y N° Pedido vacío

#### Scenario: Plenitud con alta nueva antes de crear la solicitud
- **WHEN** en Plenitud el usuario seleccionó un cliente pero todavía no presionó "Nueva Solicitud"
- **THEN** el panel "Datos de la modificación" no se muestra

#### Scenario: Plenitud con afiliación existente
- **WHEN** en Plenitud el usuario carga una afiliación existente
- **THEN** se muestra el panel con Causa sin seleccionar y N° Pedido vacío

#### Scenario: Modificar Solicitud no vacía los campos
- **WHEN** en Plenitud, con una afiliación existente cargada, el usuario completa Causa y N° Pedido y después presiona "Modificar Solicitud" (`CONTROL_FORM_111121514`)
- **THEN** Causa y N° Pedido conservan lo cargado

#### Scenario: Opciones de Causa
- **WHEN** el usuario despliega la lista Causa
- **THEN** ve todas las categorías de `CAT_MENSAJE` (descripción `CATEGORIA`), ordenadas alfabéticamente

#### Scenario: Limpiar el formulario
- **WHEN** el formulario se limpia (botón de limpiar, fin de una operación)
- **THEN** Causa queda sin seleccionar, N° Pedido se vacía y el panel se oculta

#### Scenario: N° Pedido acepta letras, dígitos y guion, en mayúsculas
- **WHEN** el usuario escribe `ab-12 c/1` en N° Pedido
- **THEN** el campo queda con `AB-12C1`: las letras pasan a mayúsculas y los caracteres que no son letras, dígitos o guion no quedan

### Requirement: Causa y N° Pedido obligatorios antes de cada operación de modificación
En Plenitud, con una afiliación existente cargada o una solicitud nueva creada, al presionar Generar Certificado (`CONTROL_FORM_111121519`), Recupero (`btnRecupero`), Retiro Venta (`bRegenerarContrato`, que abre la ventana de regeneración) o Dar de baja el contrato (`dDarBajaContrato`, que abre la ventana de baja), el sistema SHALL validar que haya una Causa seleccionada y que N° Pedido tenga valor ANTES de ejecutar cualquier operación. Si alguno falta, MUST avisar al usuario y no ejecutar nada. Generar Certificado con Renovación (`btnRenovacion`) MUST NOT exigir Causa ni N° Pedido; pero si el usuario cargó solo uno de los dos, MUST avisar y no renovar.

#### Scenario: Falta un campo
- **WHEN** en Plenitud, con afiliación existente, el usuario presiona Recupero con N° Pedido vacío
- **THEN** se muestra un aviso pidiendo completar Causa y N° Pedido y no se llama a ningún webservice de recupero

#### Scenario: Baja o regeneración se validan al abrir la ventana
- **WHEN** el usuario presiona `dDarBajaContrato` o `bRegenerarContrato` con algún campo vacío
- **THEN** se muestra el aviso y la ventana de baja/regeneración no se abre

#### Scenario: Causa sin seleccionar
- **WHEN** N° Pedido tiene valor pero no se eligió ninguna opción en Causa
- **THEN** se muestra el aviso y la operación no se ejecuta

#### Scenario: Campos completos
- **WHEN** ambos campos tienen valor y el usuario presiona cualquiera de los botones listados
- **THEN** la operación continúa con su flujo habitual

#### Scenario: Alta nueva exige campos
- **WHEN** en Plenitud el usuario presiona Generar Certificado (`CONTROL_FORM_111121519`) sobre una solicitud nueva con Causa sin seleccionar o N° Pedido vacío
- **THEN** se muestra el aviso pidiendo completar Causa y N° Pedido y no se ejecuta `GenerarCertificado()` (no se llama a `PROC_GUARDAR_CUOPER_DE_TEMPO`)

#### Scenario: Alta nueva no exige campos
- **WHEN** en una instalación sin `PRJ_PLENITUD` el usuario presiona Generar Certificado sobre una solicitud nueva
- **THEN** no se exigen Causa ni N° Pedido (en Plenitud sí, ver "Alta nueva exige campos")

#### Scenario: Alta nueva con campos completos
- **WHEN** en Plenitud el usuario presiona Generar Certificado sobre una solicitud nueva con Causa y N° Pedido cargados
- **THEN** el alta continúa con su flujo habitual

#### Scenario: Renovación no exige Causa ni N° Pedido
- **WHEN** en Plenitud, con afiliación existente, el usuario presiona Generar Certificado con Renovación con Causa y N° Pedido vacíos
- **THEN** no se muestra el aviso y la renovación sigue su flujo habitual

#### Scenario: Renovación con un solo campo cargado
- **WHEN** en Plenitud, con afiliación existente, el usuario presiona Generar Certificado con Renovación con Causa seleccionada y N° Pedido vacío (o al revés)
- **THEN** se muestra un aviso pidiendo completar ambos o dejar ambos vacíos y no se llama a `PROC_RENOVAR_CONFIG_USU`

### Requirement: Una fila de log por acción de modificación
En Plenitud, cada acción de modificación que se completa con éxito sobre una afiliación existente, y cada alta de una solicitud nueva que se completa con éxito al generar el certificado, SHALL registrar exactamente una fila en `LOG_MODIF_CONFIGS` vía `PROC_INS_LOG_MODIF_CONFIG`, con `COD_CONFIGURACION`, la fecha-hora del servidor, el usuario logueado, el código de la categoría elegida como Causa (`COD_CATEGORIA_MENSAJE`) y el N° Pedido ingresado. El log MUST NOT distinguir un alta de una modificación (no hay columna de operación). Las renovaciones (Generar Certificado con Renovación) SHALL registrarse solo si el usuario cargó Causa y N° Pedido.

#### Scenario: Generar Certificado sobre afiliación existente
- **WHEN** en Plenitud el usuario modifica una afiliación existente y presiona Generar Certificado y el guardado termina bien
- **THEN** se registra una fila en `LOG_MODIF_CONFIGS`

#### Scenario: Generar Certificado sobre un alta
- **WHEN** en Plenitud el usuario crea una solicitud nueva, carga Causa y N° Pedido, presiona Generar Certificado y el guardado (`PROC_GUARDAR_CUOPER_DE_TEMPO`, `PROC_CREAR_PRIMER_CUOTA`) termina bien
- **THEN** se registra una sola fila en `LOG_MODIF_CONFIGS` con el `COD_CONFIGURACION` de la solicitud nueva y esa Causa y ese N° Pedido, y una baja automática posterior no agrega otra

#### Scenario: Alta fallida
- **WHEN** en Plenitud el guardado de un alta termina con error (por ejemplo `PROC_GUARDAR_CUOPER_DE_TEMPO` o `PROC_CREAR_PRIMER_CUOTA` con `RESULTADO` distinto de 1)
- **THEN** no se registra ninguna fila

#### Scenario: Renovación sin datos de modificación
- **WHEN** el usuario presiona Generar Certificado con Renovación con Causa y N° Pedido vacíos y la renovación y el guardado terminan bien
- **THEN** no se registra ninguna fila en `LOG_MODIF_CONFIGS`, ni por la renovación ni por una baja automática posterior

#### Scenario: Renovación con datos de modificación
- **WHEN** el usuario carga Causa y N° Pedido, presiona Generar Certificado con Renovación y la renovación y el guardado terminan bien
- **THEN** se registra una sola fila en `LOG_MODIF_CONFIGS` con esa Causa y ese N° Pedido, y una baja automática posterior no agrega otra

#### Scenario: Recupero en dos pasos
- **WHEN** el usuario realiza el Recupero (`JKMT_RECUPERAR_CERTIF`) y luego genera el certificado
- **THEN** se registra una sola fila, al generar el certificado

#### Scenario: Retiro Venta (regeneración) en dos pasos
- **WHEN** el usuario realiza el Retiro Venta (`PROC_REGENERAR_VENTA_SS`, que solo modifica tablas temporales) y luego genera el certificado
- **THEN** se registra una sola fila, al generar el certificado, y Causa y N° Pedido siguen cargados entre ambos pasos

#### Scenario: Baja manual
- **WHEN** el usuario abre la baja con "Dar de baja el contrato" y `PROC_BAJA_CERTIFICADO` termina con éxito
- **THEN** se registra una fila

#### Scenario: Baja automática después de guardar
- **WHEN** al generar el certificado todos los integrantes quedaron de baja, se abre automáticamente la ventana de baja y el usuario la confirma
- **THEN** no se registra una segunda fila (ya se registró al generar el certificado)

#### Scenario: Operación fallida
- **WHEN** la operación de modificación termina con error
- **THEN** no se registra ninguna fila

#### Scenario: Falla la grabación del log
- **WHEN** la operación termina bien pero `PROC_INS_LOG_MODIF_CONFIG` devuelve `RESULTADO = 0` o falla
- **THEN** el usuario ve un aviso indicando que la operación se realizó pero no se pudo registrar la modificación

### Requirement: Integridad de los datos del log
`PROC_INS_LOG_MODIF_CONFIG` SHALL rechazar (con `RESULTADO = 0` y `MENSAJE_ERROR`) una fila sin afiliación o usuario existente, sin Causa o con una Causa que no existe en `CAT_MENSAJE`, o con N° Pedido vacío, con caracteres distintos de letras, dígitos o guion, o de más de 20 caracteres. El N° Pedido SHALL guardarse en mayúsculas. La tabla `LOG_MODIF_CONFIGS` MUST imponer las mismas reglas con constraints (FK a `CAT_MENSAJE` para la Causa).

#### Scenario: Causa inexistente
- **WHEN** se invoca `PROC_INS_LOG_MODIF_CONFIG` con un `P_COD_CATEGORIA_MENSAJE` que no existe en `CAT_MENSAJE`
- **THEN** devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` y no inserta nada

#### Scenario: Causa nula
- **WHEN** se invoca `PROC_INS_LOG_MODIF_CONFIG` con `P_COD_CATEGORIA_MENSAJE` nulo
- **THEN** devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` y no inserta nada

#### Scenario: N° Pedido con caracteres inválidos
- **WHEN** se invoca `PROC_INS_LOG_MODIF_CONFIG` con `P_NRO_PEDIDO = 'AB 12'` o `'AB/12'`
- **THEN** devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` y no inserta nada

#### Scenario: N° Pedido en minúsculas
- **WHEN** se graba `P_NRO_PEDIDO = 'ab-12'`
- **THEN** se guarda como `AB-12`

#### Scenario: Ceros a la izquierda
- **WHEN** se graba `P_NRO_PEDIDO = '000123'`
- **THEN** se conserva como `000123`

### Requirement: Registro automático de modificaciones en Futuro
Con `PRJ_FUTURO`, cuando Generar Certificado termina bien sobre una afiliación existente (`EDICION`), también en renovación, el sistema SHALL grabar sin intervención del usuario un mensaje en `MENSAJES_CLIENTES` vía `PROC_AGREGAR_MENSAJE_JK3_FUT` (`FUENTE` = 'CLIENTES'): cliente titular de la afiliación, `COD_CATEGORIA_MENSAJE` = 0 (SISTEMA), `COD_USUARIO` logueado y `COD_CONFIGURACION`. El panel `PANEL_DATOS_MODIF` MUST NOT mostrarse.

#### Scenario: Generar Certificado sobre afiliación existente
- **WHEN** con `PRJ_FUTURO` el usuario modifica una afiliación existente y Generar Certificado termina bien
- **THEN** queda una fila nueva en `MENSAJES_CLIENTES` con `COD_CATEGORIA_MENSAJE` = 0, el usuario logueado, el `COD_CONFIGURACION` de la afiliación y un texto que dice que se modificó la afiliación N° `COD_CONFIGURACION`, visible en la solapa Observaciones del cliente

#### Scenario: Renovación
- **WHEN** con `PRJ_FUTURO` el usuario genera el certificado con renovación sobre una afiliación existente y termina bien
- **THEN** se graba el mismo mensaje

#### Scenario: Alta nueva
- **WHEN** con `PRJ_FUTURO` se genera el certificado de una solicitud nueva (sin `EDICION`)
- **THEN** no se graba mensaje de modificación

#### Scenario: Guardado fallido
- **WHEN** Generar Certificado se corta antes de terminar, por ejemplo con `PROC_GUARDAR_CUOPER_DE_TEMPO` y `RESULTADO` distinto de 1
- **THEN** no se graba mensaje

#### Scenario: Falla la grabación del mensaje
- **WHEN** `PROC_AGREGAR_MENSAJE_JK3_FUT` falla o no devuelve filas
- **THEN** la afiliación queda guardada y se muestra un `BSAlert` avisando que no se pudo registrar la modificación

#### Scenario: Sin datos del usuario
- **WHEN** con `PRJ_FUTURO` el usuario carga una afiliación existente
- **THEN** no se le piden Causa ni N° Pedido y `PANEL_DATOS_MODIF` sigue oculto

#### Scenario: Plenitud sin cambios
- **WHEN** con `PRJ_PLENITUD` se genera el certificado
- **THEN** se registra en `LOG_MODIF_CONFIGS` como hasta ahora y no se graba este mensaje
